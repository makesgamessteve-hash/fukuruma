// Scene meshes into the G-buffer: base colour + metalness, normal + roughness, emission.
#ifdef VERTEX
in vec3 a_position;
in vec3 a_color;
in vec3 a_normal;
in vec2 a_uv;
in vec4 a_tangent;
uniform mat4 u_model;
uniform mat4 u_view_proj;
out vec3 v_color;
out vec3 v_normal;
out vec2 v_uv;
out vec4 v_tangent;
out vec3 v_object; // the vertex in the mesh's own space (terrain: metres from the chunk's centre, planet axes)
out vec2 v_layers; // terrain: snow and wetness (planet chunks keep them in the tangent, which they do not use)
out vec3 v_world;  // draw axes
void main() {
    mat4 model = u_model * skin_matrix();
    mat3 m = mat3(model); // shortcut: assumes uniform scale; add a normal matrix for non-uniform scaling
    v_color = a_color * (u_instanced == 1 ? a_inst1.y : 1.0);
    v_normal = m * instance_turn(a_normal);
    v_uv = a_uv;
    v_tangent = vec4(m * a_tangent.xyz, a_tangent.w);
    v_object = a_position;
    v_layers = a_tangent.xy;
    vec4 world = u_model * vec4(instance_point((skin_matrix() * vec4(a_position, 1.0)).xyz), 1.0);
    v_world = world.xyz;
    gl_Position = u_view_proj * world;
}
#endif

#ifdef FRAGMENT
in vec3 v_color;
in vec3 v_normal;
in vec2 v_uv;
in vec4 v_tangent;
in vec3 v_object;
in vec2 v_layers;
in vec3 v_world;
uniform vec4 u_base;
uniform float u_roughness;
uniform float u_metalness;
uniform vec3 u_emission;
uniform float u_emissive_colors; // 1: the vertex colours tint the emission (stars), not the base colour
uniform float u_normal_scale; // 0: no normal map
uniform float u_clouds;       // planet chunks: how much of the cloud cover in v_uv.x shows (fades as one comes closer)
uniform float u_one_sided;    // 1: keep normals on back faces (closed surfaces such as planets)
uniform float u_indoor;       // 1: rooms inside a doll, out of the starlight (the normal's alpha tells the lighting)
uniform float u_no_ink;       // 1: no ink lines here (grass, shrubs)
uniform sampler2D u_base_tex;        // sRGB texture: sampled as linear
uniform sampler2D u_metal_rough_tex; // glTF layout: green roughness, blue metalness
uniform sampler2D u_normal_tex;
uniform sampler2D u_emission_tex;    // sRGB texture
uniform mat4 u_model;
uniform float u_terrain;         // > 0: the terrain material (terrain-materials spec), at this quality (1 to 3)
uniform vec3 u_terrain_origin;   // the chunk's centre (planet axes, metres) wrapped to PERIOD: detail runs on across chunks
uniform vec3 u_terrain_up;       // the world's up at the chunk (draw axes)
uniform vec3 u_weather;          // extra wetness, snow and dust from the weather
layout(location = 0) out vec4 o_base;

// Terrain detail: solid (3D) value noise, so it needs no projection and wraps with the chunk origins every PERIOD metres.
const float PERIOD = 256.0;
float lattice(vec3 c, float cells) {
    uvec3 q = uvec3(mod(c, cells));
    uint h = q.x * 73856093u ^ q.y * 19349663u ^ q.z * 83492791u;
    h = (h ^ (h >> 13u)) * 1274126177u;
    return float(h >> 16u) / 65535.0;
}
float value_noise(vec3 p, float cells) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(mix(lattice(i, cells), lattice(i + vec3(1, 0, 0), cells), f.x),
                   mix(lattice(i + vec3(0, 1, 0), cells), lattice(i + vec3(1, 1, 0), cells), f.x), f.y),
               mix(mix(lattice(i + vec3(0, 0, 1), cells), lattice(i + vec3(1, 0, 1), cells), f.x),
                   mix(lattice(i + vec3(0, 1, 1), cells), lattice(i + vec3(1, 1, 1), cells), f.x), f.y), f.z);
}
// Detail in -0.5..0.5 at cells of `size` metres, faded out where a cell would be smaller than about a pixel.
float detail(vec3 p, float size, float footprint) {
    return (value_noise(p / size, PERIOD / size) - 0.5) * (1.0 - smoothstep(0.35, 1.0, footprint / size));
}

// The terrain material over the chunk's colours: fine detail and bumps, rock on steep ground, snow on the level,
// wetness (darker, glossier) and wind-blown dust. Returns the roughness; changes base and n.
float terrain_material(inout vec3 base, inout vec3 n, float roughness) {
    vec3 p = u_terrain_origin + v_object;
    float footprint = length(fwidth(p));
    // u_terrain is the material's quality (the graphics level): 1 layers only, 2 with detail, 3 with bumps as well
    float fine = 0.0, coarse = 0.0;
    if (u_terrain > 1.5) {
        fine = detail(p, 0.4, footprint) + 0.6 * detail(p, 1.6, footprint);
        coarse = detail(p, 6.4, footprint) + 0.7 * detail(p, 25.6, footprint);
    }
    vec3 up = normalize(u_terrain_up);
    float level = dot(n, up);
    float steep = 1.0 - smoothstep(0.82, 0.965, level + coarse * 0.2); // rock from about 15 degrees (varied-terrain)
    float wet = clamp(v_layers.y + u_weather.x, 0.0, 1.0);
    // bumps: the gradient of the detail's height by differences in the chunk's own space, turned into draw axes
    // (screen-space derivatives tip single pixels over at triangle edges)
    float amp = 0.25 * (0.4 + steep);
    float h0 = fine * 0.06 + coarse * amp;
    if (u_terrain > 2.5) {
    const float E = 0.05;
    vec3 grad = vec3(detail(p + vec3(E, 0, 0), 0.4, footprint) + 0.6 * detail(p + vec3(E, 0, 0), 1.6, footprint),
                     detail(p + vec3(0, E, 0), 0.4, footprint) + 0.6 * detail(p + vec3(0, E, 0), 1.6, footprint),
                     detail(p + vec3(0, 0, E), 0.4, footprint) + 0.6 * detail(p + vec3(0, 0, E), 1.6, footprint)) * 0.06
               + vec3(detail(p + vec3(E, 0, 0), 6.4, footprint) + 0.7 * detail(p + vec3(E, 0, 0), 25.6, footprint),
                      detail(p + vec3(0, E, 0), 6.4, footprint) + 0.7 * detail(p + vec3(0, E, 0), 25.6, footprint),
                      detail(p + vec3(0, 0, E), 6.4, footprint) + 0.7 * detail(p + vec3(0, 0, E), 25.6, footprint)) * amp;
    grad = mat3(u_model) * ((grad - h0) / E);
    grad -= n * dot(n, grad); // along the surface
    float gl = length(grad);
    n = normalize(n - grad * (min(gl, 0.35) / max(gl, 1e-6)) * (1.0 - 0.7 * wet)); // at most about 19 degrees
    }
    base *= 0.82 + 0.5 * fine + 0.3 * coarse;
    vec3 rock = vec3(dot(base, vec3(0.3, 0.5, 0.2))) * vec3(1.05, 0.98, 0.9) * (0.8 + 0.6 * coarse) + 0.04;
    base = mix(base, rock, steep);
    roughness = mix(roughness, 0.75, steep);
    float snow = clamp(v_layers.x + u_weather.y, 0.0, 1.0) * smoothstep(0.45, 0.8, level);
    snow = smoothstep(0.35, 0.65, snow + fine * 0.5);
    base = mix(base, vec3(0.86, 0.9, 0.95) * (0.95 + 0.2 * fine), snow);
    roughness = mix(roughness, 0.55, snow);
    wet *= 1.0 - snow;
    base *= mix(1.0, 0.45, wet * (1.0 - steep * 0.5));
    roughness = mix(roughness, 0.12, wet);
    float dust = u_weather.z * smoothstep(0.3, 0.9, level) * (1.0 - snow);
    base = mix(base, vec3(0.58, 0.46, 0.32) * (0.9 + 0.3 * coarse), dust * 0.8);
    return mix(roughness, 0.95, dust);
}
layout(location = 1) out vec4 o_normal;
layout(location = 2) out vec4 o_emission;

// Interiors (indoor materials): surface patterns made here instead of texture images, in the mesh's own metres. The
// kind comes in the u coordinate: 0 plain (docked hulls: a light mottling), 1 floor plates, 2 wall panels, 3 ceiling
// panels with vents, 4 furniture (brushed and worn). Seams and rivets bump the normal (screen-space derivatives); grime
// gathers low on the walls and in the floor's corners; each plate varies a little in tint and roughness.
float seam(vec2 q, vec2 size, float width) { // 1 on a panel's edge, 0 inside, filtered against aliasing
    vec2 f = abs(fract(q / size + 0.5) - 0.5) * size; // distance to the nearest edge, in metres
    vec2 w = max(fwidth(q), vec2(1e-4));
    vec2 e = 1.0 - smoothstep(vec2(width) - w, vec2(width) + w, f);
    return max(e.x, e.y) * (1.0 - smoothstep(0.1, 0.3, max(w.x, w.y) / min(size.x, size.y))); // (fades where panels shrink)
}
vec3 bumped(vec3 n, float h) { // the normal tilted by the height h (metres) across the screen
    vec3 dpdx = dFdx(v_world), dpdy = dFdy(v_world);
    float dhdx = dFdx(h), dhdy = dFdy(h);
    vec3 r1 = cross(dpdy, n), r2 = cross(n, dpdx);
    float det = dot(dpdx, r1);
    vec3 g = sign(det) * (dhdx * r1 + dhdy * r2);
    vec3 b = abs(det) * n - g;
    return dot(b, b) > 1e-12 ? normalize(b) : n;
}
// Interior style (interior/style.lua): the Makers' shell and what people put on it. Kinds 5 to 11 are surfaces; 12 to
// 14 are pictures, whose corners carry where in the picture they are (the vertex colour's red and green) and a number
// (blue); v carries a hue (the doll's livery, or a world's colour).
vec3 hue_rgb(float h) { return clamp(abs(fract(h + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0 - 3.0) - 1.0, 0.0, 1.0); }
float box2(vec2 p, vec2 b) { vec2 d = abs(p) - b; return max(d.x, d.y); }
vec3 painting(vec2 uv, float seed, float hue) { // a landscape of a world: its sky, its sun, three ridges in its colour
    float s1 = fract(seed * 7.13), s2 = fract(seed * 13.7), s3 = fract(seed * 29.3);
    vec3 ground = hue_rgb(hue) * 0.5 + 0.12;
    vec3 high = hue_rgb(fract(hue + 0.4 + 0.25 * s1)) * 0.45 + 0.2;
    vec3 c = mix(mix(high, vec3(1.0, 0.82, 0.6), 0.65), high, smoothstep(0.3, 1.0, uv.y));
    vec2 sun = vec2(0.2 + 0.6 * s2, 0.58 + 0.25 * s3);
    float d = length((uv - sun) * vec2(1.5, 1.0));
    c += vec3(1.0, 0.8, 0.5) * 0.3 * (1.0 - smoothstep(0.0, 0.4, d));
    c = mix(c, vec3(1.0, 0.96, 0.85), 1.0 - smoothstep(0.05, 0.07, d));
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float ridge = 0.5 - 0.15 * fi + 0.2 * (value_noise(vec3(uv.x * (2.5 + 2.0 * fi) + seed * 31.0, fi * 3.0, seed * 9.0), 64.0) - 0.5);
        c = mix(c, mix(ground, c, 0.55 - 0.25 * fi), step(uv.y, ridge));
    }
    return c;
}
vec3 mural(vec2 uv, float hue) { // the crew's painting of the chain: seven arches, one inside the other, over a sun
    vec2 p = vec2((uv.x - 0.5) * 2.1, uv.y);
    float r = length(p);
    float ring = floor(r * 7.0 / 0.96);
    vec3 c = mix(vec3(0.93, 0.88, 0.76), vec3(0.85, 0.78, 0.62), uv.y);
    if (ring < 7.0) c = mix(hue_rgb(fract(hue + ring * 0.13)) * 0.62 + 0.14, c, step(0.86, fract(r * 7.0 / 0.96)));
    if (r < 0.06) c = vec3(1.0, 0.85, 0.4);
    return c;
}
float pictogram(vec2 p, float id) { // below 0 inside the sign's picture (p: -0.5..0.5)
    if (id < 0.5) return min(box2(p - vec2(-0.05, -0.02), vec2(0.15, 0.18)), abs(length(p - vec2(0.16, 0.0)) - 0.09) - 0.03); // galley: a mug
    if (id < 1.5) return min(box2(p - vec2(0.0, -0.1), vec2(0.32, 0.06)), min(box2(p - vec2(-0.28, 0.0), vec2(0.04, 0.18)), length(p - vec2(-0.13, 0.04)) - 0.075)); // quarters: a bed
    if (id < 2.5) return min(length(p - vec2(0.0, -0.08)) - 0.17, max(abs(p.x) * 2.0 + p.y - 0.3, -p.y - 0.05)); // bath: a drop
    if (id < 3.5) return min(box2(p, vec2(0.08, 0.26)), box2(p, vec2(0.26, 0.08))); // med bay: a cross
    if (id < 4.5) return min(abs(length(p) - 0.17) - 0.06, min(box2(p, vec2(0.045, 0.3)), box2(p, vec2(0.3, 0.045)))); // engine room: a gear
    if (id < 5.5) return min(abs(box2(p, vec2(0.23))) - 0.03, box2(p, vec2(0.23, 0.025))); // cargo deck: a crate
    if (id < 6.5) return min(abs(length(p - vec2(0.0, 0.03)) - 0.2) - 0.035, box2(p - vec2(0.0, 0.05), vec2(0.13, 0.05))); // suit bay: a helmet
    if (id < 7.5) return min(box2(p - vec2(0.0, -0.06), vec2(0.045, 0.24)), abs(length(p - vec2(0.0, 0.22)) - 0.09) - 0.04); // workshop: a spanner
    if (id < 8.5) return min(box2(p - vec2(0.0, 0.17), vec2(0.05, 0.13)), max(abs(p.x) * 1.6 + p.y - 0.06, -p.y - 0.26)); // lab: a flask
    if (id < 9.5) return min(length(p) - 0.07, min(box2(p, vec2(0.05, 0.3)), box2(p, vec2(0.3, 0.05))) + 0.0 * p.x) - 0.0; // life support: a fan
    if (id < 10.5) return min(abs(p.x) + abs(p.y) - 0.14, min(box2(p, vec2(0.32, 0.025)), box2(p - vec2(0.0, 0.0), vec2(0.025, 0.2)))); // drone bay: a drone
    if (id < 11.5) return min(length(p * vec2(1.0, 0.6) - vec2(0.0, 0.03)) - 0.17, box2(p - vec2(0.0, -0.22), vec2(0.025, 0.1))); // biotope: a leaf
    if (id < 12.5) return min(length(p - vec2(0.0, 0.2)) - 0.09, box2(p - vec2(0.0, -0.08), vec2(0.11, 0.17))); // clone bay: a person
    return min(max(abs(p.x) * 1.4 - p.y + 0.06, p.y - 0.3), max(abs(p.x) * 1.4 + p.y + 0.06, -p.y - 0.3)); // lift: up and down
}
uniform int u_instanced;      // (common.glsl declares it for the vertex stage)
uniform mat4 u_inv_view_proj; // this slice's
uniform vec4 u_depth_span;     // this slice's depth range (near, far), then 1 / the target's size
// Where this fragment is in the mesh's own metres, from its depth rather than interpolated: across the triangles of a
// hall kilometres long, an interpolated position is off by decimetres and swims with the camera's sub-pixel jitter.
vec3 object_point() {
    float z = (gl_FragCoord.z - u_depth_span.x) / (u_depth_span.y - u_depth_span.x) * 2.0 - 1.0;
    vec4 w = u_inv_view_proj * vec4(gl_FragCoord.xy * u_depth_span.zw * 2.0 - 1.0, z, 1.0);
    vec3 d = w.xyz / w.w - u_model[3].xyz;
    return transpose(mat3(u_model)) * d / dot(u_model[0].xyz, u_model[0].xyz); // (rotation and uniform scale)
}
float interior_surface(inout vec3 base, inout vec3 n, float rough) {
    float kind = floor(v_uv.x + 0.5);
    vec3 on = normalize(transpose(mat3(u_model)) * n); // the normal in the mesh's axes
    vec3 p = (u_instanced == 1 ? v_object : object_point()) + u_terrain_origin; // (instances: their own frame is not u_model's)
    vec2 q = abs(on.y) > 0.7 ? p.xz : abs(on.x) > abs(on.z) ? vec2(p.z, p.y) : vec2(p.x, p.y); // the surface's plane
    float h = 0.0, tint = 1.0;
    float mottle = value_noise(p * 2.3, 64.0) * 0.6 + value_noise(p * 9.0, 64.0) * 0.4; // 0..1
    if (kind == 1.0) { // floor plates of 1.2 m, every third a diamond tread
        vec2 tile = floor(q / 1.2 + 0.5);
        float s = seam(q, vec2(1.2), 0.025);
        float tread = mod(tile.x + tile.y * 2.0, 3.0) == 0.0 ? 1.0 : 0.0;
        float d = abs(fract((q.x + q.y) * 6.0) - 0.5) + abs(fract((q.x - q.y) * 6.0) - 0.5); // diamonds
        tread *= 1.0 - smoothstep(0.03, 0.08, max(fwidth(q.x), fwidth(q.y))); // (gone where they would alias)
        h = -s * 0.01 + tread * smoothstep(0.55, 0.75, d) * 0.003;
        tint = (0.9 + 0.2 * lattice(vec3(tile, 1.0), 4096.0)) * (1.0 - 0.45 * s) * (0.82 + 0.18 * mottle);
        rough = clamp(rough * (0.8 + 0.4 * mottle) - tread * 0.15, 0.2, 1.0);
    } else if (kind == 2.0) { // wall panels 1.5 m wide in bands of 1.05 m, rivets at their corners, a skirting
        vec2 panel = vec2(1.5, 1.05);
        float s = seam(q, panel, 0.02);
        vec2 corner = abs(fract(q / panel + 0.5) - 0.5) * panel;
        float rivet = 1.0 - smoothstep(0.012, 0.025, length(corner - vec2(0.07)));
        float skirting = 1.0 - step(0.14, p.y);
        float grime = (1.0 - smoothstep(0.0, 1.2, p.y)) * (0.4 + 0.6 * value_noise(vec3(q.x * 3.0, q.y * 0.6, 0.0), 64.0));
        h = -s * 0.008 + rivet * 0.004 + skirting * 0.01;
        tint = (0.93 + 0.12 * lattice(vec3(floor(q / panel + 0.5), 2.0), 4096.0)) * (1.0 - 0.4 * s) * (1.0 - 0.35 * grime)
               * mix(1.0, 0.55, skirting) * (0.9 + 0.1 * mottle);
        rough = clamp(rough + 0.2 * grime - 0.1 * rivet, 0.2, 1.0);
    } else if (kind == 3.0) { // ceiling panels with vent slots in every other one
        vec2 cell = floor(q / 1.0 + 0.5), f = fract(q / 1.0 + 0.5);
        float s = seam(q, vec2(1.0), 0.02);
        float vent = mod(cell.x + cell.y, 2.0) == 0.0 && all(lessThan(abs(f - 0.5), vec2(0.3))) ? step(0.5, fract(f.y * 7.0)) : 0.0;
        h = -s * 0.008 - vent * 0.01;
        tint = (1.0 - 0.45 * s) * (1.0 - 0.6 * vent) * (0.9 + 0.1 * mottle);
    } else if (kind == 4.0) { // furniture: brushed along the surface, worn lighter on raised spots
        float brushed = value_noise(vec3(q.x * 40.0, q.y * 2.0, 0.0), 64.0);
        h = (brushed - 0.5) * 0.0006;
        tint = 0.88 + 0.12 * brushed + 0.08 * smoothstep(0.65, 0.9, mottle);
        rough = clamp(rough * (0.75 + 0.5 * brushed), 0.15, 1.0);
    } else if (kind == 5.0) { // the Makers' shell: pale ribs 0.6 m apart, each a soft ridge with a pearly edge, grooves between
        float f = fract((abs(on.y) > 0.7 ? q.y : q.x) / 0.6);
        float rib = smoothstep(0.0, 0.12, f) * (1.0 - smoothstep(0.24, 0.36, f));
        float groove = step(0.36, f) * (0.5 + 0.5 * cos((f - 0.36) / 0.64 * 18.85));
        float sheen = value_noise(vec3(q * 0.7, 3.0), 64.0);
        h = rib * 0.03 - groove * 0.004;
        base = mix(base, min(base * vec3(1.18, 1.2, 1.24), vec3(0.95)), rib * 0.7);
        tint = (0.86 + 0.24 * rib) * (0.9 + 0.2 * sheen);
        rough = clamp(0.38 + 0.3 * sheen - 0.15 * rib, 0.15, 1.0);
    } else if (kind == 6.0) { // the Makers' floor: planks across the way, a fine pale inlay down each, worn in the middle
        float f = fract(q.y / 0.8);
        float s = 1.0 - smoothstep(0.0, 0.025, min(f, 1.0 - f));
        float inlay = 1.0 - smoothstep(0.0, 0.02, abs(f - 0.5));
        h = -s * 0.012;
        tint = (0.88 + 0.12 * mottle) * (1.0 - 0.4 * s) * (1.0 + 0.4 * inlay);
        rough = clamp(0.32 + 0.3 * mottle, 0.15, 1.0);
    } else if (kind == 7.0) { // people's cladding: painted panels bolted on, the doll's livery in a band at hand height, scuffed low down
        vec2 panel = vec2(1.2, 2.2);
        float s = seam(q, panel, 0.015);
        float band = step(0.95, p.y) * (1.0 - step(1.13, p.y));
        float scuff = (1.0 - smoothstep(0.0, 0.6, p.y)) * value_noise(vec3(q.x * 5.0, p.y * 2.0, 1.0), 64.0);
        float bolt = 1.0 - smoothstep(0.012, 0.024, length(abs(fract(q / panel + 0.5) - 0.5) * panel - vec2(0.06)));
        h = -s * 0.006 + bolt * 0.004;
        base = mix(base, srgb_to_linear(hue_rgb(v_uv.y) * 0.5 + 0.3), band); // (a soft accent)
        tint = (1.0 - 0.35 * s) * (1.0 - 0.35 * scuff) * (0.92 + 0.08 * mottle);
        rough = clamp(rough + 0.2 * scuff - 0.15 * band, 0.2, 1.0);
    } else if (kind == 8.0) { // carpet: a soft weave with a border every three metres
        float weave = value_noise(vec3(q * 60.0, 0.0), 64.0);
        vec2 g = abs(fract(q / 3.0) - 0.5);
        float border = step(0.42, max(g.x, g.y)) * (1.0 - step(0.455, max(g.x, g.y)));
        tint = (0.8 + 0.3 * weave) * (1.0 + 0.7 * border);
        rough = 0.95;
    } else if (kind == 9.0) { // small glazed tiles, a few a shade off
        float s = seam(q, vec2(0.3), 0.008);
        tint = (0.88 + 0.16 * lattice(vec3(floor(q / 0.3), 9.0), 4096.0)) * (1.0 - 0.5 * s);
        h = -s * 0.004;
        rough = clamp(0.16 + 0.5 * s, 0.1, 1.0);
    } else if (kind == 10.0) { // wood: boards 0.2 m wide, the grain along them
        float board = floor(q.x / 0.2);
        float s = 1.0 - smoothstep(0.004, 0.009, abs(fract(q.x / 0.2 + 0.5) - 0.5) * 0.2);
        float grain = value_noise(vec3(q.x * 34.0, q.y * 1.6, board), 64.0);
        h = -s * 0.004;
        tint = (0.78 + 0.28 * grain) * (0.88 + 0.22 * lattice(vec3(board, 1.0, 10.0), 4096.0)) * (1.0 - 0.4 * s);
        rough = clamp(0.5 + 0.25 * grain, 0.2, 1.0);
    } else if (kind == 11.0) { // a grating: bars both ways, shaded between (a plain plate where the bars would alias)
        vec2 g = abs(fract(q / 0.12) - 0.5);
        float far = smoothstep(0.02, 0.06, max(fwidth(q.x), fwidth(q.y)));
        float bar = mix(step(0.33, max(g.x, g.y)), 0.55, far);
        h = bar * 0.012 * (1.0 - far);
        tint = mix(0.5, 1.0, bar) * (0.9 + 0.1 * mottle);
        rough = 0.45;
    } else if (kind == 15.0) { // a hangar's walls: pale plates, grey ribs, a darker band at the foot; all of it grows
        // with the hall (v: its scale), so a kilometre-long hangar has plates the eye can still tell apart
        float k = max(v_uv.y, 1.0);
        vec2 plate_size = vec2(3.0, 2.4) * k;
        float along = q.x;
        float s = seam(q, plate_size, 0.03 * k);
        float fr = abs(fract(along / (12.0 * k) + 0.5) - 0.5) * 12.0 * k; // metres to the nearest rib
        float w = max(fwidth(along), 1e-4);
        float rib = 1.0 - smoothstep(0.35 * k - w, 0.35 * k + w, fr);
        float plate = lattice(vec3(floor(q / plate_size + 0.5), 15.0), 4096.0);
        float foot = abs(on.y) > 0.7 ? 0.0 : 1.0 - step(2.2, p.y);
        h = -s * 0.01 + rib * 0.05;
        base = mix(base, base * vec3(0.72, 0.76, 0.82), rib);
        tint = (0.88 + 0.18 * plate) * (1.0 - 0.35 * s) * (1.0 - 0.25 * foot) * (0.92 + 0.08 * mottle);
        rough = clamp(0.5 + 0.2 * plate - 0.2 * rib, 0.2, 1.0);
    } else if (kind >= 12.0 && kind < 15.0) { // a picture: a painting in its frame, the crew's mural, or a sign with a pictogram
        vec2 uv = v_color.rg;
        vec3 c;
        if (kind == 12.0) {
            float edge = min(min(uv.x, 1.0 - uv.x) * 1.5, min(uv.y, 1.0 - uv.y));
            c = edge < 0.06 ? vec3(0.3, 0.2, 0.12) : painting(uv, v_color.b, v_uv.y);
            h = edge < 0.06 ? 0.02 : 0.0;
            rough = edge < 0.06 ? 0.5 : 0.8;
        } else if (kind == 13.0) {
            c = mural(uv, v_uv.y) * (0.9 + 0.1 * mottle); // (painted onto the wall: its texture shows through)
            rough = 0.75;
        } else {
            float d = pictogram(uv - 0.5, floor(v_color.b * 16.0 + 0.5));
            float plate = box2(uv - 0.5, vec2(0.44));
            c = mix(hue_rgb(v_uv.y) * 0.7 + 0.08, vec3(0.95, 0.94, 0.9), 1.0 - smoothstep(-0.01, 0.01, d));
            c = mix(c, vec3(0.1), smoothstep(0.0, 0.02, plate));
            rough = 0.4;
        }
        base = srgb_to_linear(c);
    } else {
        tint = 0.92 + 0.08 * mottle;
    }
    base *= tint;
    if (h != 0.0) n = bumped(n, h);
    return rough;
}

void main() {
    if (u_ndigs > 0 && dug(v_world)) discard;
    vec3 n = normalize(gl_FrontFacing || u_one_sided > 0.5 ? v_normal : -v_normal);
    if (u_normal_scale > 0.0) {
        vec3 t = v_tangent.xyz - n * dot(n, v_tangent.xyz);
        if (dot(t, t) > 1e-8) {
            t = normalize(t);
            vec3 tn = texture(u_normal_tex, v_uv).xyz * 2.0 - 1.0;
            tn.xy *= u_normal_scale;
            n = normalize(mat3(t, cross(n, t) * v_tangent.w, n) * tn);
        }
    }
    vec3 base = srgb_to_linear(v_color) * u_base.rgb * texture(u_base_tex, v_uv).rgb; // shortcut: alpha is ignored (opaque)
    if (u_clouds > 0.0) base = mix(base, vec3(0.89, 0.91, 0.95), v_uv.x * u_clouds); // the cloud layer from afar
    vec4 mr = texture(u_metal_rough_tex, v_uv);
    float roughness = u_roughness * mr.g;
    if (u_terrain > 0.5) {
        vec3 smooth_n = n;
        roughness = terrain_material(base, n, roughness);
        if (!(dot(n, n) > 0.5)) n = smooth_n; // never a NaN into the G-buffer (false for NaN as well)
        if (!(base.r + base.g + base.b >= 0.0)) base = srgb_to_linear(v_color);
    }
    // (a model with maps of its own, a doll docked in a hangar: its v_uv is no surface kind)
    if (u_indoor > 0.5 && u_emissive_colors < 0.5 && u_terrain < 0.5 && u_normal_scale <= 0.0) roughness = interior_surface(base, n, roughness);
    o_base = vec4(linear_to_srgb(base), u_metalness * mr.b); // sRGB colour: better precision in 8 bits than linear
    // the normal's 2-bit alpha: 0 indoors, 1/3 indoors without ink, 2/3 outdoors without ink, 1 outdoors (lighting.glsl)
    o_normal = vec4(encode_normal(n), roughness, u_indoor > 0.5 ? u_no_ink / 3.0 : 1.0 - u_no_ink / 3.0);
    vec3 e = u_emission * texture(u_emission_tex, v_uv).rgb;
    if (u_emissive_colors > 0.5) e *= srgb_to_linear(v_color);
    float strength = max(max(e.r, e.g), e.b);
    o_emission = vec4(strength > 0.0 ? e / strength : vec3(0.0), min(strength / 16.0, 1.0));
}
#endif
