from questrewardbuilder import transform


def test_derive_faction():
    assert transform.derive_faction(0) == "B"
    assert transform.derive_faction(-1) == "B"
    assert transform.derive_faction(77) == "A"      # alle Allianz-Rassen
    assert transform.derive_faction(178) == "H"     # alle Horde-Rassen
    assert transform.derive_faction(1) == "A"       # nur Mensch
    assert transform.derive_faction(2) == "H"       # nur Ork
    assert transform.derive_faction(255) == "B"     # gemischt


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


def test_map_weapon_type():
    # item class 2 = Waffe; 1H/2H -> selbe Kategorie
    assert transform.map_weapon_type(2, 7) == "sword"   # 1H-Schwert
    assert transform.map_weapon_type(2, 8) == "sword"   # 2H-Schwert
    assert transform.map_weapon_type(2, 0) == "axe"
    assert transform.map_weapon_type(2, 15) == "dagger"
    assert transform.map_weapon_type(2, 10) == "staff"
    assert transform.map_weapon_type(2, 19) == "wand"
    assert transform.map_weapon_type(4, 7) is None      # Rüstung -> kein Waffentyp
    assert transform.map_weapon_type(2, 20) is None     # Angel -> nicht gemappt


def test_build_item_record_shape():
    # Rüstung (class 4): armorType gesetzt, weaponType None
    item_row = {"entry": 4977, "class": 4, "subclass": 3, "name": "Worn Mail Boots",
                "Quality": 2, "ItemLevel": 22, "RequiredLevel": 17,
                "InventoryType": 8, "AllowableClass": 0}
    rec = transform.build_item_record(item_row)
    assert rec == {
        "itemId": 4977, "quality": 2, "itemLevel": 22, "reqLevel": 17,
        "slot": "feet", "classMask": transform.ALL_CLASSES_MASK,
        "armorType": "mail", "weaponType": None,
    }


def test_build_item_record_weapon():
    # Waffe (class 2, subclass 7 = 1H-Schwert): weaponType gesetzt, armorType None
    item_row = {"entry": 1234, "class": 2, "subclass": 7, "name": "Short Sword",
                "Quality": 1, "ItemLevel": 18, "RequiredLevel": 15,
                "InventoryType": 13, "AllowableClass": -1}
    rec = transform.build_item_record(item_row)
    assert rec["weaponType"] == "sword"
    assert rec["armorType"] is None
    assert rec["slot"] == "weapon1h"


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
    # nicht zugeordnete Negative -> generischer Fallback
    assert transform.resolve_zone_name(zones, -50, "deDE") == "Sonstige"
    assert transform.resolve_zone_name(zones, -50, "enUS") == "Other"


def test_resolve_zone_name_maps_questsort_categories():
    zones = transform.load_zones(RES)
    assert transform.resolve_zone_name(zones, -1, "deDE") == "Episch"
    assert transform.resolve_zone_name(zones, -101, "deDE") == "Angeln"
    assert transform.resolve_zone_name(zones, -365, "enUS") == "Ahn'Qiraj War"
    assert transform.resolve_zone_name(zones, -264, "deDE") == "Schneiderei"


def test_world_to_zone_basic():
    b = {"left": 100.0, "right": 0.0, "top": 200.0, "bottom": 0.0, "map": 0}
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


def test_pick_spawn_coords_chooses_in_bounds():
    bounds = {"left": 100.0, "right": 0.0, "top": 200.0, "bottom": 0.0, "map": 0}
    spawns = [
        {"map": 1, "x": 50.0, "y": 25.0},
        {"map": 0, "x": 9999.0, "y": 9999.0},
        {"map": 0, "x": 50.0, "y": 25.0},
    ]
    assert transform.pick_spawn_coords(spawns, bounds) == (75.0, 75.0)


def test_pick_spawn_coords_none_when_no_match():
    bounds = {"left": 100.0, "right": 0.0, "top": 200.0, "bottom": 0.0, "map": 0}
    assert transform.pick_spawn_coords([{"map": 0, "x": 9999.0, "y": 9999.0}], bounds) is None
    assert transform.pick_spawn_coords([], bounds) is None
