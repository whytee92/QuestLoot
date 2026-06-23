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


def test_build_item_record_shape():
    item_row = {"entry": 4977, "class": 4, "subclass": 3, "name": "Worn Mail Boots",
                "Quality": 2, "ItemLevel": 22, "RequiredLevel": 17,
                "InventoryType": 8, "AllowableClass": 0}
    rec = transform.build_item_record(item_row)
    assert rec == {
        "itemId": 4977, "quality": 2, "itemLevel": 22, "reqLevel": 17,
        "slot": "feet", "classMask": transform.ALL_CLASSES_MASK, "armorType": "mail",
    }
