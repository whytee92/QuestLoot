"""Parst MySQL-Dump-Fragmente (CREATE TABLE + INSERT) ohne DB-Server."""


def parse_scalar(token):
    token = token.strip()
    if token.upper() == "NULL":
        return None
    if len(token) >= 2 and token[0] == "'" and token[-1] == "'":
        body = token[1:-1]
        out = []
        i = 0
        while i < len(body):
            ch = body[i]
            if ch == "\\" and i + 1 < len(body):
                nxt = body[i + 1]
                out.append({"n": "\n", "r": "\r", "t": "\t"}.get(nxt, nxt))
                i += 2
                continue
            if ch == "'" and i + 1 < len(body) and body[i + 1] == "'":
                out.append("'")
                i += 2
                continue
            out.append(ch)
            i += 1
        return "".join(out)
    try:
        return int(token)
    except ValueError:
        try:
            return float(token)
        except ValueError:
            return token


def split_fields(tuple_body):
    fields = []
    cur = []
    in_str = False
    esc = False
    for ch in tuple_body:
        if in_str:
            cur.append(ch)
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == "'":
                in_str = False
            continue
        if ch == "'":
            in_str = True
            cur.append(ch)
        elif ch == ",":
            fields.append("".join(cur))
            cur = []
        else:
            cur.append(ch)
    fields.append("".join(cur))
    return [f.strip() for f in fields]


import re

_NON_COLUMN = {
    "PRIMARY", "KEY", "UNIQUE", "CONSTRAINT", "INDEX", "FULLTEXT", "SPATIAL",
}


def _find_paren_block(text, start):
    """text[start] muss '(' sein. Liefert (inhalt, index_nach_schliessender_klammer)."""
    assert text[start] == "("
    depth = 0
    in_str = False
    esc = False
    i = start
    while i < len(text):
        ch = text[i]
        if in_str:
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == "'":
                in_str = False
        elif ch == "'":
            in_str = True
        elif ch == "(":
            depth += 1
        elif ch == ")":
            depth -= 1
            if depth == 0:
                return text[start + 1:i], i + 1
        i += 1
    raise ValueError("unbalanced parentheses")


def parse_columns(sql, table):
    m = re.search(
        r"CREATE TABLE\s+[`\"]?" + re.escape(table) + r"[`\"]?(?![A-Za-z0-9_])\s*",
        sql, re.IGNORECASE,
    )
    if not m:
        raise ValueError("CREATE TABLE for %r not found" % table)
    open_idx = sql.index("(", m.end())
    body, _ = _find_paren_block(sql, open_idx)
    cols = []
    depth = 0
    for raw in body.split("\n"):
        line = raw.strip()
        # Klammertiefe grob mitführen, damit enum(...)-Inhalte ignoriert werden
        cm = re.match(r"[`\"]([A-Za-z0-9_]+)[`\"]", line)
        if cm and cm.group(1).upper() not in _NON_COLUMN and depth == 0:
            cols.append(cm.group(1))
        depth += line.count("(") - line.count(")")
    return cols


def _split_tuples(values_blob):
    tuples = []
    cur = []
    depth = 0
    in_str = False
    esc = False
    for ch in values_blob:
        if in_str:
            cur.append(ch)
            if esc:
                esc = False
            elif ch == "\\":
                esc = True
            elif ch == "'":
                in_str = False
            continue
        if ch == "'":
            in_str = True
            cur.append(ch)
        elif ch == "(":
            depth += 1
            if depth > 1:
                cur.append(ch)
        elif ch == ")":
            depth -= 1
            if depth == 0:
                tuples.append("".join(cur))
                cur = []
            else:
                cur.append(ch)
        elif ch == ";" and depth == 0:
            break
        elif depth >= 1:
            cur.append(ch)
    return tuples


def parse_rows(sql, table):
    default_cols = parse_columns(sql, table)
    rows = []
    pattern = re.compile(
        r"INSERT INTO\s+[`\"]?" + re.escape(table) + r"[`\"]?(?![A-Za-z0-9_])\s*(\([^)]*\))?\s*VALUES",
        re.IGNORECASE,
    )
    for m in pattern.finditer(sql):
        if m.group(1):
            cols = [c.strip(" `\"") for c in m.group(1)[1:-1].split(",")]
        else:
            cols = default_cols
        blob = sql[m.end():]
        for tup in _split_tuples(blob):
            values = [parse_scalar(f) for f in split_fields(tup)]
            if len(values) == len(cols):
                rows.append(dict(zip(cols, values)))
    return rows
