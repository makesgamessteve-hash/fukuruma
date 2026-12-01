#include <math.h>
#include <stdlib.h>
#include <string.h>

#include "assets/human.h"
#include "utest.h"

/* A tiny figure written as tools/people/build_human.py writes one: a square of four vertices facing +Z, two bones,
   one target that lifts a corner, and a part with two levels of detail: two triangles, and a fan of four round a
   fifth vertex in the middle. */
typedef struct {
    uint8_t b[1024];
    size_t n;
} buf;
static void put(buf *w, const void *p, size_t n) { memcpy(w->b + w->n, p, n), w->n += n; }
static void put32(buf *w, uint32_t x) { put(w, &x, 4); }
static void put16(buf *w, uint16_t x) { put(w, &x, 2); }
static void put8(buf *w, uint8_t x) { put(w, &x, 1); }
static void putf(buf *w, float x) { put(w, &x, 4); }
static void putname(buf *w, const char *s) { put8(w, (uint8_t)strlen(s)), put(w, s, strlen(s)); }

static size_t figure(buf *w) {
    w->n = 0;
    put(w, "FKH1", 4);
    put32(w, 5);
    const float pos[15] = {-0.5f, 0, 0, 0.5f, 0, 0, 0.5f, 1, 0, -0.5f, 1, 0, 0, 0.5f, 0};
    for (int i = 0; i < 15; i++) putf(w, pos[i]);
    for (int i = 0; i < 5; i++) put8(w, (uint8_t)(i < 2 ? 0 : 1)), put8(w, 0), put8(w, 0), put8(w, 0);           /* joints */
    for (int i = 0; i < 5; i++) put8(w, 255), put8(w, 0), put8(w, 0), put8(w, 0);                      /* weights */
    put32(w, 2);
    putname(w, "pelvis"), put8(w, 255), put16(w, 2), put16(w, 0), put16(w, 1);
    putname(w, "head"), put8(w, 0), put16(w, 2), put16(w, 2), put16(w, 3);
    put32(w, 1);
    putname(w, "lift"), putf(w, 0.01f), put32(w, 1), put16(w, 2), put8(w, 0), put8(w, 50), put8(w, 0);
    put32(w, 1);
    putname(w, "skin"), put8(w, 2);
    put32(w, 4);
    for (int i = 0; i < 4; i++) put16(w, (uint16_t)i);
    put8(w, 0), put8(w, 255), put8(w, 1), put8(w, 7);
    put32(w, 2);
    const uint16_t tris[6] = {0, 1, 2, 0, 2, 3};
    for (int i = 0; i < 6; i++) put16(w, tris[i]);
    put32(w, 5);
    for (int i = 0; i < 5; i++) put16(w, (uint16_t)i);
    for (int i = 0; i < 5; i++) put8(w, 0);
    put32(w, 4);
    const uint16_t fan[12] = {0, 1, 4, 1, 2, 4, 2, 3, 4, 3, 0, 4};
    for (int i = 0; i < 12; i++) put16(w, fan[i]);
    return w->n;
}

UTEST(human, parses_morphs_and_finds_joints) {
    buf w;
    fk_human h;
    char err[64];
    ASSERT_TRUE(fk_human_parse(&h, w.b, figure(&w), err, sizeof err));
    EXPECT_EQ(h.vertex_count, 5);
    EXPECT_EQ(h.bone_count, 2);
    EXPECT_EQ(h.bones[1].parent, 0);
    EXPECT_EQ(fk_human_find_target(&h, "lift"), 0);
    EXPECT_EQ(fk_human_find_target(&h, "nose"), -1);
    EXPECT_EQ(fk_human_find_part(&h, "skin"), 0);
    EXPECT_EQ(fk_human_find_part(&h, "hair"), -1);
    EXPECT_EQ(h.parts[0].lod_count, 2);
    float wt = 2, pos[15], heads[6];
    fk_human_morph(&h, &wt, 0, pos);
    EXPECT_NEAR(pos[7], 2.0f, 1e-6f); /* the corner lifted by 50 steps of 0.01 m, twice */
    fk_human_morph(&h, &wt, 1, pos);   /* now 2 m tall: scaled to 1 m */
    EXPECT_NEAR(pos[7], 1.0f, 1e-6f);
    EXPECT_NEAR(pos[10], 0.5f, 1e-6f);
    EXPECT_NEAR(pos[3], 0.25f, 1e-6f);
    fk_human_joints(&h, pos, heads);
    EXPECT_NEAR(heads[0], 0.0f, 1e-6f);
    EXPECT_NEAR(heads[4], 0.75f, 1e-6f);
    fk_human_free(&h);
    EXPECT_EQ(h.vertex_count, 0);
}

UTEST(human, rejects_damaged_files) {
    buf w;
    fk_human h;
    char err[64];
    size_t n = figure(&w);
    EXPECT_FALSE(fk_human_parse(&h, w.b, 3, err, sizeof err));
    EXPECT_STREQ(err, "not a human figure (FKH1)");
    for (size_t cut = 4; cut < n; cut += 3) EXPECT_FALSE(fk_human_parse(&h, w.b, cut, err, sizeof err));
    uint8_t more[1100];
    memcpy(more, w.b, n), more[n] = 0;
    EXPECT_FALSE(fk_human_parse(&h, more, n + 1, err, sizeof err)); /* trailing bytes */
    EXPECT_STREQ(err, "a damaged human figure");
    memcpy(more, w.b, n);
    more[8 + 60] = 9; /* a vertex's bone beyond the skeleton */
    EXPECT_FALSE(fk_human_parse(&h, more, n, err, sizeof err));
    memcpy(more, w.b, n);
    more[8 + 60 + 40 + 4 + 1 + 6] = 3; /* the first bone's parent after it */
    EXPECT_FALSE(fk_human_parse(&h, more, n, err, sizeof err));
    memcpy(more, w.b, n);
    more[8 + 60 + 40 + 4] = 70; /* a name too long for the file */
    EXPECT_FALSE(fk_human_parse(&h, more, n, err, sizeof err));
}

UTEST(human, builds_painted_parts) {
    buf w;
    fk_human h;
    char err[64];
    ASSERT_TRUE(fk_human_parse(&h, w.b, figure(&w), err, sizeof err));
    float wt = 0, pos[15];
    fk_human_morph(&h, &wt, 0, pos);
    fk_vertex v[5];
    uint32_t idx[12];
    fk_human_paint blend = {{{0, 0, 0}, {1, 0.5f, 0}}, 2, true, 0};
    fk_human_build(&h, &h.parts[0].lods[0], pos, &blend, v, idx);
    EXPECT_NEAR(v[0].color[0], 0.0f, 1e-6f);
    EXPECT_NEAR(v[1].color[1], 0.5f, 1e-6f);
    EXPECT_NEAR(v[3].color[0], 7 / 255.0f, 1e-6f);
    EXPECT_NEAR(v[0].normal[2], 1.0f, 1e-6f); /* the square faces +Z */
    EXPECT_EQ(idx[5], 3u);
    EXPECT_EQ(v[2].joints[0], 1.0f);
    EXPECT_NEAR(v[2].weights[0], 1.0f, 1e-6f);
    fk_human_paint pick = {{{1, 0, 0}, {0, 1, 0}}, 2, false, 0.1f}; /* tags past the last colour take the last */
    fk_human_build(&h, &h.parts[0].lods[0], pos, &pick, v, idx);
    EXPECT_EQ(v[0].color[0], 1.0f);
    EXPECT_EQ(v[2].color[1], 1.0f);
    EXPECT_EQ(v[3].color[1], 1.0f);
    EXPECT_NEAR(v[0].position[2], 0.0f, 1e-6f); /* a shell's open edge stays on the surface */
    fk_human_build(&h, &h.parts[0].lods[1], pos, &pick, v, idx);
    EXPECT_NEAR(v[0].position[2], 0.0f, 1e-6f);
    EXPECT_NEAR(v[4].position[2], 0.05f, 1e-6f); /* the next ring in stands off half way */
    fk_human_free(&h);
}

static uint64_t fnv(const uint8_t *p, size_t n) {
    uint64_t h = 1469598103934665603ull;
    for (size_t i = 0; i < n; i++) h = (h ^ p[i]) * 1099511628211ull;
    return h;
}

UTEST(human, renders_portraits) {
    buf w;
    fk_human h;
    char err[64];
    ASSERT_TRUE(fk_human_parse(&h, w.b, figure(&w), err, sizeof err));
    float wt = 0, pos[15];
    fk_human_morph(&h, &wt, 0, pos);
    fk_vertex v[4];
    uint32_t idx[6];
    fk_human_paint paint = {{{0.8f, 0.6f, 0.5f}, {0.2f, 0.1f, 0.1f}}, 2, true, 0};
    fk_human_build(&h, &h.parts[0].lods[0], pos, &paint, v, idx);
    fk_human_mesh mesh = {v, idx, 6};
    fk_human_view view = {{0, 0.5f, 2}, {0, 0.5f, 0}, 1.2f, {0, 0, 1}, {1, 1, 1}, {0, 0, 1}, {0.2f, 0.2f, 0.2f},
                          {0.1f, 0.1f, 0.1f}, {0.1f, 0.1f, 0.1f}, {0, 0, 1}, 8, 0};
    uint8_t a[8 * 8 * 3], b[8 * 8 * 3];
    fk_human_portrait(&mesh, 1, NULL, 0, &view, a);
    EXPECT_EQ(a[0], 0); /* the corner: blue background */
    EXPECT_GT(a[2], 240); /* the soft shoulder keeps full blue just under 255 */
    EXPECT_GT(a[(4 * 8 + 4) * 3], 100); /* the middle: the lit square */
    fk_human_portrait(&mesh, 1, NULL, 0, &view, b);
    EXPECT_EQ(fnv(a, sizeof a), fnv(b, sizeof b)); /* the same every time */
    /* posed: the head bone lifts its corners out of the frame, the rest stays */
    float bones[32] = {1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 5, 0, 1};
    fk_human_portrait(&mesh, 1, bones, 2, &view, b);
    EXPECT_NE(fnv(a, sizeof a), fnv(b, sizeof b));
    view.colors = 2; /* two colours at most */
    fk_human_portrait(&mesh, 1, NULL, 0, &view, b);
    int distinct = 0;
    for (int i = 0; i < 64; i++) {
        bool seen = false;
        for (int j = 0; j < i; j++) seen = seen || !memcmp(b + i * 3, b + j * 3, 3);
        distinct += !seen;
    }
    EXPECT_LE(distinct, 2);
    view.colors = 200; /* more colours than the portrait has: each box ends as one colour */
    fk_human_portrait(&mesh, 1, NULL, 0, &view, b);
    view.eye[2] = -0.5f, view.target[2] = -2; /* looking away: the square is behind the camera */
    fk_human_portrait(&mesh, 1, NULL, 0, &view, b);
    EXPECT_GT(b[(4 * 8 + 4) * 3 + 2], 240);
    uint32_t flat[3] = {0, 1, 1}; /* a degenerate triangle draws nothing */
    fk_human_mesh line = {v, flat, 3};
    view.eye[2] = 2, view.target[2] = 0;
    fk_human_portrait(&line, 1, NULL, 0, &view, b);
    EXPECT_GT(b[(4 * 8 + 4) * 3 + 2], 240);
    fk_human_free(&h);
}
