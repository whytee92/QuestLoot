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
