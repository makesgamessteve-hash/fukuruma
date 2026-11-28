/* fk.net (co-op spec): the link to the co-op relay. fk.net.connect(address) -> a link or nil; link:status() ->
   "connecting", "open" or "closed"; link:send(line) -> whether it went; link:poll() -> the lines received since;
   link:close(). Presentation and the lockstep (net.lua) use it; the simulation never does. */
#include <stdlib.h>
#include <string.h>

#include "lauxlib.h"
#include "platform/net.h"
#include "script/script.h"

typedef struct {
    fk_net *net;
} link;

static link *check(lua_State *L) { return luaL_checkudata(L, 1, "fk.net"); }

static int l_connect(lua_State *L) {
    fk_net *n = fk_net_connect(luaL_checkstring(L, 1));
    if (!n) return 0;
    link *k = lua_newuserdatauv(L, sizeof *k, 0);
    k->net = n;
    luaL_setmetatable(L, "fk.net");
    return 1;
}

static int l_status(lua_State *L) {
    link *k = check(L);
    int s = k->net ? fk_net_status(k->net) : FK_NET_CLOSED;
    lua_pushstring(L, s == FK_NET_OPEN ? "open" : s == FK_NET_CONNECTING ? "connecting" : "closed");
    return 1;
}

static int l_send(lua_State *L) {
    link *k = check(L);
    const char *line = luaL_checkstring(L, 2);
    luaL_argcheck(L, !strchr(line, '\n'), 2, "a line has no newline in it");
    lua_pushboolean(L, k->net && fk_net_send(k->net, line));
    return 1;
}

static int l_poll(lua_State *L) {
    link *k = check(L);
    lua_newtable(L);
    char *lines[64];
    int n = k->net ? fk_net_poll(k->net, lines, 64) : 0;
    for (int i = 0; i < n; i++) {
        lua_pushstring(L, lines[i]);
        lua_rawseti(L, -2, i + 1);
        free(lines[i]);
    }
    return 1;
}

static int l_close(lua_State *L) {
    link *k = check(L);
    fk_net_close(k->net);
    k->net = NULL;
    return 0;
}

void fk_lua_net_open(lua_State *L) {
    if (luaL_newmetatable(L, "fk.net")) {
        static const luaL_Reg methods[] = {{"status", l_status}, {"send", l_send}, {"poll", l_poll}, {"close", l_close}, {NULL, NULL}};
        luaL_newlib(L, methods);
        lua_setfield(L, -2, "__index");
        lua_pushcfunction(L, l_close);
        lua_setfield(L, -2, "__gc");
    }
    lua_pop(L, 1);
    lua_newtable(L);
    lua_pushcfunction(L, l_connect);
    lua_setfield(L, -2, "connect");
}
