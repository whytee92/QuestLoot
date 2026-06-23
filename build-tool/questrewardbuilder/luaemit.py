"""Serialisiert Python-Werte zu deterministischem Lua-Quelltext."""


def lua_string(text):
    escaped = (
        text.replace("\\", "\\\\")
        .replace('"', '\\"')
        .replace("\n", "\\n")
        .replace("\r", "\\r")
    )
    return '"%s"' % escaped


def lua_value(value):
    if value is None:
        return "nil"
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, int):
        return str(value)
    if isinstance(value, float):
        return repr(value)
    if isinstance(value, str):
        return lua_string(value)
    if isinstance(value, (list, tuple)):
        return "{" + ",".join(lua_value(v) for v in value) + "}"
    raise TypeError("unsupported Lua value: %r" % (value,))


def emit_file(global_name, mapping):
    lines = ["%s = {" % global_name]
    for key in sorted(mapping):
        lines.append("[%d]=%s," % (key, lua_value(mapping[key])))
    lines.append("}")
    return "\n".join(lines) + "\n"
