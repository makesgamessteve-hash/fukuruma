#include <math.h>
#include <string.h>

#include "core/mat4.h"
#include "gfx/frame.h"
#include "gfx/shadow.h"
#include "utest.h"

static void perspective(float m[16], float fovy, float aspect, float n, float f) {
    float t = 1.0f / tanf(fovy / 2);
    memset(m, 0, 16 * sizeof(float));
    m[0] = t / aspect, m[5] = t, m[10] = (f + n) / (n - f), m[11] = -1, m[14] = 2 * f * n / (n - f);
}

UTEST(mat4, multiply_inverse_point) {
    float a[16], b[16], c[16], inv[16], p[3] = {1, 2, 3}, q[3];
    fk_mat4_identity(a);
    a[12] = 5, a[13] = -2; /* translation */
    perspective(b, 1.0f, 1.5f, 0.1f, 100.0f);
    fk_mat4_mul(c, b, a);
    ASSERT_TRUE(fk_mat4_inverse(inv, c));
    fk_mat4_mul(c, c, inv); /* aliasing the output */
    for (int i = 0; i < 16; i++) EXPECT_NEAR(c[i], i % 5 == 0 ? 1.0f : 0.0f, 1e-4);
    fk_mat4_point(a, p, q);
    EXPECT_NEAR(q[0], 6.0f, 1e-6);
    EXPECT_NEAR(q[1], 0.0f, 1e-6);
    float zero[16] = {0};
    EXPECT_FALSE(fk_mat4_inverse(inv, zero));
}

UTEST(mat4, ortho_and_look) {
    float o[16], v[16], p[3], q[3];
    fk_mat4_ortho(o, -2, 2, -1, 1, 0, 10);
    p[0] = 2, p[1] = 1, p[2] = -10;
    fk_mat4_point(o, p, q);
    EXPECT_NEAR(q[0], 1.0f, 1e-6);
    EXPECT_NEAR(q[1], 1.0f, 1e-6);
    EXPECT_NEAR(q[2], 1.0f, 1e-6);
    float eye[3] = {0, 0, 5}, dir[3] = {0, 0, -2}, up[3] = {0, 1, 0};
    fk_mat4_look(v, eye, dir, up);
    p[0] = 0, p[1] = 0, p[2] = 0;
    fk_mat4_point(v, p, q);
    EXPECT_NEAR(q[2], -5.0f, 1e-6); /* the origin is 5 units in front of the camera */
}

UTEST(shadow, splits) {
    float prev = 0.1f;
    for (int i = 0; i < 4; i++) {
        float s = fk_shadow_split(i, 4, 0.1f, 1000.0f);
        EXPECT_GT(s, prev);
        prev = s;
    }
    EXPECT_NEAR(prev, FK_SHADOW_DISTANCE, 1e-3); /* capped at the shadow distance */
    EXPECT_NEAR(fk_shadow_split(0, 1, 0.1f, 20.0f), 20.0f, 1e-4);
}

static void cascade_for_camera(fk_cascade *c, float cx, const float to_light[3]) {
    float proj[16], view[16], vp[16], inv[16];
    perspective(proj, 0.8f, 16.0f / 9.0f, 0.1f, 100.0f);
    fk_mat4_identity(view);
    view[12] = -cx; /* camera moved to x = cx */
    fk_mat4_mul(vp, proj, view);
    fk_mat4_inverse(inv, vp);
    fk_shadow_cascade(c, inv, 0.1f, 100.0f, 0.1f, 10.0f, to_light, 1024);
}

UTEST(shadow, texel_snapping) {
    const float to_light[3] = {0.48f, 0.64f, 0.6f};
    fk_cascade first, prev, cur;
    cascade_for_camera(&first, 0.0f, to_light);
    EXPECT_GT(first.texel, 0.0f);
    EXPECT_NEAR(first.split, 10.0f, 1e-6);
    /* 20 camera steps of 1/40 texel (half a texel in all): without snapping every step would move the
       cascade; with snapping it changes at most once. */
    int changes = 0;
    prev = first;
    for (int i = 1; i <= 20; i++) {
        cascade_for_camera(&cur, first.texel * 0.025f * (float)i, to_light);
        changes += memcmp(prev.view_proj, cur.view_proj, sizeof cur.view_proj) != 0;
        prev = cur;
    }
    EXPECT_LE(changes, 1);
    const float up[3] = {0, 1, 0}; /* straight down needs a different up vector */
    cascade_for_camera(&cur, 0.0f, up);
    EXPECT_GT(cur.texel, 0.0f);
}

UTEST(frame, recording) {
    fk_frame_reset();
    fk_frame *f = fk_frame_get();
    EXPECT_NEAR(f->sun_dir[0] * f->sun_dir[0] + f->sun_dir[1] * f->sun_dir[1] + f->sun_dir[2] * f->sun_dir[2], 1.0f, 1e-5);
    fk_mesh mesh = {0};
    float m[16];
    fk_mat4_identity(m);
    fk_material mat;
    fk_material_default(&mat);
    mat.emission[2] = 3.0f;
    for (int i = 0; i < 200; i++) fk_frame_draw(&mesh, m, &mat); /* grows past the first allocation */
    fk_frame_overlay(&mesh, m);
    EXPECT_EQ(f->ndraws, 200);
    EXPECT_EQ(f->draws[199].material.emission[2], 3.0f);
    EXPECT_EQ(f->noverlays, 1);
    fk_point_light light = {{0, 0, 0}, {1, 1, 1}, 5, false};
    for (int i = 0; i < FK_MAX_LIGHTS + 5; i++) fk_frame_light(&light);
    EXPECT_EQ(f->nlights, FK_MAX_LIGHTS);
    fk_frame_begin();
    EXPECT_EQ(f->ndraws + f->noverlays + f->nlights, 0);
    EXPECT_NEAR(fk_srgb_to_linear(0.5f), 0.2176f, 1e-3);
    EXPECT_EQ(fk_srgb_to_linear(-1.0f), 0.0f);
}

UTEST(settings, validation) {
    fk_gfx_settings s;
    fk_gfx_settings_default(&s);
    EXPECT_TRUE(fk_gfx_settings_check(&s) == NULL);
    const struct {
        int *field;
        int bad;
        const char *name;
    } cases[] = {{&s.width, 10, "width"},
                 {&s.height, 9999, "height"},
                 {&s.supersample, 3, "supersample"},
                 {&s.shadow_cascades, 5, "shadow_cascades"},
                 {&s.shadow_size, 100, "shadow_size"},
                 {&s.ao_samples, 17, "ao_samples"},
                 {&s.max_lights, -1, "max_lights"},
                 {&s.point_shadows, 5, "point_shadows"},
                 {&s.point_shadow_size, 32, "point_shadow_size"}};
    for (size_t i = 0; i < sizeof cases / sizeof *cases; i++) {
        fk_gfx_settings_default(&s);
        *cases[i].field = cases[i].bad;
        EXPECT_STREQ(fk_gfx_settings_check(&s), cases[i].name);
    }
}

UTEST(upscale, rectangles_and_mapping) {
    int r[4];
    fk_gfx_upscale_rect(1920, 1080, 480, 270, r);
    EXPECT_TRUE(r[0] == 0 && r[1] == 0 && r[2] == 1920 && r[3] == 1080);
    fk_gfx_upscale_rect(2340, 1080, 480, 270, r); /* a phone in landscape: bars left and right */
    EXPECT_TRUE(r[0] == 210 && r[1] == 0 && r[2] == 1920 && r[3] == 1080);
    fk_gfx_upscale_rect(1000, 700, 480, 270, r); /* 2x, centred */
    EXPECT_TRUE(r[0] == 20 && r[1] == 80 && r[2] == 960 && r[3] == 540);
    fk_gfx_upscale_rect(240, 270, 480, 270, r); /* smaller than the image: scaled down to fit */
    EXPECT_TRUE(r[2] == 240 && r[3] == 135);
    fk_gfx_upscale_rect(2340, 1080, 480, 270, r);
    fk_gfx_set_window(2340, 1080, r);
    float x = 210.0f / 2340.0f, y = 0.5f, dx = 1.0f / 2340.0f, dy = 0;
    fk_gfx_map_point(&x, &y);
    EXPECT_NEAR(x, 0.0f, 1e-5); /* the left edge of the image */
    EXPECT_NEAR(y, 0.5f, 1e-5);
    fk_gfx_map_delta(&dx, &dy);
    EXPECT_NEAR(dx, 1.0f / 1920.0f, 1e-7);
    int identity[4] = {0, 0, 1, 1};
    fk_gfx_set_window(1, 1, identity);
}

UTEST(mesh, normals) {
    /* Two triangles sharing an edge, one flat and one folded up; plus a degenerate triangle. */
    fk_vertex v[6];
    memset(v, 0, sizeof v);
    const float p[6][3] = {{0, 0, 0}, {1, 0, 0}, {0, 0, -1}, {1, 0, -1}, {5, 5, 5}, {5, 5, 5}};
    for (int i = 0; i < 6; i++) memcpy(v[i].position, p[i], sizeof p[i]);
    const uint32_t idx[9] = {0, 1, 2, 1, 3, 2, 4, 5, 4};
    fk_mesh_normals(v, 6, idx, 9);
    EXPECT_NEAR(v[0].normal[1], 1.0f, 1e-6); /* both triangles face up */
    EXPECT_NEAR(v[1].normal[1], 1.0f, 1e-6);
    EXPECT_NEAR(v[4].normal[1], 1.0f, 1e-6); /* degenerate: up rather than zero */
}

UTEST(mesh, tangents) {
    /* A quad in the ground plane with u along +x and v along -z; plus a triangle without usable UVs. */
    fk_vertex v[7];
    memset(v, 0, sizeof v);
    const float p[7][3] = {{0, 0, 0}, {1, 0, 0}, {1, 0, -1}, {0, 0, -1}, {0, 0, 0}, {1, 0, 0}, {0, 0, 1}};
    const float uv[7][2] = {{0, 0}, {1, 0}, {1, 1}, {0, 1}, {0, 0}, {0, 0}, {0, 0}};
    for (int i = 0; i < 7; i++) memcpy(v[i].position, p[i], sizeof p[i]), memcpy(v[i].uv, uv[i], sizeof uv[i]);
    const uint32_t idx[9] = {0, 1, 2, 0, 2, 3, 4, 6, 5};
    fk_mesh_normals(v, 7, idx, 9);
    fk_mesh_tangents(v, 7, idx, 9);
    EXPECT_NEAR(v[0].tangent[0], 1.0f, 1e-6);
    EXPECT_NEAR(v[0].tangent[3], 1.0f, 1e-6); /* bitangent (n x t) points along +v */
    EXPECT_NEAR(v[4].tangent[0], 1.0f, 1e-6); /* no UVs: a tangent along x rather than zero */
    /* mirrored UVs flip the bitangent sign */
    for (int i = 0; i < 4; i++) v[i].uv[1] = -v[i].uv[1];
    fk_mesh_tangents(v, 7, idx, 9);
    EXPECT_NEAR(v[0].tangent[3], -1.0f, 1e-6);
}

UTEST(frame, text_rects_and_runs) {
    fk_frame_reset();
    fk_frame *f = fk_frame_get();
    const float white[4] = {1, 1, 1, 1};
    fk_frame_text(8, 8, "Gr\xc3\xbc\xc3\x9f" "e A\nB", white); /* "Grüße A", a line break, "B" */
    EXPECT_EQ(f->nsprites, 14);             /* G r ? ? e A B, each over its shadow: spaces draw nothing, one '?' per character */
    EXPECT_NEAR(f->sprites[5].u0, (float)('?' % 16) / 16.0f, 1e-6);
    EXPECT_EQ(f->sprites[13].y, 16.0f);     /* "B" is on the next line */
    EXPECT_EQ(f->sprites[13].x, 8.0f);
    EXPECT_EQ(f->sprites[12].x, 9.0f);      /* its shadow, a pixel down and right, in black */
    EXPECT_EQ(f->sprites[12].color[0], 0.0f);
    fk_mesh mesh = {0};
    float m[16];
    fk_mat4_identity(m);
    fk_frame_overlay(&mesh, m);
    fk_frame_rect(0, 0, 10, 5, white);
    fk_frame_rect(1, 1, 2, 2, white);
    EXPECT_EQ(f->noverlays, 3); /* text run, mesh, rectangle run */
    EXPECT_TRUE(f->overlays[0].mesh == NULL && f->overlays[0].count == 14);
    EXPECT_TRUE(f->overlays[2].mesh == NULL && f->overlays[2].first == 14 && f->overlays[2].count == 2);
    EXPECT_EQ(f->sprites[14].u0, 0.0f); /* rectangles use the solid cell 0 */
    for (int i = 0; i < 300; i++) fk_frame_rect(0, 0, 1, 1, white); /* grows */
    EXPECT_EQ(f->nsprites, 316);
    fk_frame_reset();
}

UTEST(frame, sub_slices) { /* fix-jump-ship-scale: depth that keeps its precision from centimetres to megametres */
    fk_frame_reset();
    fk_frame *f = fk_frame_get();
    perspective(f->projection, 1.0f, 16.0f / 9.0f, 0.05f, 400.0f);
    fk_mat4_identity(f->view);
    fk_sub_slice s[FK_SUB_MAX];
    int n = fk_frame_sub_slices(f, s);
    EXPECT_EQ(n, 8); /* near, local in two, planetary in four, celestial */
    EXPECT_EQ(s[0].slice, FK_SLICE_NEAR);
    EXPECT_TRUE(s[1].slice == FK_SLICE_LOCAL && s[2].slice == FK_SLICE_LOCAL);
    EXPECT_NEAR(s[1].near, 0.05f, 1e-4f);
    EXPECT_NEAR(s[1].far, 20.0f, 1e-4f);
    EXPECT_NEAR(s[2].far, 400.0f, 0.2f); /* (read back from the projection: float rounding) */
    EXPECT_NEAR(s[3].near, 400.0f, 1e-2f);
    EXPECT_NEAR(s[6].far, 2e7f, 1.0f);
    EXPECT_NEAR(s[4].near / s[3].near, s[5].near / s[4].near, 1e-2f); /* geometric steps */
    EXPECT_EQ(s[7].slice, FK_SLICE_CELESTIAL);
    EXPECT_EQ(s[0].lo, 0.0f);
    for (int i = 0; i < n - 1; i++) EXPECT_EQ(s[i].hi, s[i + 1].lo); /* the depth buffer shared out without gaps */
    EXPECT_NEAR(s[n - 1].hi, 0.9999f, 1e-6f);
    float proj[16];
    fk_frame_sub_projection(f, &s[2], proj); /* the camera's, with 20 and 400 m planes */
    float z20 = (proj[10] * -20.0f + proj[14]) / 20.0f, z400 = (proj[10] * -400.0f + proj[14]) / 400.0f;
    EXPECT_NEAR(z20, -1.0f, 1e-4f);
    EXPECT_NEAR(z400, 1.0f, 1e-4f);
    /* routing: a 1 m mesh 10 m ahead goes into the close local sub-slice only; a 300 m one into both */
    fk_mesh mesh = {0};
    mesh.radius = 0.5f;
    fk_draw d = {0};
    d.mesh = &mesh, d.slice = FK_SLICE_LOCAL, d.bone_offset = -1;
    fk_mat4_identity(d.model);
    d.model[14] = -10.0f;
    EXPECT_TRUE(fk_frame_draw_reaches(f, &d, &s[1]));
    EXPECT_FALSE(fk_frame_draw_reaches(f, &d, &s[2]));
    EXPECT_FALSE(fk_frame_draw_reaches(f, &d, &s[3])); /* another slice */
    mesh.radius = 150.0f;
    EXPECT_TRUE(fk_frame_draw_reaches(f, &d, &s[1]) && fk_frame_draw_reaches(f, &d, &s[2]));
    d.model[0] = d.model[5] = d.model[10] = 0.001f; /* scaled down: its bounds with it */
    EXPECT_FALSE(fk_frame_draw_reaches(f, &d, &s[2]));
    d.bone_offset = 0; /* skinned: posed limbs reach a little further */
    d.model[14] = -20.2f;
    EXPECT_TRUE(fk_frame_draw_reaches(f, &d, &s[1]));
    d.material.instances = (const fk_instances *)&mesh; /* instanced: no bounds of its own, every sub-slice */
    d.model[14] = -1000.0f;
    EXPECT_TRUE(fk_frame_draw_reaches(f, &d, &s[1]) && fk_frame_draw_reaches(f, &d, &s[2]));
    /* a small planetary range takes fewer steps; an orthographic view keeps each slice whole */
    f->slice_near[FK_SLICE_PLANETARY] = 400.0f, f->slice_far[FK_SLICE_PLANETARY] = 10000.0f;
    EXPECT_EQ(fk_frame_sub_slices(f, s), 6);
    f->slice_far[FK_SLICE_PLANETARY] = 2000.0f;
    EXPECT_EQ(fk_frame_sub_slices(f, s), 5);
    perspective(f->projection, 1.0f, 1.0f, 30.0f, 50.0f); /* nothing within 20 m: the local slice whole */
    EXPECT_EQ(fk_frame_sub_slices(f, s), 4);
    fk_mat4_identity(f->projection);
    n = fk_frame_sub_slices(f, s);
    EXPECT_EQ(n, 4);
    EXPECT_TRUE(fk_frame_draw_reaches(f, &d, &s[1]));
    fk_frame_sub_projection(f, &s[1], proj);
    EXPECT_EQ(proj[10], 1.0f);
    fk_frame_reset();
}

UTEST(frame, halton) {
    EXPECT_NEAR(fk_halton(1, 2), 0.0f, 1e-6);
    EXPECT_NEAR(fk_halton(2, 2), -0.25f, 1e-6);
    EXPECT_NEAR(fk_halton(1, 3), 1.0f / 3.0f - 0.5f, 1e-6);
    EXPECT_NEAR(fk_halton(0, 2), -0.5f, 1e-6);
}

UTEST(settings, fill_the_window) {
    fk_gfx_settings s;
    fk_gfx_settings_default(&s);
    int w, h;
    fk_gfx_internal_size(&s, 2340, 1080, &w, &h);
    EXPECT_TRUE(w == 585 && h == 270);
    fk_gfx_internal_size(&s, 1920, 1080, &w, &h);
    EXPECT_TRUE(w == 480 && h == 270);
    fk_gfx_internal_size(&s, 1280, 720, &w, &h);
    EXPECT_TRUE(w == 640 && h == 360);
    fk_gfx_internal_size(&s, 400, 300, &w, &h); /* smaller than the configured size */
    EXPECT_TRUE(w == 480 && h == 270);
    fk_gfx_internal_size(&s, 8000, 280, &w, &h); /* very wide: capped */
    EXPECT_EQ(w, 3840);
    s.fill = false;
    fk_gfx_internal_size(&s, 2340, 1080, &w, &h);
    EXPECT_TRUE(w == 480 && h == 270);
    fk_gfx_set_image_size(640, 360);
    fk_gfx_image_size(&w, &h);
    EXPECT_TRUE(w == 640 && h == 360);
    fk_gfx_settings_default(&s); /* also resets the image size */
    fk_gfx_image_size(&w, &h);
    EXPECT_EQ(w, 480);
}
