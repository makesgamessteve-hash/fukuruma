#include "assets/human.h"

#include <math.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "gfx/frame.h"

/* Reading the file ------------------------------------------------------------------------------------------- */

typedef struct {
    const uint8_t *p, *end;
    bool bad;
} reader;

static bool take(reader *r, void *out, size_t n) {
    if (r->bad || (size_t)(r->end - r->p) < n) {
        r->bad = true;
        if (out) memset(out, 0, n);
        return false;
    }
    if (out) memcpy(out, r->p, n);
    r->p += n;
    return true;
}

static uint32_t u32(reader *r) {
    uint8_t b[4];
    take(r, b, 4);
    return (uint32_t)b[0] | (uint32_t)b[1] << 8 | (uint32_t)b[2] << 16 | (uint32_t)b[3] << 24;
}

static unsigned u16(reader *r) {
    uint8_t b[2];
    take(r, b, 2);
    return (unsigned)b[0] | (unsigned)b[1] << 8;
}

static unsigned u8(reader *r) {
    uint8_t b;
    take(r, &b, 1);
    return b;
}

static float f32(reader *r) {
    uint32_t u = u32(r);
    float f;
    memcpy(&f, &u, 4);
    return f;
}

static void name(reader *r, char *out) {
    unsigned n = u8(r);
    if (n >= FK_HUMAN_NAME) r->bad = true;
    take(r, r->bad ? NULL : out, r->bad ? 0 : n);
    out[r->bad ? 0 : n] = 0;
}

/* count little-endian u16s, each below limit; NULL (and r->bad) when the file is short or one is out of range */
static uint16_t *u16s(reader *r, size_t count, unsigned limit) {
    if (r->bad || (size_t)(r->end - r->p) / 2 < count) {
        r->bad = true;
        return NULL;
    }
    uint16_t *out = malloc(count * 2 + 2);
    if (!out) abort(); /* out of memory while loading: nothing sensible to continue with */
    for (size_t i = 0; i < count; i++)
        if ((out[i] = (uint16_t)u16(r)) >= limit) r->bad = true;
    return out;
}

static void *bytes(reader *r, size_t count) {
    void *out = malloc(count + 1);
    if (!out) abort();
    take(r, out, count);
    return out;
}

bool fk_human_parse(fk_human *h, const uint8_t *data, size_t size, char *err, size_t err_size) {
    memset(h, 0, sizeof *h);
    reader r = {data, data + size, false};
    char magic[4];
    if (!take(&r, magic, 4) || memcmp(magic, "FKH1", 4)) {
        snprintf(err, err_size, "not a human figure (FKH1)");
        return false;
    }
    uint32_t nv = u32(&r);
    if (nv == 0 || nv > 65535 || (size_t)(r.end - r.p) / 20 < nv) r.bad = true;
    if (!r.bad) {
        h->vertex_count = (int)nv;
        h->base = malloc((size_t)nv * 12);
        if (!h->base) abort();
        for (uint32_t i = 0; i < nv * 3; i++) h->base[i] = f32(&r);
        h->joints = bytes(&r, (size_t)nv * 4);
        h->weights = bytes(&r, (size_t)nv * 4);
    }
    uint32_t nb = u32(&r);
    if (nb == 0 || nb > FK_HUMAN_BONES) r.bad = true;
    for (uint32_t b = 0; !r.bad && b < nb; b++) {
        fk_human_bone *bone = &h->bones[h->bone_count++];
        name(&r, bone->name);
        unsigned parent = u8(&r);
        bone->parent = parent == 255 ? -1 : (int)parent;
        if (bone->parent >= (int)b) r.bad = true; /* parents come first */
        bone->count = (int)u16(&r);
        if (bone->count == 0) r.bad = true;
        bone->verts = u16s(&r, (size_t)bone->count, nv);
    }
    for (int i = 0; !r.bad && i < h->vertex_count * 4; i++)
        if (h->joints[i] >= h->bone_count) r.bad = true;
    uint32_t nt = u32(&r);
    if (nt > 4096) r.bad = true;
    if (!r.bad) {
        h->targets = calloc(nt + 1, sizeof *h->targets);
        if (!h->targets) abort();
    }
    for (uint32_t t = 0; !r.bad && t < nt; t++) {
        fk_human_target *tg = &h->targets[h->target_count++];
        name(&r, tg->name);
        tg->scale = f32(&r);
        uint32_t n = u32(&r);
        if (n > nv || !isfinite(tg->scale)) r.bad = true;
        tg->count = r.bad ? 0 : (int)n;
        tg->idx = u16s(&r, (size_t)tg->count, nv);
        tg->delta = r.bad ? NULL : bytes(&r, (size_t)tg->count * 3);
    }
    uint32_t np = u32(&r);
    if (np > 256) r.bad = true;
    if (!r.bad) {
        h->parts = calloc(np + 1, sizeof *h->parts);
        if (!h->parts) abort();
    }
    for (uint32_t p = 0; !r.bad && p < np; p++) {
        fk_human_part *part = &h->parts[h->part_count++];
        name(&r, part->name);
        unsigned lods = u8(&r);
        if (lods == 0 || lods > FK_HUMAN_LODS) r.bad = true;
        for (unsigned l = 0; !r.bad && l < lods; l++) {
            fk_human_lod *lod = &part->lods[part->lod_count++];
            uint32_t n = u32(&r);
            if (n == 0 || n > nv) r.bad = true;
            lod->vertex_count = r.bad ? 0 : (int)n;
            lod->verts = u16s(&r, (size_t)lod->vertex_count, nv);
            lod->tags = r.bad ? NULL : bytes(&r, (size_t)lod->vertex_count);
            uint32_t tris = u32(&r);
            if (tris > 3 * 65536u) r.bad = true;
            lod->triangle_count = r.bad ? 0 : (int)tris;
            lod->tris = u16s(&r, (size_t)lod->triangle_count * 3, (unsigned)lod->vertex_count);
        }
    }
    if (!r.bad && r.p != r.end) r.bad = true;
    if (r.bad) {
        fk_human_free(h);
        snprintf(err, err_size, "a damaged human figure");
        return false;
    }
    return true;
}

void fk_human_free(fk_human *h) {
    free(h->base);
    free(h->joints);
    free(h->weights);
    for (int b = 0; b < h->bone_count; b++) free(h->bones[b].verts);
    for (int t = 0; t < h->target_count; t++) free(h->targets[t].idx), free(h->targets[t].delta);
    for (int p = 0; p < h->part_count; p++)
        for (int l = 0; l < h->parts[p].lod_count; l++) {
            fk_human_lod *lod = &h->parts[p].lods[l];
            free(lod->verts), free(lod->tags), free(lod->tris);
        }
    free(h->targets);
    free(h->parts);
    memset(h, 0, sizeof *h);
}

int fk_human_find_target(const fk_human *h, const char *name) {
    for (int t = 0; t < h->target_count; t++)
        if (!strcmp(h->targets[t].name, name)) return t;
    return -1;
}

int fk_human_find_part(const fk_human *h, const char *name) {
    for (int p = 0; p < h->part_count; p++)
        if (!strcmp(h->parts[p].name, name)) return p;
    return -1;
}

/* People --------------------------------------------------------------------------------------------------- */

void fk_human_morph(const fk_human *h, const float *weights, float height, float *pos) {
    memcpy(pos, h->base, (size_t)h->vertex_count * 12);
    for (int t = 0; t < h->target_count; t++) {
        const fk_human_target *tg = &h->targets[t];
        float s = weights[t] * tg->scale;
        if (s == 0) continue;
        for (int i = 0; i < tg->count; i++)
            for (int k = 0; k < 3; k++) pos[tg->idx[i] * 3 + k] += tg->delta[i * 3 + k] * s;
    }
    if (height <= 0) return;
    float lo = pos[1], hi = pos[1];
    for (int i = 1; i < h->vertex_count; i++) lo = fminf(lo, pos[i * 3 + 1]), hi = fmaxf(hi, pos[i * 3 + 1]);
    float s = hi > lo ? height / (hi - lo) : 1;
    for (int i = 0; i < h->vertex_count; i++) {
        pos[i * 3] *= s;
        pos[i * 3 + 1] = (pos[i * 3 + 1] - lo) * s;
        pos[i * 3 + 2] *= s;
    }
}

void fk_human_joints(const fk_human *h, const float *pos, float *heads) {
    for (int b = 0; b < h->bone_count; b++) {
        const fk_human_bone *bone = &h->bones[b];
        double sum[3] = {0, 0, 0};
        for (int i = 0; i < bone->count; i++)
            for (int k = 0; k < 3; k++) sum[k] += pos[bone->verts[i] * 3 + k];
        for (int k = 0; k < 3; k++) heads[b * 3 + k] = (float)(sum[k] / bone->count);
    }
}

static int by_key(const void *a, const void *b) {
    uint64_t x = *(const uint64_t *)a, y = *(const uint64_t *)b;
    return x < y ? -1 : x > y;
}

void fk_human_build(const fk_human *h, const fk_human_lod *lod, const float *pos, const fk_human_paint *paint, fk_vertex *v, uint32_t *idx) {
    memset(v, 0, (size_t)lod->vertex_count * sizeof *v);
    int last = paint->count > 0 ? paint->count - 1 : 0;
    for (int i = 0; i < lod->vertex_count; i++) {
        int b = lod->verts[i], tag = lod->tags[i];
        memcpy(v[i].position, pos + b * 3, 12);
        if (paint->blend && paint->count >= 2) {
            float s = tag / 255.0f;
            for (int k = 0; k < 3; k++) v[i].color[k] = paint->colors[0][k] + (paint->colors[1][k] - paint->colors[0][k]) * s;
        } else {
            memcpy(v[i].color, paint->colors[tag < last ? tag : last], 12);
        }
        v[i].tangent[0] = v[i].tangent[3] = 1;
        for (int k = 0; k < 4; k++) {
            v[i].joints[k] = h->joints[b * 4 + k];
            v[i].weights[k] = h->weights[b * 4 + k] / 255.0f;
        }
    }
    for (int t = 0; t < lod->triangle_count * 3; t++) idx[t] = lod->tris[t];
    fk_mesh_normals(v, lod->vertex_count, idx, lod->triangle_count * 3);
    if (paint->offset == 0) return;
    /* A shell (hair, a beard) thins to nothing at its open edge: no step where it meets the skin. */
    float *share = malloc((size_t)lod->vertex_count * sizeof *share);
    uint64_t *edges = malloc((size_t)lod->triangle_count * 3 * sizeof *edges + 8);
    if (!share || !edges) abort();
    int ne = lod->triangle_count * 3;
    for (int t = 0; t < lod->triangle_count; t++)
        for (int k = 0; k < 3; k++) {
            uint64_t a = idx[t * 3 + k], b = idx[t * 3 + (k + 1) % 3];
            edges[t * 3 + k] = a < b ? a << 32 | b : b << 32 | a;
        }
    qsort(edges, (size_t)ne, sizeof *edges, by_key);
    for (int i = 0; i < lod->vertex_count; i++) share[i] = 1;
    for (int e = 0; e < ne; e++) {
        bool alone = (e == 0 || edges[e - 1] != edges[e]) && (e + 1 == ne || edges[e + 1] != edges[e]);
        if (alone) share[edges[e] >> 32] = share[edges[e] & 0xffffffffu] = 0;
    }
    for (int t = 0; t < lod->triangle_count; t++) { /* the next ring in: half way */
        const uint32_t *c = idx + t * 3;
        bool edge = share[c[0]] == 0 || share[c[1]] == 0 || share[c[2]] == 0;
        for (int k = 0; edge && k < 3; k++)
            if (share[c[k]] > 0.5f) share[c[k]] = 0.5f;
    }
    for (int i = 0; i < lod->vertex_count; i++)
        for (int k = 0; k < 3; k++) v[i].position[k] += v[i].normal[k] * paint->offset * share[i];
    free(share);
    free(edges);
}

/* Portraits ------------------------------------------------------------------------------------------------ */

#define SS 4 /* samples per pixel, each way */

static float to_linear(float c) { return c <= 0.04045f ? c / 12.92f : powf((c + 0.055f) / 1.055f, 2.4f); }
static float to_srgb(float c) {
    if (c > 0.8f) c = 0.8f + 0.2f * (1 - expf(-(c - 0.8f) / 0.2f)); /* a soft shoulder instead of a hard clip */
    if (c < 0) c = 0;
    return c <= 0.0031308f ? c * 12.92f : 1.055f * powf(c, 1 / 2.4f) - 0.055f;
}
static float dot3(const float *a, const float *b) { return a[0] * b[0] + a[1] * b[1] + a[2] * b[2]; }
static void norm3(float *a) {
    float l = sqrtf(dot3(a, a));
    if (l > 0) a[0] /= l, a[1] /= l, a[2] /= l;
}
static void cross3(const float *a, const float *b, float *o) {
    o[0] = a[1] * b[2] - a[2] * b[1], o[1] = a[2] * b[0] - a[0] * b[2], o[2] = a[0] * b[1] - a[1] * b[0];
}

typedef struct {
    float x, y, z, c[3];
} shaded;

/* The vertex posed, seen and lit. */
static shaded shade(const fk_vertex *v, const float *bones, int bone_count, const fk_human_view *view, const float *r, const float *u, const float *f) {
    float p[3], n[3];
    memcpy(p, v->position, 12);
    memcpy(n, v->normal, 12);
    if (bones) {
        float m[16] = {0};
        for (int k = 0; k < 4; k++) {
            int j = (int)v->joints[k];
            if (v->weights[k] <= 0 || j >= bone_count) continue;
            for (int e = 0; e < 16; e++) m[e] += v->weights[k] * bones[j * 16 + e];
        }
        for (int k = 0; k < 3; k++) {
            p[k] = m[k] * v->position[0] + m[4 + k] * v->position[1] + m[8 + k] * v->position[2] + m[12 + k];
            n[k] = m[k] * v->normal[0] + m[4 + k] * v->normal[1] + m[8 + k] * v->normal[2];
        }
        norm3(n);
    }
    float d[3] = {p[0] - view->eye[0], p[1] - view->eye[1], p[2] - view->eye[2]}, to_eye[3] = {-d[0], -d[1], -d[2]};
    norm3(to_eye);
    float key = fmaxf(0, (dot3(n, view->key) + 0.3f) / 1.3f), fill = fmaxf(0, (dot3(n, view->fill) + 0.5f) / 1.5f);
    float rim = 1 - fmaxf(0, dot3(n, to_eye));
    rim = rim * rim * rim;
    shaded s = {dot3(d, r), dot3(d, u), dot3(d, f), {0, 0, 0}};
    for (int k = 0; k < 3; k++)
        s.c[k] = to_linear(v->color[k]) * (view->ambient[k] + key * view->key_color[k] + fill * view->fill_color[k]) + rim * view->rim_color[k];
    return s;
}

/* Median cut over the pixels' colours: deterministic on every platform (ties broken by the pixel's number). */
static const uint8_t *cut_pixels;
static int cut_channel;
static int by_channel(const void *a, const void *b) {
    int i = *(const int *)a, j = *(const int *)b;
    int d = cut_pixels[i * 3 + cut_channel] - cut_pixels[j * 3 + cut_channel];
    return d ? d : i - j;
}

static void quantise(uint8_t *rgb, int n, int colors) {
    int *order = malloc((size_t)n * sizeof *order), (*box)[2] = malloc((size_t)colors * sizeof *box), boxes = 1;
    if (!order || !box) abort();
    for (int i = 0; i < n; i++) order[i] = i;
    box[0][0] = 0, box[0][1] = n;
    cut_pixels = rgb;
    while (boxes < colors) {
        int best = -1, best_range = 0, best_channel = 0;
        for (int b = 0; b < boxes; b++) {
            if (box[b][1] - box[b][0] < 2) continue;
            for (int c = 0; c < 3; c++) {
                int lo = 255, hi = 0;
                for (int i = box[b][0]; i < box[b][1]; i++) {
                    int x = rgb[order[i] * 3 + c];
                    lo = x < lo ? x : lo, hi = x > hi ? x : hi;
                }
                if (hi - lo > best_range) best = b, best_range = hi - lo, best_channel = c;
            }
        }
        if (best < 0) break; /* every box is one colour already */
        cut_channel = best_channel;
        qsort(order + box[best][0], (size_t)(box[best][1] - box[best][0]), sizeof *order, by_channel);
        int mid = (box[best][0] + box[best][1]) / 2;
        box[boxes][0] = mid, box[boxes][1] = box[best][1], box[best][1] = mid;
        boxes++;
    }
    for (int b = 0; b < boxes; b++) {
        int sum[3] = {0, 0, 0}, count = box[b][1] - box[b][0];
        for (int i = box[b][0]; i < box[b][1]; i++)
            for (int c = 0; c < 3; c++) sum[c] += rgb[order[i] * 3 + c];
        for (int i = box[b][0]; i < box[b][1]; i++)
            for (int c = 0; c < 3; c++) rgb[order[i] * 3 + c] = (uint8_t)((sum[c] + count / 2) / count);
    }
    free(order);
    free(box);
}

void fk_human_portrait(const fk_human_mesh *meshes, int mesh_count, const float *bones, int bone_count, const fk_human_view *view, uint8_t *rgb) {
    int S = view->size * SS;
    float *color = malloc((size_t)S * S * 3 * sizeof *color), *depth = malloc((size_t)S * S * sizeof *depth);
    if (!color || !depth) abort();
    float bg[3] = {to_linear(view->background[0]), to_linear(view->background[1]), to_linear(view->background[2])};
    for (int i = 0; i < S * S; i++) {
        memcpy(color + i * 3, bg, 12);
        depth[i] = INFINITY;
    }
    float f[3] = {view->target[0] - view->eye[0], view->target[1] - view->eye[1], view->target[2] - view->eye[2]}, r[3], u[3];
    const float up[3] = {0, 1, 0};
    norm3(f);
    cross3(f, up, r);
    norm3(r);
    cross3(r, f, u);
    float focal = S * 0.5f / tanf(view->fov * 0.5f);
    for (int m = 0; m < mesh_count; m++) {
        const fk_human_mesh *mesh = &meshes[m];
        for (int t = 0; t + 2 < mesh->index_count; t += 3) {
            shaded s[3];
            bool behind = false;
            for (int k = 0; k < 3; k++) {
                s[k] = shade(&mesh->v[mesh->idx[t + k]], bones, bone_count, view, r, u, f);
                if (s[k].z < 0.01f) behind = true;
                s[k].x = S * 0.5f + s[k].x / s[k].z * focal;
                s[k].y = S * 0.5f - s[k].y / s[k].z * focal;
            }
            if (behind) continue;
            float area = (s[1].x - s[0].x) * (s[2].y - s[0].y) - (s[2].x - s[0].x) * (s[1].y - s[0].y);
            if (fabsf(area) < 1e-9f) continue;
            int x0 = (int)fmaxf(0, floorf(fminf(s[0].x, fminf(s[1].x, s[2].x)))), x1 = (int)fminf((float)(S - 1), ceilf(fmaxf(s[0].x, fmaxf(s[1].x, s[2].x))));
            int y0 = (int)fmaxf(0, floorf(fminf(s[0].y, fminf(s[1].y, s[2].y)))), y1 = (int)fminf((float)(S - 1), ceilf(fmaxf(s[0].y, fmaxf(s[1].y, s[2].y))));
            for (int y = y0; y <= y1; y++)
                for (int x = x0; x <= x1; x++) {
                    float px = x + 0.5f, py = y + 0.5f;
                    float w0 = ((s[1].x - px) * (s[2].y - py) - (s[2].x - px) * (s[1].y - py)) / area;
                    float w1 = ((s[2].x - px) * (s[0].y - py) - (s[0].x - px) * (s[2].y - py)) / area;
                    float w2 = 1 - w0 - w1;
                    if (w0 < 0 || w1 < 0 || w2 < 0) continue;
                    float z = w0 * s[0].z + w1 * s[1].z + w2 * s[2].z;
                    int i = y * S + x;
                    if (z >= depth[i]) continue;
                    depth[i] = z;
                    for (int c = 0; c < 3; c++) color[i * 3 + c] = w0 * s[0].c[c] + w1 * s[1].c[c] + w2 * s[2].c[c];
                }
        }
    }
    for (int y = 0; y < view->size; y++)
        for (int x = 0; x < view->size; x++)
            for (int c = 0; c < 3; c++) {
                float sum = 0;
                for (int j = 0; j < SS; j++)
                    for (int i = 0; i < SS; i++) sum += color[((y * SS + j) * S + x * SS + i) * 3 + c];
                rgb[(y * view->size + x) * 3 + c] = (uint8_t)lroundf(to_srgb(sum / (SS * SS)) * 255);
            }
    if (view->colors > 0) quantise(rgb, view->size * view->size, view->colors);
    free(color);
    free(depth);
}
