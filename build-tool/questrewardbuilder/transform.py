"""Ableitungen, Filter und Record-Aufbau aus den geparsten SQL-Zeilen."""

ALLIANCE_MASK = 1 | 4 | 8 | 64       # Mensch, Zwerg, Nachtelf, Gnom = 77
HORDE_MASK = 2 | 16 | 32 | 128       # Ork, Untot, Tauren, Troll = 178


def derive_faction(required_races):
    if required_races is None or required_races <= 0:
        return "B"
    a = required_races & ALLIANCE_MASK
    h = required_races & HORDE_MASK
    if a and not h:
        return "A"
    if h and not a:
        return "H"
    return "B"


SLOT_MAP = {
    1: "head", 2: "neck", 3: "shoulder", 4: "shirt", 5: "chest",
    6: "waist", 7: "legs", 8: "feet", 9: "wrist", 10: "hands",
    11: "finger", 12: "trinket", 13: "weapon1h", 14: "offhand",
    15: "ranged", 16: "back", 17: "weapon2h", 19: "tabard",
    20: "chest", 21: "weapon1h", 22: "weapon1h", 23: "offhand",
    25: "thrown", 26: "ranged", 28: "relic",
}


def map_slot(inventory_type):
    return SLOT_MAP.get(inventory_type)


# Klassen-Bits (Classic): Krieger1 Pala2 Jäger4 Schurke8 Priester16
# Schamane64 Magier128 Hexer256 Druide1024
ALL_CLASSES_MASK = 1 | 2 | 4 | 8 | 16 | 64 | 128 | 256 | 1024  # = 1503

ITEM_CLASS_ARMOR = 4
ARMOR_SUBCLASS_MAP = {1: "cloth", 2: "leather", 3: "mail", 4: "plate", 6: "shield"}

ITEM_CLASS_WEAPON = 2
# Waffen-Subklasse → Waffentyp. 1H/2H werden zur selben Kategorie zusammengefasst
# (die Unterscheidung 1H/2H macht bereits der Slot-Filter weapon1h/weapon2h).
WEAPON_SUBCLASS_MAP = {
    0: "axe", 1: "axe", 4: "mace", 5: "mace", 7: "sword", 8: "sword",
    6: "polearm", 10: "staff", 13: "fist", 15: "dagger",
    2: "bow", 18: "crossbow", 3: "gun", 19: "wand", 16: "thrown",
}


def normalize_class_mask(allowable_class):
    if allowable_class is None or allowable_class <= 0:
        return ALL_CLASSES_MASK
    return allowable_class & ALL_CLASSES_MASK


def map_armor_type(item_class, subclass):
    if item_class != ITEM_CLASS_ARMOR:
        return None
    return ARMOR_SUBCLASS_MAP.get(subclass)


def map_weapon_type(item_class, subclass):
    if item_class != ITEM_CLASS_WEAPON:
        return None
    return WEAPON_SUBCLASS_MAP.get(subclass)


REWARD_FIELDS = ["RewItemId%d" % i for i in range(1, 5)] + \
                ["RewChoiceItemId%d" % i for i in range(1, 7)]


def reward_item_ids(quest_row):
    ids = []
    for field in REWARD_FIELDS:
        item_id = quest_row.get(field) or 0
        if item_id and item_id not in ids:
            ids.append(item_id)
    return ids


def display_level(quest_row):
    ql = quest_row.get("QuestLevel") or 0
    if ql > 0:
        return ql
    return quest_row.get("MinLevel") or 0


def build_quest_record(quest_row):
    items = reward_item_ids(quest_row)
    if not items:
        return None
    return {
        "questId": quest_row["entry"],
        "minLevel": quest_row.get("MinLevel") or 0,
        "questLevel": display_level(quest_row),
        "zoneId": quest_row.get("ZoneOrSort") or 0,
        "faction": derive_faction(quest_row.get("RequiredRaces")),
        "rewardItems": items,
    }


def build_item_record(item_row):
    return {
        "itemId": item_row["entry"],
        "quality": item_row.get("Quality") or 0,
        "itemLevel": item_row.get("ItemLevel") or 0,
        "reqLevel": item_row.get("RequiredLevel") or 0,
        "slot": map_slot(item_row.get("InventoryType") or 0),
        "classMask": normalize_class_mask(item_row.get("AllowableClass")),
        "armorType": map_armor_type(item_row.get("class") or 0,
                                    item_row.get("subclass") or 0),
        "weaponType": map_weapon_type(item_row.get("class") or 0,
                                      item_row.get("subclass") or 0),
    }


def load_zones(tsv_path):
    zones = {}
    with open(tsv_path, encoding="utf-8") as handle:
        for line in handle:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 3:
                continue
            zones[int(parts[0])] = {"enUS": parts[1], "deDE": parts[2]}
    return zones


# Generischer Fallback für nicht zugeordnete negative QuestSort-Kategorien.
_NEG_FALLBACK = {"deDE": "Sonstige", "enUS": "Other"}


def resolve_zone_name(zones, zone_id, locale):
    entry = zones.get(zone_id)
    if entry:
        return entry[locale]
    if zone_id < 0:
        return _NEG_FALLBACK.get(locale, _NEG_FALLBACK["enUS"])
    return "Zone %d" % zone_id


def load_worldmaparea(tsv_path):
    wma = {}
    with open(tsv_path, encoding="utf-8") as handle:
        for line in handle:
            line = line.rstrip("\n")
            if not line or line.startswith("#"):
                continue
            parts = line.split("\t")
            if len(parts) < 6:
                continue
            area = int(parts[0])
            wma[area] = {"map": int(parts[1]), "left": float(parts[2]),
                         "right": float(parts[3]), "top": float(parts[4]),
                         "bottom": float(parts[5])}
    return wma


# Welt- -> Zonenkoordinaten (0..100) nach WoW-Konvention (WorldMapArea):
# loc_left/right = Welt-Y-Grenzen, loc_top/bottom = Welt-X-Grenzen.
def world_to_zone(world_x, world_y, bounds):
    width = bounds["left"] - bounds["right"]
    height = bounds["top"] - bounds["bottom"]
    if width == 0 or height == 0:
        return None
    zx = (bounds["left"] - world_y) / width * 100.0
    zy = (bounds["top"] - world_x) / height * 100.0
    return zx, zy


def pick_spawn_coords(spawns, bounds):
    """Liefert (zx, zy) gerundet auf 1 Nachkommastelle fuer den ersten Spawn,
    der auf dem Kontinent der Zone liegt und dessen Zonenkoordinaten in [0,100]
    fallen. Sonst None."""
    for sp in spawns:
        if sp.get("map") != bounds["map"]:
            continue
        zc = world_to_zone(sp["x"], sp["y"], bounds)
        if zc is None:
            continue
        zx, zy = zc
        if 0.0 <= zx <= 100.0 and 0.0 <= zy <= 100.0:
            return (round(zx, 1), round(zy, 1))
    return None
