# Build-Tool Implementation Plan (Plan 1 von 2)

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Ein eigenständiges Python-CLI-Tool, das cmangos `classic-db` SQL-Dumps einliest und die fertigen Lua-Datendateien für das WoW-Addon erzeugt (Quests mit Item-Belohnungen + deren Items, enUS/deDE, Gebiete).

**Architecture:** Reine Python-Standardbibliothek, kein MySQL-Server. Drei Schichten: (1) `sqlparse` parst CREATE-TABLE-Spalten + INSERT-Zeilen aus den SQL-Dateien zu Dict-Zeilen; (2) `transform` filtert/leitet ab (Fraktion, Slot, Klassen-Maske, Rüstungstyp, Belohnungs-Items, Quest-Level); (3) `luaemit` serialisiert zu deterministischem Lua. `build.py` verdrahtet alles als CLI.

**Tech Stack:** Python 3.10+ (nur stdlib), pytest 9 (Tests), Lua 5.4 (nur für End-to-End-Validierung der Ausgabe).

**Spec:** `docs/superpowers/specs/2026-06-23-quest-reward-browser-design.md` (Abschnitte 4 + 5).

---

## File Structure

```
build-tool/
  questrewardbuilder/
    __init__.py          # leer (Paket-Marker)
    sqlparse.py          # SQL CREATE/INSERT → Liste von Dict-Zeilen
    transform.py         # Ableitungen + Filter + Record-Aufbau
    luaemit.py           # Python-Werte → Lua-Quelltext
    build.py             # CLI-Orchestrierung: Eingaben → 8 Lua-Dateien
  resources/
    zones.tsv            # areaId \t enUS \t deDE  (+ negative QuestSort-Kategorien)
  tests/
    __init__.py
    fixtures/
      mini_item_template.sql
      mini_quest_template.sql
      mini_locales_item.sql
      mini_locales_quest.sql
    test_sqlparse.py
    test_transform.py
    test_luaemit.py
    test_build_integration.py
  pytest.ini
  requirements-dev.txt
  README.md
```

Erzeugte Ausgabe (Ziel: `../QuestRewardBrowser/data/`): `quests_core.lua`, `items_core.lua`, `names_enUS.lua`, `names_deDE.lua`, `quests_enUS.lua`, `quests_deDE.lua`, `zones_enUS.lua`, `zones_deDE.lua`.

**Datenschema-Verfeinerung ggü. Spec:** `items_core.lua`-Zeile ist `{quality, itemLevel, reqLevel, slot, classMask, armorType}` — gegenüber dem Spec ist `armorType` (Platte/Kette/Leder/Stoff/`nil`) ergänzt, damit der Gear-Tab Klassen-Tauglichkeit sauber bestimmen kann. `classMask` ist die echte Klassen-Bitmaske (Allianz aller Klassen = 1503), nicht der illustrative Spec-Wert.

---

## Task 1: Projekt-Gerüst

**Files:**
- Create: `build-tool/questrewardbuilder/__init__.py` (leer)
- Create: `build-tool/tests/__init__.py` (leer)
- Create: `build-tool/pytest.ini`
- Create: `build-tool/requirements-dev.txt`
- Create: `build-tool/README.md`
- Create: `build-tool/.gitignore`

- [ ] **Step 1: Paket- und Testordner anlegen**

`build-tool/questrewardbuilder/__init__.py` und `build-tool/tests/__init__.py` als leere Dateien erstellen.

- [ ] **Step 2: pytest-Konfiguration**

`build-tool/pytest.ini`:
```ini
[pytest]
testpaths = tests
python_files = test_*.py
addopts = -q
```

- [ ] **Step 3: Dev-Abhängigkeiten + README + gitignore**

`build-tool/requirements-dev.txt`:
```text
pytest>=8
```

`build-tool/README.md`:
```markdown
# QuestRewardBuilder

Erzeugt die Lua-Datendateien für das WoW-Addon QuestRewardBrowser aus cmangos `classic-db` SQL-Dumps.

## Nutzung
1. cmangos `classic-db` SQL-Dateien in einen Ordner legen (z. B. `./classic-db/`).
2. `python -m questrewardbuilder.build --src ./classic-db --out ../QuestRewardBrowser/data`

Nur Python-Standardbibliothek nötig. Tests: `pip install -r requirements-dev.txt && pytest`.

Datenquelle: cmangos/classic-db (Community-Content-DB, WoW 1.12 ≈ Classic Era).
```

`build-tool/.gitignore`:
```text
__pycache__/
*.pyc
classic-db/
```

- [ ] **Step 4: Tests laufen lassen (leer)**

Run: `cd build-tool && python -m pytest`
Expected: `no tests ran` (exit code 5) — bestätigt, dass pytest die Konfiguration findet.

- [ ] **Step 5: Commit**

```bash
git add build-tool
git commit -m "chore: scaffold questrewardbuilder build tool"
```

---

## Task 2: SQL-Skalar- und Feld-Parsing

**Files:**
- Create: `build-tool/questrewardbuilder/sqlparse.py`
- Test: `build-tool/tests/test_sqlparse.py`

- [ ] **Step 1: Failing test für Skalar- und Feldzerlegung**

`build-tool/tests/test_sqlparse.py`:
```python
from questrewardbuilder import sqlparse


def test_parse_scalar_handles_types():
    assert sqlparse.parse_scalar("4977") == 4977
    assert sqlparse.parse_scalar("-1") == -1
    assert sqlparse.parse_scalar("2.5") == 2.5
    assert sqlparse.parse_scalar("NULL") is None
    assert sqlparse.parse_scalar("'Worn Mail Boots'") == "Worn Mail Boots"


def test_parse_scalar_unescapes_strings():
    assert sqlparse.parse_scalar(r"'Sld\'s Boots'") == "Sld's Boots"
    assert sqlparse.parse_scalar("'two''quote'") == "two'quote"


def test_split_fields_respects_quoted_commas():
    fields = sqlparse.split_fields("4977,'Boots, worn',22,NULL")
    assert fields == ["4977", "'Boots, worn'", "22", "NULL"]
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_sqlparse.py -v`
Expected: FAIL — `ModuleNotFoundError` bzw. `AttributeError: parse_scalar`.

- [ ] **Step 3: Implementierung**

`build-tool/questrewardbuilder/sqlparse.py`:
```python
"""Parst MySQL-Dump-Fragmente (CREATE TABLE + INSERT) ohne DB-Server."""


def parse_scalar(token):
    token = token.strip()
    if token.upper() == "NULL":
        return None
    if len(token) >= 2 and token[0] == "'" and token[-1] == "'":
        body = token[1:-1]
        out = []
        i = 0
        while i < len(body):
            ch = body[i]
            if ch == "\\" and i + 1 < len(body):
                nxt = body[i + 1]
                out.append({"n": "\n", "r": "\r", "t": "\t"}.get(nxt, nxt))
                i += 2
                continue
            if ch == "'" and i + 1 < len(body) and body[i + 1] == "'":
                out.append("'")
                i += 2
                continue
            out.append(ch)
            i += 1
        return "".join(out)
    try:
        return int(token)
    except ValueError:
        try:
            return float(token)
        except ValueError:
            return token


def split_fields(tuple_body):
    fields = []
    cur = []
    in_str = False
    esc = False
    for ch in tuple_body:
        if in_str:
            cur.append(ch)
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == "'":
                in_str = False
            continue
        if ch == "'":
            in_str = True
            cur.append(ch)
        elif ch == ",":
            fields.append("".join(cur))
            cur = []
        else:
            cur.append(ch)
    fields.append("".join(cur))
    return [f.strip() for f in fields]
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_sqlparse.py -v`
Expected: PASS (3 Tests).

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/sqlparse.py build-tool/tests/test_sqlparse.py
git commit -m "feat: sql scalar and field parsing"
```

---

## Task 3: CREATE-TABLE-Spalten parsen

**Files:**
- Modify: `build-tool/questrewardbuilder/sqlparse.py`
- Test: `build-tool/tests/test_sqlparse.py`

- [ ] **Step 1: Failing test**

An `build-tool/tests/test_sqlparse.py` anhängen:
```python
CREATE_SQL = (
    "CREATE TABLE `item_template` (\n"
    "  `entry` int(11) unsigned NOT NULL DEFAULT '0',\n"
    "  `class` tinyint(3) NOT NULL DEFAULT '0',\n"
    "  `name` varchar(255) NOT NULL DEFAULT '',\n"
    "  `Quality` tinyint(3) NOT NULL DEFAULT '0',\n"
    "  PRIMARY KEY (`entry`),\n"
    "  KEY `idx_name` (`name`)\n"
    ") ENGINE=InnoDB DEFAULT CHARSET=utf8;\n"
)


def test_parse_columns_returns_only_column_names_in_order():
    cols = sqlparse.parse_columns(CREATE_SQL, "item_template")
    assert cols == ["entry", "class", "name", "Quality"]
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_sqlparse.py::test_parse_columns_returns_only_column_names_in_order -v`
Expected: FAIL — `AttributeError: parse_columns`.

- [ ] **Step 3: Implementierung**

An `build-tool/questrewardbuilder/sqlparse.py` anhängen:
```python
import re

_NON_COLUMN = {
    "PRIMARY", "KEY", "UNIQUE", "CONSTRAINT", "INDEX", "FULLTEXT", "SPATIAL",
}


def _find_paren_block(text, start):
    """text[start] muss '(' sein. Liefert (inhalt, index_nach_schliessender_klammer)."""
    assert text[start] == "("
    depth = 0
    in_str = False
    esc = False
    i = start
    while i < len(text):
        ch = text[i]
        if in_str:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == "'":
                in_str = False
        elif ch == "'":
            in_str = True
        elif ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return text[start + 1:i], i + 1
        i += 1
    raise ValueError("unbalanced parentheses")


def parse_columns(sql, table):
    m = re.search(
        r"CREATE TABLE\s+[`\"]?" + re.escape(table) + r"[`\"]?(?![A-Za-z0-9_])\s*",
        sql, re.IGNORECASE,
    )
    if not m:
        raise ValueError("CREATE TABLE for %r not found" % table)
    open_idx = sql.index("(", m.end())
    body, _ = _find_paren_block(sql, open_idx)
    cols = []
    depth = 0
    for raw in body.split("\n"):
        line = raw.strip()
        # Klammertiefe grob mitführen, damit enum(...)-Inhalte ignoriert werden
        cm = re.match(r"[`\"]([A-Za-z0-9_]+)[`\"]", line)
        if cm and cm.group(1).upper() not in _NON_COLUMN and depth == 0:
            cols.append(cm.group(1))
        depth += line.count("(") - line.count(")")
    return cols
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_sqlparse.py -v`
Expected: PASS (4 Tests).

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/sqlparse.py build-tool/tests/test_sqlparse.py
git commit -m "feat: parse CREATE TABLE column order"
```

---

## Task 4: INSERT-Zeilen zu Dicts parsen

**Files:**
- Modify: `build-tool/questrewardbuilder/sqlparse.py`
- Test: `build-tool/tests/test_sqlparse.py`

- [ ] **Step 1: Failing test**

An `build-tool/tests/test_sqlparse.py` anhängen:
```python
INSERT_SQL = CREATE_SQL + (
    "INSERT INTO `item_template` VALUES "
    "(4977,4,'Worn Mail Boots',2),"
    "(1234,2,'Cloth Cap',1);\n"
)


def test_parse_rows_maps_values_to_columns():
    rows = sqlparse.parse_rows(INSERT_SQL, "item_template")
    assert rows == [
        {"entry": 4977, "class": 4, "name": "Worn Mail Boots", "Quality": 2},
        {"entry": 1234, "class": 2, "name": "Cloth Cap", "Quality": 1},
    ]


def test_parse_rows_honours_explicit_insert_columns():
    sql = CREATE_SQL + "INSERT INTO `item_template` (`entry`,`name`) VALUES (7,'X');\n"
    rows = sqlparse.parse_rows(sql, "item_template")
    assert rows == [{"entry": 7, "name": "X"}]
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_sqlparse.py -k parse_rows -v`
Expected: FAIL — `AttributeError: parse_rows`.

- [ ] **Step 3: Implementierung**

An `build-tool/questrewardbuilder/sqlparse.py` anhängen:
```python
def _split_tuples(values_blob):
    tuples = []
    cur = []
    depth = 0
    in_str = False
    esc = False
    for ch in values_blob:
        if in_str:
            cur.append(ch)
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == "'":
                in_str = False
            continue
        if ch == "'":
            in_str = True
            cur.append(ch)
        elif ch == "(":
            depth += 1
            if depth > 1:
                cur.append(ch)
        elif ch == ")":
            depth -= 1
            if depth == 0:
                tuples.append("".join(cur))
                cur = []
            else:
                cur.append(ch)
        elif ch == ";" and depth == 0:
            break
        elif depth >= 1:
            cur.append(ch)
    return tuples


def parse_rows(sql, table):
    default_cols = parse_columns(sql, table)
    rows = []
    pattern = re.compile(
        r"INSERT INTO\s+[`\"]?" + re.escape(table)
        + r"[`\"]?(?![A-Za-z0-9_])\s*(\([^)]*\))?\s*VALUES",
        re.IGNORECASE,
    )
    for m in pattern.finditer(sql):
        if m.group(1):
            cols = [c.strip(" `\"") for c in m.group(1)[1:-1].split(",")]
        else:
            cols = default_cols
        blob = sql[m.end():]
        for tup in _split_tuples(blob):
            values = [parse_scalar(f) for f in split_fields(tup)]
            if len(values) == len(cols):
                rows.append(dict(zip(cols, values)))
    return rows
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_sqlparse.py -v`
Expected: PASS (6 Tests).

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/sqlparse.py build-tool/tests/test_sqlparse.py
git commit -m "feat: parse INSERT rows into dicts"
```

---

## Task 5: Fraktions-Ableitung

**Files:**
- Create: `build-tool/questrewardbuilder/transform.py`
- Test: `build-tool/tests/test_transform.py`

- [ ] **Step 1: Failing test**

`build-tool/tests/test_transform.py`:
```python
from questrewardbuilder import transform


def test_derive_faction():
    assert transform.derive_faction(0) == "B"
    assert transform.derive_faction(-1) == "B"
    assert transform.derive_faction(77) == "A"      # alle Allianz-Rassen
    assert transform.derive_faction(178) == "H"     # alle Horde-Rassen
    assert transform.derive_faction(1) == "A"       # nur Mensch
    assert transform.derive_faction(2) == "H"       # nur Ork
    assert transform.derive_faction(255) == "B"     # gemischt
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_transform.py::test_derive_faction -v`
Expected: FAIL — `ModuleNotFoundError`.

- [ ] **Step 3: Implementierung**

`build-tool/questrewardbuilder/transform.py`:
```python
"""Ableitungen, Filter und Record-Aufbau aus den geparsten SQL-Zeilen."""

ALLIANCE_MASK = 1 | 4 | 8 | 64       # Mensch, Zwerg, Nachtelf, Gnom = 77
HORDE_MASK = 2 | 16 | 32 | 128       # Ork, Untot, Tauren, Troll = 178


def derive_faction(required_races):
    if required_races is None or required_races <= 0:
        return "B"
    a = required_races & ALLIANCE_MASK
    h = required_races & HORDE_MASK
    if a and not h:
        return "A"
    if h and not a:
        return "H"
    return "B"
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -v`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/transform.py build-tool/tests/test_transform.py
git commit -m "feat: derive quest faction from RequiredRaces"
```

---

## Task 6: Slot-Mapping aus InventoryType

**Files:**
- Modify: `build-tool/questrewardbuilder/transform.py`
- Test: `build-tool/tests/test_transform.py`

- [ ] **Step 1: Failing test**

An `build-tool/tests/test_transform.py` anhängen:
```python
def test_map_slot():
    assert transform.map_slot(1) == "head"
    assert transform.map_slot(5) == "chest"
    assert transform.map_slot(20) == "chest"     # Robe
    assert transform.map_slot(8) == "feet"
    assert transform.map_slot(13) == "weapon1h"
    assert transform.map_slot(17) == "weapon2h"
    assert transform.map_slot(16) == "back"
    assert transform.map_slot(0) is None         # nicht anlegbar
    assert transform.map_slot(18) is None         # Tasche
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_transform.py::test_map_slot -v`
Expected: FAIL — `AttributeError: map_slot`.

- [ ] **Step 3: Implementierung**

An `build-tool/questrewardbuilder/transform.py` anhängen:
```python
SLOT_MAP = {
    1: "head", 2: "neck", 3: "shoulder", 4: "shirt", 5: "chest",
    6: "waist", 7: "legs", 8: "feet", 9: "wrist", 10: "hands",
    11: "finger", 12: "trinket", 13: "weapon1h", 14: "offhand",
    15: "ranged", 16: "back", 17: "weapon2h", 19: "tabard",
    20: "chest", 21: "weapon1h", 22: "weapon1h", 23: "offhand",
    25: "thrown", 26: "ranged", 28: "relic",
}


def map_slot(inventory_type):
    return SLOT_MAP.get(inventory_type)
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -v`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/transform.py build-tool/tests/test_transform.py
git commit -m "feat: map InventoryType to display slot"
```

---

## Task 7: Klassen-Maske und Rüstungstyp

**Files:**
- Modify: `build-tool/questrewardbuilder/transform.py`
- Test: `build-tool/tests/test_transform.py`

- [ ] **Step 1: Failing test**

An `build-tool/tests/test_transform.py` anhängen:
```python
def test_normalize_class_mask():
    assert transform.normalize_class_mask(0) == transform.ALL_CLASSES_MASK
    assert transform.normalize_class_mask(-1) == transform.ALL_CLASSES_MASK
    assert transform.normalize_class_mask(1) == 1          # nur Krieger
    assert transform.normalize_class_mask(1503) == transform.ALL_CLASSES_MASK


def test_map_armor_type():
    # item class 4 = Rüstung; subclass 1=Stoff,2=Leder,3=Kette,4=Platte,6=Schild
    assert transform.map_armor_type(4, 1) == "cloth"
    assert transform.map_armor_type(4, 2) == "leather"
    assert transform.map_armor_type(4, 3) == "mail"
    assert transform.map_armor_type(4, 4) == "plate"
    assert transform.map_armor_type(4, 6) == "shield"
    assert transform.map_armor_type(4, 0) is None          # Schmuck/Misc
    assert transform.map_armor_type(2, 7) is None          # Waffe → kein Rüstungstyp
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -k "class_mask or armor_type" -v`
Expected: FAIL — `AttributeError`.

- [ ] **Step 3: Implementierung**

An `build-tool/questrewardbuilder/transform.py` anhängen:
```python
# Klassen-Bits (Classic): Krieger1 Pala2 Jäger4 Schurke8 Priester16
# Schamane64 Magier128 Hexer256 Druide1024
ALL_CLASSES_MASK = 1 | 2 | 4 | 8 | 16 | 64 | 128 | 256 | 1024  # = 1503

ITEM_CLASS_ARMOR = 4
ARMOR_SUBCLASS_MAP = {1: "cloth", 2: "leather", 3: "mail", 4: "plate", 6: "shield"}


def normalize_class_mask(allowable_class):
    if allowable_class is None or allowable_class <= 0:
        return ALL_CLASSES_MASK
    return allowable_class & ALL_CLASSES_MASK


def map_armor_type(item_class, subclass):
    if item_class != ITEM_CLASS_ARMOR:
        return None
    return ARMOR_SUBCLASS_MAP.get(subclass)
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -v`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/transform.py build-tool/tests/test_transform.py
git commit -m "feat: normalize class mask and armor type"
```

---

## Task 8: Belohnungs-Items + Quest-Record-Aufbau

**Files:**
- Modify: `build-tool/questrewardbuilder/transform.py`
- Test: `build-tool/tests/test_transform.py`

- [ ] **Step 1: Failing test**

An `build-tool/tests/test_transform.py` anhängen:
```python
def _quest_row(**over):
    row = {"entry": 13, "Title": "Q", "MinLevel": 5, "QuestLevel": 6,
           "ZoneOrSort": 12, "RequiredRaces": 77}
    for i in range(1, 5):
        row["RewItemId%d" % i] = 0
        row["RewItemCount%d" % i] = 0
    for i in range(1, 7):
        row["RewChoiceItemId%d" % i] = 0
        row["RewChoiceItemCount%d" % i] = 0
    row.update(over)
    return row


def test_reward_item_ids_collects_and_dedupes_in_order():
    row = _quest_row(RewItemId1=100, RewChoiceItemId1=200, RewChoiceItemId2=100)
    assert transform.reward_item_ids(row) == [100, 200]


def test_display_level_prefers_quest_level():
    assert transform.display_level(_quest_row(QuestLevel=6, MinLevel=5)) == 6
    assert transform.display_level(_quest_row(QuestLevel=0, MinLevel=5)) == 5


def test_build_quest_record_returns_none_without_item_rewards():
    assert transform.build_quest_record(_quest_row()) is None


def test_build_quest_record_shape():
    rec = transform.build_quest_record(_quest_row(RewItemId1=4977))
    assert rec == {
        "questId": 13, "minLevel": 5, "questLevel": 6,
        "zoneId": 12, "faction": "A", "rewardItems": [4977],
    }
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -k "reward or display_level or quest_record" -v`
Expected: FAIL — `AttributeError`.

- [ ] **Step 3: Implementierung**

An `build-tool/questrewardbuilder/transform.py` anhängen:
```python
REWARD_FIELDS = ["RewItemId%d" % i for i in range(1, 5)] + \
                ["RewChoiceItemId%d" % i for i in range(1, 7)]


def reward_item_ids(quest_row):
    ids = []
    for field in REWARD_FIELDS:
        item_id = quest_row.get(field) or 0
        if item_id and item_id not in ids:
            ids.append(item_id)
    return ids


def display_level(quest_row):
    ql = quest_row.get("QuestLevel") or 0
    if ql > 0:
        return ql
    return quest_row.get("MinLevel") or 0


def build_quest_record(quest_row):
    items = reward_item_ids(quest_row)
    if not items:
        return None
    return {
        "questId": quest_row["entry"],
        "minLevel": quest_row.get("MinLevel") or 0,
        "questLevel": display_level(quest_row),
        "zoneId": quest_row.get("ZoneOrSort") or 0,
        "faction": derive_faction(quest_row.get("RequiredRaces")),
        "rewardItems": items,
    }
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -v`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/transform.py build-tool/tests/test_transform.py
git commit -m "feat: build quest records with item rewards"
```

---

## Task 9: Item-Record-Aufbau

**Files:**
- Modify: `build-tool/questrewardbuilder/transform.py`
- Test: `build-tool/tests/test_transform.py`

- [ ] **Step 1: Failing test**

An `build-tool/tests/test_transform.py` anhängen:
```python
def test_build_item_record_shape():
    item_row = {"entry": 4977, "class": 4, "subclass": 3, "name": "Worn Mail Boots",
                "Quality": 2, "ItemLevel": 22, "RequiredLevel": 17,
                "InventoryType": 8, "AllowableClass": 0}
    rec = transform.build_item_record(item_row)
    assert rec == {
        "itemId": 4977, "quality": 2, "itemLevel": 22, "reqLevel": 17,
        "slot": "feet", "classMask": transform.ALL_CLASSES_MASK, "armorType": "mail",
    }
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_transform.py::test_build_item_record_shape -v`
Expected: FAIL — `AttributeError: build_item_record`.

- [ ] **Step 3: Implementierung**

An `build-tool/questrewardbuilder/transform.py` anhängen:
```python
def build_item_record(item_row):
    return {
        "itemId": item_row["entry"],
        "quality": item_row.get("Quality") or 0,
        "itemLevel": item_row.get("ItemLevel") or 0,
        "reqLevel": item_row.get("RequiredLevel") or 0,
        "slot": map_slot(item_row.get("InventoryType") or 0),
        "classMask": normalize_class_mask(item_row.get("AllowableClass")),
        "armorType": map_armor_type(item_row.get("class") or 0,
                                    item_row.get("subclass") or 0),
    }
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -v`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/transform.py build-tool/tests/test_transform.py
git commit -m "feat: build item records"
```

---

## Task 10: Lua-Serialisierung

**Files:**
- Create: `build-tool/questrewardbuilder/luaemit.py`
- Test: `build-tool/tests/test_luaemit.py`

- [ ] **Step 1: Failing test**

`build-tool/tests/test_luaemit.py`:
```python
from questrewardbuilder import luaemit


def test_lua_value_scalars():
    assert luaemit.lua_value(5) == "5"
    assert luaemit.lua_value(None) == "nil"
    assert luaemit.lua_value("a\"b") == '"a\\"b"'
    assert luaemit.lua_value([1, 2, 3]) == "{1,2,3}"
    assert luaemit.lua_value([1, None, "x"]) == '{1,nil,"x"}'


def test_emit_file_sorts_integer_keys():
    mapping = {10: [1, 2], 2: [3]}
    out = luaemit.emit_file("QRB_Test", mapping)
    assert out == (
        "QRB_Test = {\n"
        "[2]={3},\n"
        "[10]={1,2},\n"
        "}\n"
    )
```

- [ ] **Step 2: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_luaemit.py -v`
Expected: FAIL — `ModuleNotFoundError`.

- [ ] **Step 3: Implementierung**

`build-tool/questrewardbuilder/luaemit.py`:
```python
"""Serialisiert Python-Werte zu deterministischem Lua-Quelltext."""


def lua_string(text):
    escaped = (
        text.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\n", "\\n")
        .replace("\r", "\\r")
    )
    return '"%s"' % escaped


def lua_value(value):
    if value is None:
        return "nil"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        return repr(value)
    if isinstance(value, str):
        return lua_string(value)
    if isinstance(value, (list, tuple)):
        return "{" + ",".join(lua_value(v) for v in value) + "}"
    raise TypeError("unsupported Lua value: %r" % (value,))


def emit_file(global_name, mapping):
    lines = ["%s = {" % global_name]
    for key in sorted(mapping):
        lines.append("[%d]=%s," % (key, lua_value(mapping[key])))
    lines.append("}")
    return "\n".join(lines) + "\n"
```

- [ ] **Step 4: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_luaemit.py -v`
Expected: PASS.

- [ ] **Step 5: Commit**

```bash
git add build-tool/questrewardbuilder/luaemit.py build-tool/tests/test_luaemit.py
git commit -m "feat: deterministic lua serialization"
```

---

## Task 11: Zonen-Ressource

**Files:**
- Create: `build-tool/resources/zones.tsv`
- Test: `build-tool/tests/test_transform.py`
- Modify: `build-tool/questrewardbuilder/transform.py`

- [ ] **Step 1: Zonen-Ressource anlegen**

`build-tool/resources/zones.tsv` (Spalten: `areaId`, `enUS`, `deDE`, durch Tab getrennt; negative IDs = QuestSort-Kategorien):
```tsv
1	Dun Morogh	Dun Morogh
3	Badlands	Ödland
4	Blasted Lands	Verwüstete Lande
8	Swamp of Sorrows	Sumpf des Elends
10	Duskwood	Düsterwald
11	Wetlands	Sumpfland
12	Elwynn Forest	Wald von Elwynn
14	Durotar	Durotar
15	Dustwallow Marsh	Düstermarschen
16	Azshara	Azshara
17	The Barrens	Das Brachland
28	Western Plaguelands	Westliche Pestländer
33	Stranglethorn Vale	Schlingendorntal
38	Loch Modan	Loch Modan
40	Westfall	Westfall
41	Deadwind Pass	Todeswindpass
44	Redridge Mountains	Rotkammgebirge
45	Arathi Highlands	Hochland von Arathi
46	Burning Steppes	Brennende Steppe
47	The Hinterlands	Hinterland
51	Searing Gorge	Sengende Schlucht
85	Tirisfal Glades	Tirisfal-Lichtungen
130	Silverpine Forest	Silberwald
139	Eastern Plaguelands	Östliche Pestländer
141	Teldrassil	Teldrassil
148	Darkshore	Dunkelküste
215	Mulgore	Mulgore
267	Hillsbrad Foothills	Vorgebirge des Hügellands
331	Ashenvale	Eschental
357	Feralas	Feralas
361	Felwood	Teufelswald
400	Thousand Needles	Tausend Nadeln
405	Desolace	Desolace
406	Stonetalon Mountains	Steinkrallengebirge
440	Tanaris	Tanaris
490	Un'Goro Crater	Krater von Un'Goro
493	Moonglade	Mondlichtung
618	Winterspring	Winterquell
1377	Silithus	Silithus
1519	Stormwind City	Sturmwind
1537	Ironforge	Eisenschmiede
1637	Orgrimmar	Orgrimmar
1638	Thunder Bluff	Donnerfels
1657	Darnassus	Darnassus
-1	Other	Sonstige
```

- [ ] **Step 2: Failing test für Zonen-Lader**

An `build-tool/tests/test_transform.py` anhängen:
```python
import os

RES = os.path.join(os.path.dirname(__file__), "..", "resources", "zones.tsv")


def test_load_zones_reads_both_locales():
    zones = transform.load_zones(RES)
    assert zones[12] == {"enUS": "Elwynn Forest", "deDE": "Wald von Elwynn"}
    assert zones[44]["deDE"] == "Rotkammgebirge"


def test_resolve_zone_name_falls_back_for_unknown_id():
    zones = transform.load_zones(RES)
    assert transform.resolve_zone_name(zones, 12, "deDE") == "Wald von Elwynn"
    assert transform.resolve_zone_name(zones, 99999, "enUS") == "Zone 99999"
    assert transform.resolve_zone_name(zones, -50, "deDE") == "Sonstige"
```

- [ ] **Step 3: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -k zone -v`
Expected: FAIL — `AttributeError: load_zones`.

- [ ] **Step 4: Implementierung**

An `build-tool/questrewardbuilder/transform.py` anhängen:
```python
def load_zones(tsv_path):
    zones = {}
    with open(tsv_path, encoding="utf-8") as handle:
        for line in handle:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 3:
                continue
            zones[int(parts[0])] = {"enUS": parts[1], "deDE": parts[2]}
    return zones


def resolve_zone_name(zones, zone_id, locale):
    entry = zones.get(zone_id)
    if entry:
        return entry[locale]
    if zone_id < 0:
        fallback = zones.get(-1)
        if fallback:
            return fallback[locale]
    return "Zone %d" % zone_id
```

- [ ] **Step 5: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_transform.py -v`
Expected: PASS.

- [ ] **Step 6: Commit**

```bash
git add build-tool/resources/zones.tsv build-tool/questrewardbuilder/transform.py build-tool/tests/test_transform.py
git commit -m "feat: zone name resource and resolver"
```

---

## Task 12: Build-Orchestrierung (CLI) + End-to-End-Test

**Files:**
- Create: `build-tool/questrewardbuilder/build.py`
- Create: `build-tool/tests/fixtures/mini_item_template.sql`
- Create: `build-tool/tests/fixtures/mini_quest_template.sql`
- Create: `build-tool/tests/fixtures/mini_locales_item.sql`
- Create: `build-tool/tests/fixtures/mini_locales_quest.sql`
- Test: `build-tool/tests/test_build_integration.py`

- [ ] **Step 1: Fixtures anlegen**

`build-tool/tests/fixtures/mini_item_template.sql`:
```sql
CREATE TABLE `item_template` (
  `entry` int(11) NOT NULL DEFAULT '0',
  `class` tinyint(3) NOT NULL DEFAULT '0',
  `subclass` tinyint(3) NOT NULL DEFAULT '0',
  `name` varchar(255) NOT NULL DEFAULT '',
  `Quality` tinyint(3) NOT NULL DEFAULT '0',
  `InventoryType` tinyint(3) NOT NULL DEFAULT '0',
  `AllowableClass` mediumint(8) NOT NULL DEFAULT '-1',
  `ItemLevel` smallint(5) NOT NULL DEFAULT '0',
  `RequiredLevel` tinyint(3) NOT NULL DEFAULT '0',
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
INSERT INTO `item_template` VALUES
(4977,4,3,'Worn Mail Boots',2,8,-1,22,17),
(1234,2,7,'Short Sword',1,13,1,18,15);
```

`build-tool/tests/fixtures/mini_quest_template.sql`:
```sql
CREATE TABLE `quest_template` (
  `entry` int(11) NOT NULL DEFAULT '0',
  `Title` varchar(255) NOT NULL DEFAULT '',
  `MinLevel` tinyint(3) NOT NULL DEFAULT '0',
  `QuestLevel` smallint(5) NOT NULL DEFAULT '0',
  `ZoneOrSort` smallint(5) NOT NULL DEFAULT '0',
  `RequiredRaces` smallint(5) NOT NULL DEFAULT '0',
  `RewItemId1` int(11) NOT NULL DEFAULT '0',
  `RewItemId2` int(11) NOT NULL DEFAULT '0',
  `RewItemId3` int(11) NOT NULL DEFAULT '0',
  `RewItemId4` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId1` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId2` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId3` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId4` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId5` int(11) NOT NULL DEFAULT '0',
  `RewChoiceItemId6` int(11) NOT NULL DEFAULT '0',
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
INSERT INTO `quest_template` VALUES
(13,'Boots Quest',22,23,44,77,4977,0,0,0,0,0,0,0,0,0),
(14,'No Reward Quest',5,5,12,0,0,0,0,0,0,0,0,0,0,0),
(15,'Choice Quest',20,21,10,178,0,0,0,0,1234,0,0,0,0,0);
```

`build-tool/tests/fixtures/mini_locales_item.sql`:
```sql
CREATE TABLE `locales_item` (
  `entry` int(11) NOT NULL DEFAULT '0',
  `name_loc3` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
INSERT INTO `locales_item` VALUES
(4977,'Abgenutzte Kettenstiefel'),
(1234,'Kurzschwert');
```

`build-tool/tests/fixtures/mini_locales_quest.sql`:
```sql
CREATE TABLE `locales_quest` (
  `entry` int(11) NOT NULL DEFAULT '0',
  `Title_loc3` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
INSERT INTO `locales_quest` VALUES
(13,'Stiefel-Quest'),
(15,'Auswahl-Quest');
```

- [ ] **Step 2: Failing integration test**

`build-tool/tests/test_build_integration.py`:
```python
import os
import shutil
import subprocess

from questrewardbuilder import build

FIX = os.path.join(os.path.dirname(__file__), "fixtures")


def test_build_writes_all_lua_files(tmp_path):
    out = tmp_path / "data"
    build.run(src_dir=FIX, out_dir=str(out))

    expected = [
        "quests_core.lua", "items_core.lua",
        "names_enUS.lua", "names_deDE.lua",
        "quests_enUS.lua", "quests_deDE.lua",
        "zones_enUS.lua", "zones_deDE.lua",
    ]
    for name in expected:
        assert (out / name).exists(), name


def test_build_filters_quests_without_item_rewards(tmp_path):
    out = tmp_path / "data"
    build.run(src_dir=FIX, out_dir=str(out))
    quests = (out / "quests_core.lua").read_text(encoding="utf-8")
    assert "[13]=" in quests          # hat Item-Belohnung
    assert "[15]=" in quests          # Auswahl-Belohnung
    assert "[14]=" not in quests      # keine Item-Belohnung -> raus


def test_build_includes_only_referenced_items_and_german_names(tmp_path):
    out = tmp_path / "data"
    build.run(src_dir=FIX, out_dir=str(out))
    names_de = (out / "names_deDE.lua").read_text(encoding="utf-8")
    assert "Abgenutzte Kettenstiefel" in names_de
    assert "Kurzschwert" in names_de


def test_generated_lua_is_valid(tmp_path):
    if shutil.which("lua") is None:
        import pytest
        pytest.skip("lua interpreter not available")
    out = tmp_path / "data"
    build.run(src_dir=FIX, out_dir=str(out))
    # Lade alle Dateien nacheinander und prüfe Inhalte
    files = ["items_core.lua", "quests_core.lua", "names_deDE.lua"]
    script = "; ".join(
        'dofile("%s")' % str(out / f).replace("\\", "/") for f in files
    ) + "; assert(QRB_Quests[13]); assert(QRB_Items[4977]); assert(QRB_ItemNames_deDE[4977])"
    result = subprocess.run(["lua", "-e", script], capture_output=True, text=True)
    assert result.returncode == 0, result.stderr
```

- [ ] **Step 3: Test laufen lassen (fehlschlägt)**

Run: `cd build-tool && python -m pytest tests/test_build_integration.py -v`
Expected: FAIL — `ModuleNotFoundError: build` bzw. `AttributeError: run`.

- [ ] **Step 4: Implementierung**

`build-tool/questrewardbuilder/build.py`:
```python
"""CLI: liest cmangos classic-db SQL und erzeugt die Addon-Lua-Daten."""
import argparse
import glob
import os

from . import sqlparse, transform, luaemit

RESOURCES = os.path.join(os.path.dirname(__file__), "..", "resources", "zones.tsv")


def _read_all_sql(src_dir):
    parts = []
    for path in sorted(glob.glob(os.path.join(src_dir, "*.sql"))):
        with open(path, encoding="utf-8", errors="replace") as handle:
            parts.append(handle.read())
    return "\n".join(parts)


def run(src_dir, out_dir, zones_path=RESOURCES):
    sql = _read_all_sql(src_dir)
    quest_rows = sqlparse.parse_rows(sql, "quest_template")
    item_rows = {r["entry"]: r for r in sqlparse.parse_rows(sql, "item_template")}
    item_loc = {r["entry"]: r.get("name_loc3")
                for r in sqlparse.parse_rows(sql, "locales_item")}
    quest_loc = {r["entry"]: r.get("Title_loc3")
                 for r in sqlparse.parse_rows(sql, "locales_quest")}
    zones = transform.load_zones(zones_path)

    # Pass 1: Quest-Records bauen + referenzierte Item-IDs sammeln.
    quest_records = []
    referenced_items = set()
    for row in quest_rows:
        rec = transform.build_quest_record(row)
        if rec is None:
            continue
        quest_records.append((row, rec))
        referenced_items.update(rec["rewardItems"])

    # Items auflösen (nur solche mit item_template-Zeile).
    items_core = {}
    item_names_en = {}
    item_names_de = {}
    for item_id in referenced_items:
        row = item_rows.get(item_id)
        if row is None:
            continue
        irec = transform.build_item_record(row)
        items_core[item_id] = [irec["quality"], irec["itemLevel"], irec["reqLevel"],
                               irec["slot"], irec["classMask"], irec["armorType"]]
        item_names_en[item_id] = row.get("name") or ""
        item_names_de[item_id] = item_loc.get(item_id) or row.get("name") or ""

    # Pass 2: Quests schreiben, Belohnungen auf aufgelöste Items filtern,
    # Quests ohne verbleibende Item-Belohnung verwerfen (Konsistenz-Garantie:
    # jede ID in rewardItems existiert auch in QRB_Items + Namens-Tabellen).
    quests_core = {}
    quest_names_en = {}
    quest_names_de = {}
    referenced_zones = set()
    for row, rec in quest_records:
        rewards = [iid for iid in rec["rewardItems"] if iid in items_core]
        if not rewards:
            continue
        qid = rec["questId"]
        quests_core[qid] = [rec["minLevel"], rec["questLevel"], rec["zoneId"],
                            rec["faction"], rewards]
        quest_names_en[qid] = row.get("Title") or ""
        quest_names_de[qid] = quest_loc.get(qid) or row.get("Title") or ""
        referenced_zones.add(rec["zoneId"])

    zone_names_en = {z: transform.resolve_zone_name(zones, z, "enUS")
                     for z in referenced_zones}
    zone_names_de = {z: transform.resolve_zone_name(zones, z, "deDE")
                     for z in referenced_zones}

    os.makedirs(out_dir, exist_ok=True)
    # Sprachneutrale Kerndaten: ein globaler Name. Lokalisierte Dateien:
    # sprach-suffigierte Globals, damit enUS und deDE sich nicht überschreiben.
    _write(out_dir, "quests_core.lua", "QRB_Quests", quests_core)
    _write(out_dir, "items_core.lua", "QRB_Items", items_core)
    _write(out_dir, "names_enUS.lua", "QRB_ItemNames_enUS", item_names_en)
    _write(out_dir, "names_deDE.lua", "QRB_ItemNames_deDE", item_names_de)
    _write(out_dir, "quests_enUS.lua", "QRB_QuestNames_enUS", quest_names_en)
    _write(out_dir, "quests_deDE.lua", "QRB_QuestNames_deDE", quest_names_de)
    _write(out_dir, "zones_enUS.lua", "QRB_ZoneNames_enUS", zone_names_en)
    _write(out_dir, "zones_deDE.lua", "QRB_ZoneNames_deDE", zone_names_de)
    return {"quests": len(quests_core), "items": len(items_core)}


def _write(out_dir, filename, global_name, mapping):
    text = luaemit.emit_file(global_name, mapping)
    with open(os.path.join(out_dir, filename), "w", encoding="utf-8") as handle:
        handle.write(text)


def main(argv=None):
    parser = argparse.ArgumentParser(description="Build QuestRewardBrowser Lua data")
    parser.add_argument("--src", required=True, help="Ordner mit classic-db .sql Dateien")
    parser.add_argument("--out", required=True, help="Ziel-data-Ordner des Addons")
    args = parser.parse_args(argv)
    stats = run(src_dir=args.src, out_dir=args.out)
    print("Erzeugt: %d Quests, %d Items" % (stats["quests"], stats["items"]))


if __name__ == "__main__":
    main()
```

- [ ] **Step 5: Test laufen lassen (grün)**

Run: `cd build-tool && python -m pytest tests/test_build_integration.py -v`
Expected: PASS (4 Tests; der Lua-Validierungstest läuft, da `lua` vorhanden ist).

- [ ] **Step 6: Gesamte Suite + Commit**

Run: `cd build-tool && python -m pytest -v`
Expected: PASS (alle Tests).

```bash
git add build-tool/questrewardbuilder/build.py build-tool/tests
git commit -m "feat: build orchestration with end-to-end test"
```

---

## Self-Review (durchgeführt)

**Spec-Abdeckung (Abschnitte 4 + 5):**
- 4.2 Datenquelle/Tabellen → Task 4 (parse_rows je Tabelle), Task 12 (alle vier Tabellen gelesen). ✓
- 4.3 Felder → quest/item Felder in Task 8/9 verwendet; `Title_loc3`/`name_loc3` in Task 12. ✓
- 4.4 Verarbeitung Schritt 1–8 → Filter (Task 8), Fraktion (Task 5), Slot (Task 6), Klassen/Rüstung (Task 7), Zone (Task 11), Schreiben (Task 12). ✓
- 5 Datendateien (8 Stück, Schemas) → Task 10 (Format) + Task 12 (Inhalt/Reihenfolge). ✓ `armorType` ergänzt (im Header dokumentiert).

**Placeholder-Scan:** Keine TBD/TODO; jede Code-Datei vollständig. Zonen-Ressource enthält echte Daten + deterministischen Fallback (kein „Rest ausfüllen"). ✓

**Typ-Konsistenz:** `build_quest_record`-Felder (`questId/minLevel/questLevel/zoneId/faction/rewardItems`) werden in `build.run` exakt so gelesen; `build_item_record`-Felder ebenso. `emit_file` erwartet `{int: serialisierbar}` — alle Aufrufe übergeben int-Keys. ✓

**Bekannte Annahme fürs echte Datenmaterial:** Beim ersten Lauf gegen die echte `classic-db` die exakten Spaltennamen verifizieren (Spec Abschnitt 10, Punkt 5). Falls eine Spalte abweicht (z. B. `RequiredLevel`-Schreibweise), nur die Feldnamen in `transform`/`build` anpassen — die Parser-/Emit-Schichten bleiben unberührt.
