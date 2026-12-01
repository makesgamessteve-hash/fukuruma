/* The crews' human figure (data/people/human.bin, written by tools/people/build_human.py): a base mesh, a skeleton
   whose joints follow the morphs, morph targets and parts (skin, suit, hair, ...) with levels of detail. A person is
   the base mesh morphed by their weights; their parts are built from it into meshes, and their portrait is rendered
   from it in software, the same every time on every platform. Plain C: no GL. */
#pragma once
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#include "gfx/gfx.h"

#define FK_HUMAN_BONES 32
#define FK_HUMAN_LODS 4
#define FK_HUMAN_NAME 64
#define FK_HUMAN_COLORS 8

typedef struct {
    char name[FK_HUMAN_NAME];
    int parent; /* -1: the root */
    int count;  /* the joint is the mean of these base vertices */
    uint16_t *verts;
} fk_human_bone;

typedef struct {
    char name[FK_HUMAN_NAME];
    float scale; /* metres per step */
    int count;
    uint16_t *idx;
    int8_t *delta; /* x, y, z steps per moved vertex */
} fk_human_target;

typedef struct {
    int vertex_count, triangle_count;
    uint16_t *verts; /* base vertices */
    uint8_t *tags;   /* a byte of paint per vertex: a colour's number, or (blend) the share of the second colour */
    uint16_t *tris;  /* three local vertices per triangle */
} fk_human_lod;

typedef struct {
    char name[FK_HUMAN_NAME];
    int lod_count;
    fk_human_lod lods[FK_HUMAN_LODS];
} fk_human_part;

typedef struct {
    int vertex_count;
    float *base;               /* x, y, z per vertex, metres, Y up, facing +Z */
    uint8_t *joints, *weights; /* four bones per vertex; weights sum to 255 */
    int bone_count;
    fk_human_bone bones[FK_HUMAN_BONES];
    int target_count;
    fk_human_target *targets;
    int part_count;
    fk_human_part *parts;
} fk_human;

/* How a part is painted: colours (sRGB) picked by each vertex's tag, or with blend the first two mixed by it; offset:
   metres out along the normals (hair and beards stand off the skin). */
typedef struct {
    float colors[FK_HUMAN_COLORS][3];
    int count;
    bool blend;
    float offset;
} fk_human_paint;

/* Parses the file into h (which owns copies of everything). On failure returns false with the reason in err. */
bool fk_human_parse(fk_human *h, const uint8_t *data, size_t size, char *err, size_t err_size);
void fk_human_free(fk_human *h);
int fk_human_find_target(const fk_human *h, const char *name); /* -1: none */
int fk_human_find_part(const fk_human *h, const char *name);   /* -1: none */

/* pos (3 floats per vertex) = base + the targets times their weights (one per target); then, if height > 0, scaled so
   the figure stands height tall with its lowest point at y = 0. */
void fk_human_morph(const fk_human *h, const float *weights, float height, float *pos);
/* heads (3 floats per bone): each joint where the morphed vertices put it. */
void fk_human_joints(const fk_human *h, const float *pos, float *heads);
/* Builds a part's level of detail from morphed positions: lod->vertex_count vertices with colours, normals, joints and
   weights, and 3 * lod->triangle_count indices. */
void fk_human_build(const fk_human *h, const fk_human_lod *lod, const float *pos, const fk_human_paint *paint, fk_vertex *v, uint32_t *idx);

typedef struct {
    const fk_vertex *v;
    const uint32_t *idx;
    int index_count;
} fk_human_mesh;

typedef struct {
    float eye[3], target[3], fov;     /* the camera; fov: vertical, radians */
    float key[3], key_color[3];       /* direction towards the key light, its linear colour */
    float fill[3], fill_color[3];     /* and the fill's */
    float ambient[3], rim_color[3];   /* linear */
    float background[3];              /* sRGB */
    int size, colors;                 /* the portrait's side in pixels; colours kept (0: all) */
} fk_human_view;

/* Renders the meshes (posed by bones, 16 floats each, column-major, when not NULL) into size x size sRGB pixels
   (3 bytes each, top row first): four samples a pixel each way, then reduced to view->colors colours. */
void fk_human_portrait(const fk_human_mesh *meshes, int mesh_count, const float *bones, int bone_count, const fk_human_view *view, uint8_t *rgb);
