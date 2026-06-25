"""CLI: liest cmangos classic-db SQL und erzeugt die Addon-Lua-Daten."""
import argparse
import glob
import os

from . import sqlparse, transform, luaemit

RESOURCES = os.path.join(os.path.dirname(__file__), "..", "resources", "zones.tsv")
WMA_RESOURCE = os.path.join(os.path.dirname(__file__), "..", "resources", "worldmaparea.tsv")


def _rows_optional(sql, table):
    """Wie parse_rows, aber liefert [] wenn die Tabelle im Dump fehlt."""
    try:
        return sqlparse.parse_rows(sql, table)
    except ValueError:
        return []


def _read_all_sql(src_dir):
    parts = []
    for path in sorted(glob.glob(os.path.join(src_dir, "*.sql"))):
        with open(path, encoding="utf-8", errors="replace") as handle:
            parts.append(handle.read())
    return "\n".join(parts)


def run(src_dir, out_dir, zones_path=RESOURCES, worldmaparea_path=WMA_RESOURCE):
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
                               irec["slot"], irec["classMask"], irec["armorType"],
                               irec["weaponType"]]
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

    # --- Questgeber, Koordinaten, Vorquests ---
    wma = transform.load_worldmaparea(worldmaparea_path)
    quest_giver = {}
    for r in _rows_optional(sql, "creature_questrelation"):
        q = r.get("quest") or 0
        npc = r.get("id") or 0
        if q and npc and q not in quest_giver:
            quest_giver[q] = npc
    # creature_template nutzt großgeschriebene Spalten (Entry/Name), die Fixtures
    # kleingeschriebene -> beide Schreibweisen akzeptieren.
    ctempl = {}
    for r in _rows_optional(sql, "creature_template"):
        e = r.get("Entry", r.get("entry"))
        if e is not None:
            ctempl[e] = r.get("Name", r.get("name")) or ""
    cloc = {r["entry"]: r.get("name_loc3")
            for r in _rows_optional(sql, "locales_creature")}
    giver_npcs = set(quest_giver.values())
    spawns = {}
    for r in _rows_optional(sql, "creature"):
        npc = r.get("id") or 0
        if npc in giver_npcs:
            spawns.setdefault(npc, []).append(
                {"map": r.get("map") or 0, "x": r.get("position_x") or 0.0,
                 "y": r.get("position_y") or 0.0})
    prev_by_quest = {row["entry"]: (row.get("PrevQuestId") or 0) for row in quest_rows}

    quest_detail = {}
    giver_names_en = {}
    giver_names_de = {}
    for qid in quests_core:
        giver = quest_giver.get(qid, 0)
        prev = prev_by_quest.get(qid, 0) or 0
        coords = None
        if giver:
            giver_names_en[giver] = ctempl.get(giver) or ""
            giver_names_de[giver] = cloc.get(giver) or ctempl.get(giver) or ""
            zone = quests_core[qid][2]      # zoneId (3. Element des Quest-Tupels)
            bounds = wma.get(zone) if zone and zone > 0 else None
            if bounds:
                xy = transform.pick_spawn_coords(spawns.get(giver, []), bounds)
                if xy:
                    coords = (int(round(xy[0] * 10)), int(round(xy[1] * 10)))
        quest_detail[qid] = [giver, prev, coords[0] if coords else None,
                             coords[1] if coords else None]

    # --- Vorquest-Namen/-Ketten ---
    # Quests, die nur als Vorbedingung dienen, haben oft keine Item-Belohnung und
    # fehlen daher in quests_core. Damit die Vorquest-Kette echte Namen zeigt (statt
    # "Quest <id>") und weiter aufgelöst werden kann, Namen + prev-Verweis (+ Geber)
    # auch für alle transitiven Vorquests emittieren.
    title_by_id = {row["entry"]: (row.get("Title") or "") for row in quest_rows}
    prereq_ids = set()
    for qid in quests_core:
        p = prev_by_quest.get(qid, 0) or 0
        guard = set()
        while p and p != 0 and p not in guard:
            guard.add(p)
            if p not in quests_core:
                prereq_ids.add(p)
            p = prev_by_quest.get(p, 0) or 0
    for pid in prereq_ids:
        if pid in quest_detail:
            continue
        g = quest_giver.get(pid, 0)
        quest_detail[pid] = [g, prev_by_quest.get(pid, 0) or 0, None, None]
        quest_names_en[pid] = title_by_id.get(pid, "")
        quest_names_de[pid] = quest_loc.get(pid) or title_by_id.get(pid, "")
        if g:
            giver_names_en[g] = ctempl.get(g) or ""
            giver_names_de[g] = cloc.get(g) or ctempl.get(g) or ""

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
    _write(out_dir, "quest_detail.lua", "QRB_QuestDetail", quest_detail)
    _write(out_dir, "givers_enUS.lua", "QRB_GiverNames_enUS", giver_names_en)
    _write(out_dir, "givers_deDE.lua", "QRB_GiverNames_deDE", giver_names_de)
    return {"quests": len(quests_core), "items": len(items_core)}


def _write(out_dir, filename, global_name, mapping):
    text = luaemit.emit_file(global_name, mapping)
    with open(os.path.join(out_dir, filename), "w", encoding="utf-8") as handle:
        handle.write(text)


def main(argv=None):
    parser = argparse.ArgumentParser(description="Build QuestLoot Lua data")
    parser.add_argument("--src", required=True, help="Ordner mit classic-db .sql Dateien")
    parser.add_argument("--out", required=True, help="Ziel-data-Ordner des Addons")
    args = parser.parse_args(argv)
    stats = run(src_dir=args.src, out_dir=args.out)
    print("Erzeugt: %d Quests, %d Items" % (stats["quests"], stats["items"]))


if __name__ == "__main__":
    main()
