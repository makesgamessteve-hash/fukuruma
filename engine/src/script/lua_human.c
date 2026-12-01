/* fk.human: the crews' human figure (see assets/human.h).
   fk.human.load(path) -> human (cached by path); human:targets(), human:parts() -> names; human:bones() ->
   {{name, parent}, ...} (parent 0: the root); human:shape(weights, height) -> shape, weights {target name = weight};
   shape:joints() -> {x, y, z, ...} per bone; shape:mesh(lod, parts) -> one fk.mesh of the parts, skinned on the bones;
   shape:portrait(parts, view) -> a string of size * size * 3 sRGB bytes, top row first.
   paint: {colors = {{r, g, b}, ...} (sRGB), blend = false, offset = 0}; parts: {{part, paint}, ...} (portraits at lod 1);
   view: {eye, target, fov, key, key_color, fill, fill_color, ambient, rim, background, size = 48, colors = 32,
   bones = {16 numbers per bone} (optional), extra = {positions, colors, indices, joints} (optional: hull parts on
   the bones, as fk.gfx.mesh takes them)}. */
#include <math.h>
#include <stdlib.h>
#include <string.h>

#include "assets/human.h"
#include "assets/vfs.h"
#include "gfx/frame.h"
#include "lauxlib.h"
#include "platform/platform.h"
#include "script/script.h"

typedef struct {
    fk_human h;
} lua_human;

typedef struct {
    float *pos;
} lua_shape;

static int l_load(lua_State *L) {
    const char *rel = luaL_checkstring(L, 1);
    lua_getfield(L, LUA_REGISTRYINDEX, "fk.humans");
    if (lua_getfield(L, -1, rel) != LUA_TNIL) return 1;
    lua_pop(L, 1);
    size_t size;
    void *file = fk_vfs_read(rel, &size);
    if (!file) return luaL_error(L, "human: cannot find %s", rel);
    lua_human *u = lua_newuserdatauv(L, sizeof *u, 0);
    char err[128];
    bool ok = fk_human_parse(&u->h, file, size, err, sizeof err);
    fk_platform_free(file);
    if (!ok) return luaL_error(L, "human: %s: %s", rel, err);
    luaL_setmetatable(L, "fk.human");
    lua_pushvalue(L, -1);
    lua_setfield(L, -3, rel);
    return 1;
}

static int l_human_gc(lua_State *L) {
    fk_human_free(&((lua_human *)luaL_checkudata(L, 1, "fk.human"))->h);
    return 0;
}

static fk_human *human_arg(lua_State *L, int arg) { return &((lua_human *)luaL_checkudata(L, arg, "fk.human"))->h; }

static int l_targets(lua_State *L) {
    fk_human *h = human_arg(L, 1);
    lua_createtable(L, h->target_count, 0);
    for (int t = 0; t < h->target_count; t++) {
        lua_pushstring(L, h->targets[t].name);
        lua_rawseti(L, -2, t + 1);
    }
    return 1;
}

static int l_parts(lua_State *L) {
    fk_human *h = human_arg(L, 1);
    lua_createtable(L, h->part_count, 0);
    for (int p = 0; p < h->part_count; p++) {
        lua_pushstring(L, h->parts[p].name);
        lua_rawseti(L, -2, p + 1);
    }
    return 1;
}

static int l_bones(lua_State *L) {
    fk_human *h = human_arg(L, 1);
    lua_createtable(L, h->bone_count, 0);
    for (int b = 0; b < h->bone_count; b++) {
        lua_createtable(L, 0, 2);
        lua_pushstring(L, h->bones[b].name);
        lua_setfield(L, -2, "name");
        lua_pushinteger(L, h->bones[b].parent + 1);
        lua_setfield(L, -2, "parent");
        lua_rawseti(L, -2, b + 1);
    }
    return 1;
}

static int l_shape(lua_State *L) {
    fk_human *h = human_arg(L, 1);
    luaL_checktype(L, 2, LUA_TTABLE);
    float height = (float)luaL_optnumber(L, 3, 0);
    luaL_argcheck(L, height >= 0 && height <= 3, 3, "the height must be from 0 to 3 metres");
    float *w = lua_newuserdatauv(L, (size_t)(h->target_count + 1) * sizeof *w, 0); /* scratch */
    memset(w, 0, (size_t)(h->target_count + 1) * sizeof *w);
    lua_pushnil(L);
    while (lua_next(L, 2)) {
        const char *name = lua_type(L, -2) == LUA_TSTRING ? lua_tostring(L, -2) : NULL;
        int t = name ? fk_human_find_target(h, name) : -1;
        if (t < 0) return luaL_error(L, "shape: no target '%s'", name ? name : "?");
        lua_Number x = luaL_checknumber(L, -1);
        if (!isfinite(x) || fabs(x) > 4) return luaL_error(L, "shape: the weight of '%s' must be from -4 to 4", name);
        w[t] += (float)x;
        lua_pop(L, 1);
    }
    lua_shape *s = lua_newuserdatauv(L, sizeof *s, 1);
    s->pos = malloc((size_t)h->vertex_count * 12);
    if (!s->pos) abort();
    luaL_setmetatable(L, "fk.human_shape");
    lua_pushvalue(L, 1);
    lua_setiuservalue(L, -2, 1); /* the shape keeps its human */
    fk_human_morph(h, w, height, s->pos);
    return 1;
}

static lua_shape *shape_arg(lua_State *L, int arg, fk_human **h) {
    lua_shape *s = luaL_checkudata(L, arg, "fk.human_shape");
    lua_getiuservalue(L, arg, 1);
    *h = &((lua_human *)lua_touserdata(L, -1))->h;
    lua_pop(L, 1);
    return s;
}

static int l_shape_gc(lua_State *L) {
    lua_shape *s = luaL_checkudata(L, 1, "fk.human_shape");
    free(s->pos);
    s->pos = NULL;
    return 0;
}

static int l_joints(lua_State *L) {
    fk_human *h;
    lua_shape *s = shape_arg(L, 1, &h);
    float heads[FK_HUMAN_BONES * 3];
    fk_human_joints(h, s->pos, heads);
    lua_createtable(L, h->bone_count * 3, 0);
    for (int i = 0; i < h->bone_count * 3; i++) {
        lua_pushnumber(L, heads[i]);
        lua_rawseti(L, -2, i + 1);
    }
    return 1;
}

static float number_field(lua_State *L, int t, const char *key, float def) {
    lua_getfield(L, t, key);
    float x = (float)luaL_optnumber(L, -1, def);
    lua_pop(L, 1);
    if (!isfinite(x)) luaL_error(L, "'%s' must be a finite number", key);
    return x;
}

static void vec3_field(lua_State *L, int t, const char *key, float *out, const float *def) {
    if (lua_getfield(L, t, key) == LUA_TNIL) {
        memcpy(out, def, 12);
    } else {
        luaL_checktype(L, -1, LUA_TTABLE);
        for (int k = 0; k < 3; k++) {
            lua_rawgeti(L, -1, k + 1);
            out[k] = (float)luaL_checknumber(L, -1);
            lua_pop(L, 1);
        }
    }
    lua_pop(L, 1);
}

static void paint_arg(lua_State *L, int t, fk_human_paint *p) {
    memset(p, 0, sizeof *p);
    luaL_checktype(L, t, LUA_TTABLE);
    if (lua_getfield(L, t, "colors") != LUA_TTABLE) luaL_error(L, "paint: 'colors' must be a list of {r, g, b}");
    int n = (int)luaL_len(L, -1);
    if (n < 1 || n > FK_HUMAN_COLORS) luaL_error(L, "paint: give 1 to %d colours", FK_HUMAN_COLORS);
    p->count = n;
    for (int i = 0; i < n; i++) {
        if (lua_rawgeti(L, -1, i + 1) != LUA_TTABLE) luaL_error(L, "paint: colour %d must be {r, g, b}", i + 1);
        for (int k = 0; k < 3; k++) {
            lua_rawgeti(L, -1, k + 1);
            p->colors[i][k] = (float)luaL_checknumber(L, -1);
            lua_pop(L, 1);
        }
        lua_pop(L, 1);
    }
    lua_pop(L, 1);
    lua_getfield(L, t, "blend");
    p->blend = lua_toboolean(L, -1);
    lua_pop(L, 1);
    p->offset = number_field(L, t, "offset", 0);
}

static const fk_human_lod *lod_arg(lua_State *L, fk_human *h, int part_arg, int lod) {
    const char *part = luaL_checkstring(L, part_arg);
    int p = fk_human_find_part(h, part);
    if (p < 0) luaL_error(L, "human: no part '%s'", part);
    if (lod < 1 || lod > h->parts[p].lod_count) luaL_error(L, "human: '%s' has levels of detail 1 to %d", part, h->parts[p].lod_count);
    return &h->parts[p].lods[lod - 1];
}

/* Builds the parts listed at arg ({{part, paint}, ...}) at a level of detail into one vertex and index buffer (scratch
   userdata pushed on the stack). */
static void build_parts(lua_State *L, fk_human *h, lua_shape *s, int arg, int lod, fk_vertex **v, uint32_t **idx, int *nv, int *ni) {
    luaL_checktype(L, arg, LUA_TTABLE);
    int n = (int)luaL_len(L, arg);
    if (n < 1 || n > 16) luaL_error(L, "human: give 1 to 16 parts");
    const fk_human_lod *lods[16];
    fk_human_paint paints[16];
    *nv = *ni = 0;
    for (int i = 0; i < n; i++) {
        if (lua_rawgeti(L, arg, i + 1) != LUA_TTABLE) luaL_error(L, "human: part %d must be {part, paint}", i + 1);
        lua_rawgeti(L, -1, 1);
        lods[i] = lod_arg(L, h, lua_gettop(L), lod);
        lua_rawgeti(L, -2, 2);
        paint_arg(L, lua_gettop(L), &paints[i]);
        lua_pop(L, 3);
        *nv += lods[i]->vertex_count;
        *ni += lods[i]->triangle_count * 3;
    }
    *v = lua_newuserdatauv(L, (size_t)*nv * sizeof **v, 0);
    *idx = lua_newuserdatauv(L, (size_t)*ni * sizeof **idx + 4, 0);
    int vo = 0, io = 0;
    for (int i = 0; i < n; i++) {
        fk_human_build(h, lods[i], s->pos, &paints[i], *v + vo, *idx + io);
        for (int k = 0; k < lods[i]->triangle_count * 3; k++) (*idx)[io + k] += (uint32_t)vo;
        vo += lods[i]->vertex_count;
        io += lods[i]->triangle_count * 3;
    }
}

static int l_mesh(lua_State *L) {
    fk_human *h;
    lua_shape *s = shape_arg(L, 1, &h);
    fk_vertex *v;
    uint32_t *idx;
    int nv, ni;
    build_parts(L, h, s, 3, (int)luaL_checkinteger(L, 2), &v, &idx, &nv, &ni);
    fk_lua_push_mesh(L, v, nv, idx, ni);
    return 1;
}

static int l_portrait(lua_State *L) {
    fk_human *h;
    lua_shape *s = shape_arg(L, 1, &h);
    luaL_checktype(L, 3, LUA_TTABLE);
    fk_vertex *v;
    uint32_t *idx;
    int nv, ni;
    build_parts(L, h, s, 2, 1, &v, &idx, &nv, &ni);
    fk_human_mesh meshes[2] = {{v, idx, ni}, {NULL, NULL, 0}};
    int mesh_count = 1;
    if (lua_getfield(L, 3, "extra") == LUA_TTABLE) { /* {positions, colors, indices, joints}: hull parts, flat */
        int e = lua_gettop(L);
        lua_getfield(L, e, "positions");
        lua_getfield(L, e, "colors");
        lua_getfield(L, e, "indices");
        lua_getfield(L, e, "joints");
        for (int k = 1; k <= 4; k++) luaL_checktype(L, e + k, LUA_TTABLE);
        int np = (int)luaL_len(L, e + 1), nx = (int)luaL_len(L, e + 3);
        if (np % 3 || np == 0 || luaL_len(L, e + 2) != np || luaL_len(L, e + 4) != np / 3 || nx % 3 || np / 3 > 65536 || nx > 3 * 65536)
            return luaL_error(L, "portrait: 'extra' must hold positions, colors, joints for every vertex and whole triangles");
        fk_vertex *xv = lua_newuserdatauv(L, (size_t)np / 3 * sizeof *xv, 0);
        uint32_t *xi = lua_newuserdatauv(L, (size_t)nx * sizeof *xi + 4, 0);
        memset(xv, 0, (size_t)np / 3 * sizeof *xv);
        for (int i = 0; i < np / 3; i++) {
            for (int k = 0; k < 3; k++) {
                lua_rawgeti(L, e + 1, i * 3 + k + 1);
                xv[i].position[k] = (float)luaL_checknumber(L, -1);
                lua_rawgeti(L, e + 2, i * 3 + k + 1);
                xv[i].color[k] = (float)luaL_checknumber(L, -1);
                lua_pop(L, 2);
            }
            lua_rawgeti(L, e + 4, i + 1);
            lua_Integer j = luaL_checkinteger(L, -1);
            lua_pop(L, 1);
            if (j < 1 || j > h->bone_count) return luaL_error(L, "portrait: 'extra' joints must be bones from 1 to %d", h->bone_count);
            xv[i].joints[0] = (float)(j - 1), xv[i].weights[0] = 1;
        }
        for (int i = 0; i < nx; i++) {
            lua_rawgeti(L, e + 3, i + 1);
            lua_Integer x = luaL_checkinteger(L, -1);
            lua_pop(L, 1);
            if (x < 1 || x > np / 3) return luaL_error(L, "portrait: 'extra' indices must be vertices from 1 to %d", np / 3);
            xi[i] = (uint32_t)(x - 1);
        }
        fk_mesh_normals(xv, np / 3, xi, nx);
        meshes[1] = (fk_human_mesh){xv, xi, nx};
        mesh_count = 2;
    }
    int view = 3;
    static const float zero[3] = {0, 0, 0}, white[3] = {1, 1, 1}, ahead[3] = {0, 0, 1};
    fk_human_view vw;
    memset(&vw, 0, sizeof vw);
    vec3_field(L, view, "eye", vw.eye, (const float[3]){0, 1.6f, 1});
    vec3_field(L, view, "target", vw.target, (const float[3]){0, 1.6f, 0});
    vw.fov = number_field(L, view, "fov", 0.35f);
    vec3_field(L, view, "key", vw.key, ahead);
    vec3_field(L, view, "key_color", vw.key_color, white);
    vec3_field(L, view, "fill", vw.fill, ahead);
    vec3_field(L, view, "fill_color", vw.fill_color, zero);
    vec3_field(L, view, "ambient", vw.ambient, zero);
    vec3_field(L, view, "rim", vw.rim_color, zero);
    vec3_field(L, view, "background", vw.background, zero);
    vw.size = (int)number_field(L, view, "size", 48);
    vw.colors = (int)number_field(L, view, "colors", 32);
    if (vw.size < 4 || vw.size > 128) return luaL_error(L, "portrait: 'size' must be from 4 to 128");
    if (vw.colors < 0 || vw.colors > 256) return luaL_error(L, "portrait: 'colors' must be from 0 to 256");
    if (vw.fov <= 0.01f || vw.fov >= 3) return luaL_error(L, "portrait: 'fov' must be from 0.01 to 3 radians");
    float key_len = sqrtf(vw.key[0] * vw.key[0] + vw.key[1] * vw.key[1] + vw.key[2] * vw.key[2]);
    float fill_len = sqrtf(vw.fill[0] * vw.fill[0] + vw.fill[1] * vw.fill[1] + vw.fill[2] * vw.fill[2]);
    if (key_len < 1e-6f || fill_len < 1e-6f) return luaL_error(L, "portrait: 'key' and 'fill' must not be zero");
    for (int k = 0; k < 3; k++) vw.key[k] /= key_len, vw.fill[k] /= fill_len;
    float *bones = NULL;
    int bone_count = 0;
    if (lua_getfield(L, view, "bones") == LUA_TTABLE) {
        int nb = (int)luaL_len(L, -1);
        if (nb % 16 || nb / 16 > FK_HUMAN_BONES || nb == 0) return luaL_error(L, "portrait: 'bones' must hold 16 numbers per bone");
        bone_count = nb / 16;
        bones = lua_newuserdatauv(L, (size_t)nb * sizeof *bones, 0);
        for (int i = 0; i < nb; i++) {
            lua_rawgeti(L, -2, i + 1);
            bones[i] = (float)luaL_checknumber(L, -1);
            lua_pop(L, 1);
        }
    }
    uint8_t *rgb = lua_newuserdatauv(L, (size_t)vw.size * vw.size * 3, 0);
    fk_human_portrait(meshes, mesh_count, bones, bone_count, &vw, rgb);
    lua_pushlstring(L, (const char *)rgb, (size_t)vw.size * vw.size * 3);
    return 1;
}

void fk_lua_human_open(lua_State *L) {
    lua_newtable(L);
    lua_setfield(L, LUA_REGISTRYINDEX, "fk.humans");
    static const luaL_Reg human[] = {{"targets", l_targets}, {"parts", l_parts}, {"bones", l_bones}, {"shape", l_shape}, {NULL, NULL}};
    luaL_newmetatable(L, "fk.human");
    luaL_newlib(L, human);
    lua_setfield(L, -2, "__index");
    lua_pushcfunction(L, l_human_gc);
    lua_setfield(L, -2, "__gc");
    lua_pop(L, 1);
    static const luaL_Reg shape[] = {{"joints", l_joints}, {"mesh", l_mesh}, {"portrait", l_portrait}, {NULL, NULL}};
    luaL_newmetatable(L, "fk.human_shape");
    luaL_newlib(L, shape);
    lua_setfield(L, -2, "__index");
    lua_pushcfunction(L, l_shape_gc);
    lua_setfield(L, -2, "__gc");
    lua_pop(L, 1);
    lua_createtable(L, 0, 1);
    lua_pushcfunction(L, l_load);
    lua_setfield(L, -2, "load");
}
