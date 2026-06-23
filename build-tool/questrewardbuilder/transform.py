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
