from questrewardbuilder import transform


def test_derive_faction():
    assert transform.derive_faction(0) == "B"
    assert transform.derive_faction(-1) == "B"
    assert transform.derive_faction(77) == "A"      # alle Allianz-Rassen
    assert transform.derive_faction(178) == "H"     # alle Horde-Rassen
    assert transform.derive_faction(1) == "A"       # nur Mensch
    assert transform.derive_faction(2) == "H"       # nur Ork
    assert transform.derive_faction(255) == "B"     # gemischt
