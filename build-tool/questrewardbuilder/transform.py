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
