# Gear-Detail Daten (Build-Tool) Implementation Plan (Plan 1 von 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development or superpowers:executing-plans. Steps use checkbox (`- [ ]`) syntax.

**Goal:** Das Build-Tool um Questgeber-NPCs (+ Name dt./engl.), Questgeber-Zonen-Koordinaten (offline aus `creature` + WorldMapArea umgerechnet) und Vorquest-Verknüpfung (`PrevQuestId`) erweitern; daraus neue Datendateien für das Addon erzeugen.

**Architecture:** Erweiterung der bestehenden `transform`/`build`-Schichten. Neue reine Funktionen (`world_to_zone`, `load_worldmaparea`, `pick_spawn_coords`, Questgeber-Auflösung) sind unit-getestet. WorldMapArea-Grenzen werden einmalig aus einem bekannten 1.12-Datensatz geholt und als `resources/worldmaparea.tsv` eingebettet.

**Tech Stack:** Python 3 (stdlib), pytest. Datenquelle: cmangos `classic-db` (creature*-Tabellen) + WorldMapArea (1.12.1).

**Spec:** `docs/superpowers/specs/2026-06-24-gear-detail-favorites-design.md` (Abschnitt 3).

---

## File Structure
```
build-tool/questrewardbuilder/transform.py   MOD  world_to_zone, load_worldmaparea, pick_spawn_coords, quest_giver helpers
build-tool/questrewardbuilder/build.py        MOD  creature*-Parsing, Detail-Auflösung, neue Lua-Ausgabe
build-tool/resources/worldmaparea.tsv         NEU  areaId, continentMap, left, right, top, bottom  (1.12)
build-tool/tests/test_transform.py            MOD  Tests für die neuen Funktionen
build-tool/tests/test_build_integration.py    MOD  Detail-Ausgabe-Test + Fixtures erweitern
Ausgabe -> ../QuestRewardBrowser/data/quest_detail.lua, givers_enUS.lua, givers_deDE.lua
```

---

## Task 1: WorldMapArea-Grenzen besorgen + Resource anlegen

**Files:** Create `build-tool/resources/worldmaparea.tsv`.

- [ ] **Step 1: Datensatz holen**

Die WorldMapArea-Grenzen (1.12.1) aus dem Repo [thegraydot/wow-vanilla-world-coords](https://github.com/TheGrayDot/wow-vanilla-world-coords) holen — Datei `worldmaparea.csv`. Per Bash:
```bash
cd build-tool/resources
curl -fsSL "https://raw.githubusercontent.com/TheGrayDot/wow-vanilla-world-coords/master/worldmaparea.csv" -o worldmaparea_raw.csv
head -3 worldmaparea_raw.csv
```
Erwartung: CSV mit Spalten u.a. `ID, map(continent), area(zone), name, loc_left, loc_right, loc_top, loc_bottom` (Spaltennamen ggf. leicht abweichend — im nächsten Step darauf prüfen).

- [ ] **Step 2: In tsv-Format konvertieren**

Ein kleines Konvert-Skript (einmalig, Ergebnis wird eingecheckt): liest die CSV, nimmt nur Einträge mit `area > 0` (echte Zonen) und schreibt `areaId\tcontinentMap\tleft\tright\ttop\tbottom`. Zeilen mit `left==right` oder `top==bottom` (degenerierte/instanzlose) überspringen.
```bash
cd build-tool/resources
python - <<'PY'
import csv
rows = []
with open("worldmaparea_raw.csv", newline="", encoding="utf-8") as f:
    r = csv.DictReader(f)
    # Spaltennamen normalisieren (klein), passende Felder finden
    cols = {c.lower(): c for c in r.fieldnames}
    def col(*names):
        for n in names:
            if n in cols: return cols[n]
        raise SystemExit("Spalte fehlt: %s (vorhanden: %s)" % (names, list(cols)))
    c_area = col("area_id","areaid","area","zone")
    c_map  = col("map_id","mapid","map","continent")
    c_l = col("loc_left","left"); c_r = col("loc_right","right")
    c_t = col("loc_top","top");   c_b = col("loc_bottom","bottom")
    for row in r:
        try:
            area = int(float(row[c_area])); mp = int(float(row[c_map]))
            l=float(row[c_l]); rr=float(row[c_r]); t=float(row[c_t]); b=float(row[c_b])
        except (ValueError, KeyError):
            continue
        if area <= 0 or l == rr or t == b: continue
        rows.append((area, mp, l, rr, t, b))
rows.sort()
with open("worldmaparea.tsv","w",encoding="utf-8") as out:
    for area,mp,l,rr,t,b in rows:
        out.write("%d\t%d\t%g\t%g\t%g\t%g\n" % (area,mp,l,rr,t,b))
print("zonen:", len(rows))
PY
rm -f worldmaparea_raw.csv
head -5 worldmaparea.tsv
```
Erwartung: `worldmaparea.tsv` mit ~40–60 Zeilen. Falls die Spaltennamen abweichen, das `col(...)`-Mapping anpassen, bis es durchläuft.

- [ ] **Step 3: Commit**
```bash
git add build-tool/resources/worldmaparea.tsv
git commit -m "data: embed 1.12 WorldMapArea zone bounds"
```

---

## Task 2: Koordinaten-Umrechnung + WorldMapArea-Lader

**Files:** Modify `build-tool/questrewardbuilder/transform.py`, `build-tool/tests/test_transform.py`.

- [ ] **Step 1: Failing tests**

An `build-tool/tests/test_transform.py` anhängen:
```python
def test_world_to_zone_basic():
    # Künstliche Zone: left=100,right=0 (Breite 100, Y-Achse), top=200,bottom=0 (Höhe 200, X-Achse)
    b = {"left": 100.0, "right": 0.0, "top": 200.0, "bottom": 0.0, "map": 0}
    # Welt (x=50, y=25) -> zx=(100-25)/100*100=75 ; zy=(200-50)/200*100=75
    zx, zy = transform.world_to_zone(50.0, 25.0, b)
    assert round(zx, 1) == 75.0
    assert round(zy, 1) == 75.0


def test_world_to_zone_degenerate_returns_none():
    assert transform.world_to_zone(1, 1, {"left": 5, "right": 5, "top": 9, "bottom": 0}) is None


def test_load_worldmaparea(tmp_path):
    p = tmp_path / "wma.tsv"
    p.write_text("12\t0\t-9000\t-10000\t-7000\t-8000\n14\t1\t100\t0\t200\t0\n", encoding="utf-8")
    wma = transform.load_worldmaparea(str(p))
    assert wma[12]["map"] == 0
    assert wma[12]["left"] == -9000.0
    assert wma[14]["bottom"] == 0.0
```

- [ ] **Step 2: Test rot**

Run: `cd build-tool && python -m pytest tests/test_transform.py -k "world_to_zone or worldmaparea" -v`
Expected: FAIL (AttributeError).

- [ ] **Step 3: Implementierung**

An `build-tool/questrewardbuilder/transform.py` anhängen:
```python
def load_worldmaparea(tsv_path):
    wma = {}
    with open(tsv_path, encoding="utf-8") as handle:
        for line in handle:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 6:
                continue
            area = int(parts[0])
            wma[area] = {"map": int(parts[1]), "left": float(parts[2]),
                         "right": float(parts[3]), "top": float(parts[4]),
                         "bottom": float(parts[5])}
    return wma


# Welt- -> Zonenkoordinaten (0..100) nach WoW-Konvention (WorldMapArea):
# loc_left/right = Welt-Y-Grenzen, loc_top/bottom = Welt-X-Grenzen.
def world_to_zone(world_x, world_y, bounds):
    width = bounds["left"] - bounds["right"]
    height = bounds["top"] - bounds["bottom"]
    if width == 0 or height == 0:
        return None
    zx = (bounds["left"] - world_y) / width * 100.0
    zy = (bounds["top"] - world_x) / height * 100.0
    return zx, zy
```

- [ ] **Step 4: Grün**

Run: `cd build-tool && python -m pytest tests/test_transform.py -k "world_to_zone or worldmaparea" -v`
Expected: PASS.

- [ ] **Step 5: Commit**
```bash
git add build-tool/questrewardbuilder/transform.py build-tool/tests/test_transform.py
git commit -m "feat: world-to-zone coordinate conversion and WorldMapArea loader"
```

---

## Task 3: Spawn-Auswahl + Questgeber-Koordinaten

**Files:** Modify `build-tool/questrewardbuilder/transform.py`, `build-tool/tests/test_transform.py`.

- [ ] **Step 1: Failing test**

An `build-tool/tests/test_transform.py` anhängen:
```python
def test_pick_spawn_coords_chooses_in_bounds():
    bounds = {"left": 100.0, "right": 0.0, "top": 200.0, "bottom": 0.0, "map": 0}
    spawns = [
        {"map": 1, "x": 50.0, "y": 25.0},   # falscher Kontinent -> ignorieren
        {"map": 0, "x": 9999.0, "y": 9999.0},  # ausserhalb 0..100 -> ignorieren
        {"map": 0, "x": 50.0, "y": 25.0},   # passt -> (75.0, 75.0)
    ]
    xy = transform.pick_spawn_coords(spawns, bounds)
    assert xy == (75.0, 75.0)


def test_pick_spawn_coords_none_when_no_match():
    bounds = {"left": 100.0, "right": 0.0, "top": 200.0, "bottom": 0.0, "map": 0}
    assert transform.pick_spawn_coords([{"map": 0, "x": 9999.0, "y": 9999.0}], bounds) is None
    assert transform.pick_spawn_coords([], bounds) is None
```

- [ ] **Step 2: Test rot**

Run: `cd build-tool && python -m pytest tests/test_transform.py -k pick_spawn -v`
Expected: FAIL.

- [ ] **Step 3: Implementierung**

An `build-tool/questrewardbuilder/transform.py` anhängen:
```python
def pick_spawn_coords(spawns, bounds):
    """Liefert (zx, zy) gerundet auf 1 Nachkommastelle für den ersten Spawn,
    der auf dem Kontinent der Zone liegt und dessen Zonenkoordinaten in [0,100]
    fallen. Sonst None."""
    for sp in spawns:
        if sp.get("map") != bounds["map"]:
            continue
        zc = world_to_zone(sp["x"], sp["y"], bounds)
        if zc is None:
            continue
        zx, zy = zc
        if 0.0 <= zx <= 100.0 and 0.0 <= zy <= 100.0:
            return (round(zx, 1), round(zy, 1))
    return None
```

- [ ] **Step 4: Grün**

Run: `cd build-tool && python -m pytest tests/test_transform.py -k pick_spawn -v`
Expected: PASS.

- [ ] **Step 5: Commit**
```bash
git add build-tool/questrewardbuilder/transform.py build-tool/tests/test_transform.py
git commit -m "feat: pick in-bounds quest giver spawn coordinates"
```

---

## Task 4: Build-Integration — Detail-Daten erzeugen

**Files:** Modify `build-tool/questrewardbuilder/build.py`, `build-tool/tests/test_build_integration.py`, Fixtures.

- [ ] **Step 1: Fixtures erweitern**

An die bestehenden Mini-Fixtures anhängen bzw. neue anlegen.

`build-tool/tests/fixtures/mini_creature.sql`:
```sql
CREATE TABLE `creature_questrelation` (
  `id` mediumint NOT NULL DEFAULT '0',
  `quest` mediumint NOT NULL DEFAULT '0',
  PRIMARY KEY (`id`,`quest`)
) ENGINE=InnoDB;
INSERT INTO `creature_questrelation` VALUES (777,13),(888,15);

CREATE TABLE `creature_template` (
  `entry` mediumint NOT NULL DEFAULT '0',
  `name` char(100) DEFAULT NULL,
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB;
INSERT INTO `creature_template` VALUES (777,'Quest Giver Bob'),(888,'Trainer Sue');

CREATE TABLE `locales_creature` (
  `entry` mediumint NOT NULL DEFAULT '0',
  `name_loc3` char(100) DEFAULT NULL,
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB;
INSERT INTO `locales_creature` VALUES (777,'Questgeber Bob');

CREATE TABLE `creature` (
  `guid` int NOT NULL DEFAULT '0',
  `id` mediumint NOT NULL DEFAULT '0',
  `map` smallint NOT NULL DEFAULT '0',
  `position_x` float NOT NULL DEFAULT '0',
  `position_y` float NOT NULL DEFAULT '0',
  `position_z` float NOT NULL DEFAULT '0',
  PRIMARY KEY (`guid`)
) ENGINE=InnoDB;
INSERT INTO `creature` VALUES (1,777,0,50.0,25.0,0),(2,888,1,10.0,10.0,0);
```

In `build-tool/tests/fixtures/mini_quest_template.sql` die CREATE-TABLE-Spaltenliste um `PrevQuestId` ergänzen und in den INSERTs einen Wert setzen. Dazu die Datei so anpassen, dass `PrevQuestId` als Spalte existiert (z.B. nach `ZoneOrSort`) und Quest 13 `PrevQuestId=15`, Quest 15 `PrevQuestId=0` hat. (Die exakte Fixture wird im Step mitgeführt — siehe Step 2-Test, der die erwarteten Werte prüft.)

Für die WorldMapArea: eine Test-tsv `build-tool/tests/fixtures/mini_worldmaparea.tsv`:
```tsv
12	0	100	0	200	0
```
(Quest 13 hat zoneId=12 in der Quest-Fixture; Bob (777) spawnt auf map 0 bei (50,25) → (75.0,75.0).)

- [ ] **Step 2: Failing integration test**

An `build-tool/tests/test_build_integration.py` anhängen:
```python
def test_build_writes_quest_detail_and_givers(tmp_path):
    out = tmp_path / "data"
    build.run(src_dir=FIX, out_dir=str(out),
              worldmaparea_path=os.path.join(FIX, "mini_worldmaparea.tsv"))
    for name in ("quest_detail.lua", "givers_enUS.lua", "givers_deDE.lua"):
        assert (out / name).exists(), name
    detail = (out / "quest_detail.lua").read_text(encoding="utf-8")
    # Quest 13: giver 777, prev 15, coords (75.0,75.0) -> ×10 = 750,750
    assert "[13]=" in detail
    assert "777" in detail and "750" in detail
    givers_de = (out / "givers_deDE.lua").read_text(encoding="utf-8")
    assert "Questgeber Bob" in givers_de          # deDE vorhanden
    givers_en = (out / "givers_enUS.lua").read_text(encoding="utf-8")
    assert "Trainer Sue" in givers_en             # enUS-Fallback für 888 (kein deDE)
```

- [ ] **Step 3: Test rot**

Run: `cd build-tool && python -m pytest tests/test_build_integration.py -k detail -v`
Expected: FAIL (run() kennt worldmaparea_path nicht / Dateien fehlen).

- [ ] **Step 4: Implementierung in build.py**

In `build-tool/questrewardbuilder/build.py`:
1. `RESOURCES`-Konstante ergänzen:
```python
WMA_RESOURCE = os.path.join(os.path.dirname(__file__), "..", "resources", "worldmaparea.tsv")
```
2. Signatur erweitern: `def run(src_dir, out_dir, zones_path=RESOURCES, worldmaparea_path=WMA_RESOURCE):`
3. Nach dem Parsen der bisherigen Tabellen die creature*-Tabellen lesen und die Detail-Daten bauen. Vor dem Schreiben einfügen:
```python
    # --- Questgeber, Koordinaten, Vorquests ---
    wma = transform.load_worldmaparea(worldmaparea_path)
    qrel = sqlparse.parse_rows(sql, "creature_questrelation")
    quest_giver = {}
    for r in qrel:
        q = r.get("quest") or 0
        npc = r.get("id") or 0
        if q and npc and q not in quest_giver:
            quest_giver[q] = npc
    ctempl = {r["entry"]: (r.get("name") or "") for r in sqlparse.parse_rows(sql, "creature_template")}
    cloc = {r["entry"]: r.get("name_loc3") for r in sqlparse.parse_rows(sql, "locales_creature")}
    # Spawns nur für tatsächliche Questgeber sammeln
    giver_npcs = set(quest_giver.values())
    spawns = {}
    for r in sqlparse.parse_rows(sql, "creature"):
        npc = r.get("id") or 0
        if npc in giver_npcs:
            spawns.setdefault(npc, []).append(
                {"map": r.get("map") or 0, "x": r.get("position_x") or 0.0,
                 "y": r.get("position_y") or 0.0})
    # PrevQuestId je Quest (aus den schon geparsten quest_rows)
    prev_by_quest = {row["entry"]: (row.get("PrevQuestId") or 0) for row in quest_rows}

    quest_detail = {}
    giver_names_en = {}
    giver_names_de = {}
    for qid in quests_core:                      # nur ausgelieferte Quests
        giver = quest_giver.get(qid, 0)
        prev = prev_by_quest.get(qid, 0) or 0
        coords = None
        if giver:
            giver_names_en[giver] = ctempl.get(giver) or ""
            giver_names_de[giver] = cloc.get(giver) or ctempl.get(giver) or ""
            zone = quests_core[qid][3]           # zoneId aus quests_core-Tupel
            bounds = wma.get(zone) if zone and zone > 0 else None
            if bounds:
                xy = transform.pick_spawn_coords(spawns.get(giver, []), bounds)
                if xy:
                    coords = (int(round(xy[0] * 10)), int(round(xy[1] * 10)))
        quest_detail[qid] = [giver, prev, coords[0] if coords else None,
                             coords[1] if coords else None]
```
4. Schreib-Aufrufe ergänzen (bei den anderen `_write`):
```python
    _write(out_dir, "quest_detail.lua", "QRB_QuestDetail", quest_detail)
    _write(out_dir, "givers_enUS.lua", "QRB_GiverNames_enUS", giver_names_en)
    _write(out_dir, "givers_deDE.lua", "QRB_GiverNames_deDE", giver_names_de)
```

- [ ] **Step 5: Grün + volle Suite**

Run: `cd build-tool && python -m pytest -q`
Expected: PASS (alle Tests, inkl. neuer Detail-Test).

- [ ] **Step 6: Commit**
```bash
git add build-tool/questrewardbuilder/build.py build-tool/tests
git commit -m "feat: build quest giver, coordinates and prereq detail data"
```

---

## Task 5: Echte Daten erzeugen + Koordinaten validieren

**Files:** Ausgabe nach `QuestRewardBrowser/data/`.

- [ ] **Step 1: Regenerieren**

Run: `cd build-tool && python -m questrewardbuilder.build --src ./classic-db --out ../QuestRewardBrowser/data`
Expected: `Erzeugt: <n> Quests, <m> Items`; zusätzlich `quest_detail.lua`, `givers_enUS.lua`, `givers_deDE.lua` in `QuestRewardBrowser/data/`.

(Falls `build.py`'s `main()` die neuen Dateien nicht schreibt: sicherstellen, dass `run()` ohne explizite Pfade die Default-`WMA_RESOURCE` nutzt — `main` ruft `run(src_dir=…, out_dir=…)`.)

- [ ] **Step 2: Lua-Gültigkeit**

Run: `lua -e "for _,f in ipairs({'quest_detail','givers_deDE','givers_enUS'}) do assert(loadfile('QuestRewardBrowser/data/'..f..'.lua')) end print('OK')"`
Expected: `OK`.

- [ ] **Step 3: Koordinaten gegen Wowhead validieren**

Ein kurzes Lua-Skript lädt quest_detail + givers + quests/zones und gibt für 5 bekannte Quests Questgeber-Name + (x,y) + Gebiet aus. Diese mit der jeweiligen Wowhead-Classic-Quest-Seite vergleichen (Questgeber-Position). Abweichung > ~3 → WorldMapArea-Grenzen/Formel prüfen (Achsen vertauscht? `top`/`bottom` invertiert?). Beispiel-Skript:
```bash
cd QuestRewardBrowser && lua - <<'EOF'
for _,f in ipairs({"quests_core","quests_deDE","zones_deDE","quest_detail","givers_deDE"}) do dofile("data/"..f..".lua") end
local shown=0
for qid,d in pairs(QRB_QuestDetail) do
  if d[3] and shown<8 then
    local giver = QRB_GiverNames_deDE[d[1]] or "?"
    print(("%s | Geber: %s (%.1f, %.1f) | Gebiet %d"):format(QRB_QuestNames_deDE[qid] or qid, giver, d[3]/10, d[4]/10, QRB_Quests[qid][3]))
    shown=shown+1
  end
end
EOF
```
Stichproben auf Wowhead (`https://www.wowhead.com/classic/de/quest=<qid>`) gegenchecken. Dokumentieren; bei systematischem Versatz Formel/Grenzen korrigieren und ab Task 2 erneut testen.

- [ ] **Step 4: Commit der erzeugten Daten**
```bash
git add QuestRewardBrowser/data/*.lua
git commit -m "data: regenerate with quest giver, coordinates, prereq"
```

---

## Self-Review (durchgeführt)

**Spec-Abdeckung (Abschnitt 3):** creature*-Tabellen + PrevQuestId → Task 4. Questgeber + Name dt./engl. → Task 4. Koordinaten-Umrechnung + WorldMapArea + Spawn-Auswahl + Fallback → Task 1–4. Neue Datendateien (`quest_detail`, `givers_*`) → Task 4. Validierung → Task 5. ✓

**Placeholder-Scan:** Die WorldMapArea-Daten (Task 1) und die `mini_quest_template.sql`-PrevQuestId-Anpassung (Task 4 Step 1) sind Daten-/Fixture-Schritte mit konkreter Anleitung + Prüfung, keine Code-Platzhalter. Konvert-/Validier-Skripte sind vollständig angegeben.

**Typ-Konsistenz:** `world_to_zone`→`pick_spawn_coords`→`build.run` konsistent; `quest_detail`-Zeile `[giver, prev, x, y]` (x,y = Zonen-Koord ×10 int oder nil). `quests_core[qid][3]` = zoneId (bestehendes Format). `_write`/`emit_file` akzeptieren int-Keys + Listenwerte (bereits vorhanden). ✓

**Risiko:** Achsen-/Vorzeichen-Konvention der WorldMapArea-Formel ist die häufigste Fehlerquelle — Task 5 Step 3 validiert sie explizit gegen Wowhead, bevor Plan 2 darauf aufsetzt.
