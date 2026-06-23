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
