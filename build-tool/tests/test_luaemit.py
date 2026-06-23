from questrewardbuilder import luaemit


def test_lua_value_scalars():
    assert luaemit.lua_value(5) == "5"
    assert luaemit.lua_value(None) == "nil"
    assert luaemit.lua_value("a\"b") == '"a\\"b"'
    assert luaemit.lua_value([1, 2, 3]) == "{1,2,3}"
    assert luaemit.lua_value([1, None, "x"]) == '{1,nil,"x"}'


def test_emit_file_sorts_integer_keys():
    mapping = {10: [1, 2], 2: [3]}
    out = luaemit.emit_file("QRB_Test", mapping)
    assert out == (
        "QRB_Test = {\n"
        "[2]={3},\n"
        "[10]={1,2},\n"
        "}\n"
    )
