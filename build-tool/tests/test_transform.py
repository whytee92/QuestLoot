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
