# QuestRewardBuilder

Erzeugt die Lua-Datendateien für das WoW-Addon QuestLoot aus cmangos `classic-db` SQL-Dumps.

## Nutzung
1. cmangos `classic-db` SQL-Dateien in einen Ordner legen (z. B. `./classic-db/`).
2. `python -m questrewardbuilder.build --src ./classic-db --out ../QuestLoot/data`

Nur Python-Standardbibliothek nötig. Tests: `pip install -r requirements-dev.txt && pytest`.

Datenquelle: cmangos/classic-db (Community-Content-DB, WoW 1.12 ≈ Classic Era).
