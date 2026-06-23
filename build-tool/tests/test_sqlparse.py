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


# A sibling table whose name has the target as a prefix, defined FIRST so a
# non-anchored regex would match it instead of the real `item_template`.
PREFIX_COLLISION_SQL = (
    "CREATE TABLE `item_template_locale` (\n"
    "  `id` int(11) NOT NULL DEFAULT '0',\n"
    "  `locale` varchar(4) NOT NULL DEFAULT '',\n"
    "  PRIMARY KEY (`id`)\n"
    ") ENGINE=InnoDB DEFAULT CHARSET=utf8;\n"
    "INSERT INTO `item_template_locale` VALUES (99,'deDE');\n"
) + CREATE_SQL + (
    "INSERT INTO `item_template` VALUES (4977,4,'Worn Mail Boots',2);\n"
)


def test_parse_columns_does_not_match_prefix_table():
    cols = sqlparse.parse_columns(PREFIX_COLLISION_SQL, "item_template")
    assert cols == ["entry", "class", "name", "Quality"]


def test_parse_rows_does_not_match_prefix_table():
    rows = sqlparse.parse_rows(PREFIX_COLLISION_SQL, "item_template")
    assert rows == [
        {"entry": 4977, "class": 4, "name": "Worn Mail Boots", "Quality": 2},
    ]
