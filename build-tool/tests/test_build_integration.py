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


_DANGLING_ITEM_SQL = """\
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
(4977,4,3,'Worn Mail Boots',2,8,-1,22,17);
"""

_DANGLING_QUEST_SQL = """\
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
(13,'Mixed Reward Quest',22,23,44,77,4977,88888,0,0,0,0,0,0,0,0),
(14,'Dangling Only Quest',20,21,10,178,99999,0,0,0,0,0,0,0,0,0);
"""

_DANGLING_LOCALES_ITEM_SQL = """\
CREATE TABLE `locales_item` (
  `entry` int(11) NOT NULL DEFAULT '0',
  `name_loc3` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
INSERT INTO `locales_item` VALUES
(4977,'Abgenutzte Kettenstiefel');
"""

_DANGLING_LOCALES_QUEST_SQL = """\
CREATE TABLE `locales_quest` (
  `entry` int(11) NOT NULL DEFAULT '0',
  `Title_loc3` varchar(255) DEFAULT NULL,
  PRIMARY KEY (`entry`)
) ENGINE=InnoDB DEFAULT CHARSET=utf8;
INSERT INTO `locales_quest` VALUES
(13,'Gemischte Quest');
"""


def test_build_drops_dangling_reward_item_references(tmp_path):
    # Self-contained SQL: item 4977 exists; 88888 and 99999 have no
    # item_template row. Quest 13 rewards one valid + one dangling id;
    # quest 14 rewards ONLY a dangling id.
    src = tmp_path / "src"
    src.mkdir()
    (src / "item_template.sql").write_text(_DANGLING_ITEM_SQL, encoding="utf-8")
    (src / "quest_template.sql").write_text(_DANGLING_QUEST_SQL, encoding="utf-8")
    (src / "locales_item.sql").write_text(
        _DANGLING_LOCALES_ITEM_SQL, encoding="utf-8")
    (src / "locales_quest.sql").write_text(
        _DANGLING_LOCALES_QUEST_SQL, encoding="utf-8")

    out = tmp_path / "data"
    build.run(src_dir=str(src), out_dir=str(out))

    quests = (out / "quests_core.lua").read_text(encoding="utf-8")
    # (a) The valid quest keeps its valid reward but drops the dangling id.
    assert "[13]=" in quests
    assert "4977" in quests
    assert "88888" not in quests
    # (b) The quest with only a dangling reward is omitted entirely.
    assert "[14]=" not in quests
    assert "99999" not in quests

    items = (out / "items_core.lua").read_text(encoding="utf-8")
    assert "[4977]=" in items
    assert "88888" not in items
    assert "99999" not in items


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


def test_build_writes_quest_detail_and_givers(tmp_path):
    out = tmp_path / "data"
    build.run(src_dir=FIX, out_dir=str(out),
              worldmaparea_path=os.path.join(FIX, "mini_worldmaparea.tsv"))
    for name in ("quest_detail.lua", "givers_enUS.lua", "givers_deDE.lua"):
        assert (out / name).exists(), name
    detail = (out / "quest_detail.lua").read_text(encoding="utf-8")
    # Quest 13: giver 777, prev 15, coords (75.0,75.0) -> ×10 = 750
    assert "[13]=" in detail
    assert "777" in detail and "750" in detail
    givers_de = (out / "givers_deDE.lua").read_text(encoding="utf-8")
    assert "Questgeber Bob" in givers_de
    givers_en = (out / "givers_enUS.lua").read_text(encoding="utf-8")
    assert "Trainer Sue" in givers_en
