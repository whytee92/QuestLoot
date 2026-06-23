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
