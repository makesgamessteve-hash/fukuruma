// Deferred lighting: star (with cascaded shadows), point lights (lamps with cube shadows), sky/ground ambient (indoors
// a dim ambient of its own), emission.
#ifdef FRAGMENT
uniform sampler2D u_base;
uniform sampler2D u_normal;
uniform sampler2D u_emission;
uniform sampler2D u_depth;
uniform sampler2D u_ao;
#if SHADOW_CASCADES > 0
uniform sampler2DArrayShadow u_shadow;
uniform mat4 u_cascade[SHADOW_CASCADES];
#endif
uniform vec4 u_splits;
uniform vec4 u_texels;
uniform mat4 u_inv_view;
uniform mat4 u_view;
uniform vec3 u_camera;
uniform vec3 u_sun_dir;
uniform vec3 u_sun_color;
uniform vec3 u_sun2_dir;   // a second star (binaries), unshadowed
uniform vec3 u_sun2_color;
uniform vec3 u_sky;
uniform vec3 u_ground;
uniform vec3 u_indoor_ambient; // inside dolls: the ambient instead of the sky's
#if POINT_SHADOWS > 0
uniform sampler2DArrayShadow u_point_shadow;
uniform mat4 u_point_vp[POINT_SHADOWS * 6]; // six 90-degree faces per shadowed light: +x, -x, +y, -y, +z, -z
#endif
uniform vec3 u_background;
uniform samplerCube u_sky_map; // the stars and the galactic band (black without a sky)
uniform float u_sky_strength;
uniform mat3 u_sky_rotation;  // world directions into the sky's
uniform float u_exposure_bias;
uniform int u_nlights;
uniform int u_nvolumes;            // local fog volumes (gas, hot haze): soft spheres, densest at their centres
uniform vec4 u_volume_pos[4];      // centre, radius
uniform vec4 u_volume_color[4];    // linear colour, density per metre at the centre
uniform vec4 u_volume_glow;        // how much each shines by itself
#if MAX_LIGHTS > 0
uniform vec4 u_light_pos[MAX_LIGHTS];
uniform vec4 u_light_color[MAX_LIGHTS];
#endif
out vec4 o_color;

float shadow(vec3 world, vec3 n, float view_depth) {
#if SHADOW_CASCADES > 0
    if (view_depth > u_splits[SHADOW_CASCADES - 1]) return 1.0;
    int c = 0;
    for (int i = 0; i < SHADOW_CASCADES - 1; i++)
        if (view_depth > u_splits[i]) c = i + 1;
    vec4 lp = u_cascade[c] * vec4(world + n * u_texels[c] * 1.5, 1.0); // normal offset against acne
    vec3 sc = lp.xyz / lp.w * 0.5 + 0.5;
    float o = 0.75 / float(SHADOW_SIZE), layer = float(c);
    return 0.25 * (texture(u_shadow, vec4(sc.xy + vec2(-o, -o), layer, sc.z)) +
                   texture(u_shadow, vec4(sc.xy + vec2(o, -o), layer, sc.z)) +
                   texture(u_shadow, vec4(sc.xy + vec2(-o, o), layer, sc.z)) +
                   texture(u_shadow, vec4(sc.xy + vec2(o, o), layer, sc.z)));
#else
    return 1.0;
#endif
}

// How lit world is by the shadowed light in slot (0-based) at light_pos: the cube face its direction falls in.
float point_shadow(int slot, vec3 world, vec3 n, vec3 light_pos) {
#if POINT_SHADOWS > 0
    vec3 d = world - light_pos, a = abs(d);
    int face = a.x >= a.y && a.x >= a.z ? (d.x > 0.0 ? 0 : 1) : a.y >= a.z ? (d.y > 0.0 ? 2 : 3) : (d.z > 0.0 ? 4 : 5);
    float texel = 2.0 * max(a.x, max(a.y, a.z)) / float(POINT_SHADOW_SIZE); // one texel's size there
    vec4 lp = u_point_vp[slot * 6 + face] * vec4(world + n * texel * 1.5, 1.0);
    vec3 sc = lp.xyz / lp.w * 0.5 + 0.5;
    float o = 0.75 / float(POINT_SHADOW_SIZE), layer = float(slot * 6 + face);
    return 0.25 * (texture(u_point_shadow, vec4(sc.xy + vec2(-o, -o), layer, sc.z)) +
                   texture(u_point_shadow, vec4(sc.xy + vec2(o, -o), layer, sc.z)) +
                   texture(u_point_shadow, vec4(sc.xy + vec2(-o, o), layer, sc.z)) +
                   texture(u_point_shadow, vec4(sc.xy + vec2(o, o), layer, sc.z)));
#else
    return 1.0;
#endif
}

// Seen through the local fog volumes along the ray from eye (dir, unit) to dist: each a soft sphere whose optical depth
// grows with how near its centre the ray passes; lit by the ambient and the star, and by its own glow.
vec3 through_volumes(vec3 color, vec3 eye, vec3 dir, float dist, vec3 ambient) {
    for (int i = 0; i < 4; i++) {
        if (i >= u_nvolumes) break;
        vec3 oc = eye - u_volume_pos[i].xyz;
        float r = u_volume_pos[i].w, b = dot(oc, dir), c = dot(oc, oc) - r * r, h = b * b - c;
        if (h <= 0.0) continue;
        h = sqrt(h);
        float t0 = max(-b - h, 0.0), t1 = min(-b + h, dist);
        if (t1 <= t0) continue;
        float closest = length(oc + dir * clamp(-b, t0, t1)) / r; // 0 at the centre, 1 at the edge
        float tau = u_volume_color[i].w * (t1 - t0) * (1.0 - closest * closest);
        float fade = 1.0 - exp(-tau);
        vec3 lit = u_volume_color[i].rgb * (ambient + u_sun_color * 0.25 + vec3(u_volume_glow[i]));
        color = mix(color, lit, fade);
    }
    return color;
}

#ifdef CEL
// Soft cel shading (visual-style spec): the light falls in three soft bands instead of a smooth ramp.
float cel(float x) { return 0.35 * smoothstep(0.0, 0.1, x) + 0.35 * smoothstep(0.3, 0.42, x) + 0.3 * smoothstep(0.65, 0.8, x); }
#else
float cel(float x) { return x; }
#endif

#ifdef OUTLINES
float inverse_z(vec2 uv) { // 1 / view depth: flat surfaces change it linearly across the screen; the sky is 0
    float d = texture(u_depth, uv).r;
    return is_sky(d) ? 0.0 : -1.0 / view_position(uv, d).z;
}
// Thin ink lines (visual-style spec): one pixel on the near side of a depth step, and where the surface turns sharply
// close by. They fade out with distance, so far landscapes and planets stay clean.
bool inked(float a) { return abs(a - 0.5) > 0.4; } // the normal's alpha: 0 or 1 (inked), 1/3 or 2/3 (not: grass, shrubs)
float ink(vec2 uv, vec3 n, float view_depth) {
    vec2 t = 1.0 / vec2(textureSize(u_depth, 0));
    float w = 1.0 / view_depth;
    float bend = max(2.0 * w - inverse_z(uv - vec2(t.x, 0.0)) - inverse_z(uv + vec2(t.x, 0.0)),
                     2.0 * w - inverse_z(uv - vec2(0.0, t.y)) - inverse_z(uv + vec2(0.0, t.y)));
    float edge = smoothstep(0.04, 0.1, bend / w);
    vec4 right = texture(u_normal, uv + vec2(t.x, 0.0)), up = texture(u_normal, uv + vec2(0.0, t.y));
    float turn = 1.0 - min(inked(right.a) ? dot(n, decode_normal(right.rg)) : 1.0, inked(up.a) ? dot(n, decode_normal(up.rg)) : 1.0);
    edge = max(edge, smoothstep(0.35, 0.7, turn) * (1.0 - smoothstep(40.0, 150.0, view_depth)));
    return edge * (1.0 - smoothstep(800.0, 3000.0, view_depth));
}
#endif

vec3 brdf(vec3 n, vec3 v, vec3 l, vec3 albedo, float rough, float metal) { // GGX, Smith, Schlick; Lambert
    vec3 h = normalize(v + l);
    float nl = max(dot(n, l), 0.0), nv = max(dot(n, v), 1e-4), nh = max(dot(n, h), 0.0), vh = clamp(dot(v, h), 0.0, 1.0); // pow of 1 - vh below 0 is NaN
    float a = rough * rough, a2 = a * a;
    float d = a2 / (PI * pow(nh * nh * (a2 - 1.0) + 1.0, 2.0));
    float k = (rough + 1.0) * (rough + 1.0) / 8.0;
    float g = nv / (nv * (1.0 - k) + k) * nl / (nl * (1.0 - k) + k);
    vec3 f0 = mix(vec3(0.04), albedo, metal);
    vec3 f = f0 + (1.0 - f0) * pow(1.0 - vh, 5.0);
    vec3 spec = d * g * f / max(4.0 * nv * nl, 1e-4);
    vec3 diffuse = (1.0 - f) * (1.0 - metal) * albedo / PI;
    return diffuse * cel(nl) + spec * nl;
}

void main() {
    float depth = texture(u_depth, v_uv).r;
    vec3 color;
    if (is_sky(depth)) {
        vec4 far = u_slice_inv_proj[1] * vec4(v_uv * 2.0 - 1.0, 1.0, 1.0); // through the pixel, in view space
        vec3 dir = normalize(mat3(u_inv_view) * (far.xyz / far.w));
        color = u_background + texture(u_sky_map, u_sky_rotation * dir).rgb * u_sky_strength;
    } else {
        vec3 world = (u_inv_view * vec4(view_position(v_uv, depth), 1.0)).xyz;
        vec4 base = texture(u_base, v_uv);
        vec3 albedo = srgb_to_linear(base.rgb);
        float metal = base.a;
        vec4 nr = texture(u_normal, v_uv);
        vec3 n = decode_normal(nr.rg);
        float rough = max(nr.b, 0.04);
        vec4 em = texture(u_emission, v_uv);
        vec3 v = normalize(u_camera - world);
        float view_depth = -(u_view * vec4(world, 1.0)).z;

        float sun = nr.a > 0.5 ? shadow(world, n, view_depth) * cloud_shadow(world - u_centre, u_sun_dir, 4) : 0.0; // a: not indoors
        if (u_water_on == 1) { // under the sea: less light the deeper, gathered into caustics by the waves
            vec3 rel = world - u_water_centre;
            float below = u_water_radius - length(rel);
            if (below > 0.0) sun *= exp(-below * 0.18) * caustics(rel, u_water_waves.x);
        }
        color = brdf(n, v, u_sun_dir, albedo, rough, metal) * u_sun_color * sun;
        if (dot(u_sun2_color, u_sun2_color) > 0.0 && nr.a > 0.5) color += brdf(n, v, u_sun2_dir, albedo, rough, metal) * u_sun2_color;
#if MAX_LIGHTS > 0
        for (int i = 0; i < MAX_LIGHTS; i++) {
            if (i >= u_nlights) break;
            vec3 d = u_light_pos[i].xyz - world;
            float dist2 = max(dot(d, d), 0.09), r = u_light_pos[i].w; // (lamps are about 0.3 m across: no singular spot)
            float window = clamp(1.0 - pow(dist2 / (r * r), 2.0), 0.0, 1.0);
            float lit = u_light_color[i].a > 0.5 ? point_shadow(int(u_light_color[i].a) - 1, world, n, u_light_pos[i].xyz) : 1.0;
            color += brdf(n, v, d * inversesqrt(dist2), albedo, rough, metal) * u_light_color[i].rgb * window * window / dist2 * lit;
        }
#endif
        float ao = texture(u_ao, v_uv).r;
        vec3 f0 = mix(vec3(0.04), albedo, metal);
        vec3 fresnel = f0 + (max(vec3(1.0 - rough), f0) - f0) * pow(1.0 - clamp(dot(n, v), 0.0, 1.0), 5.0);
        vec3 hemisphere = mix(u_ground, u_sky, n.y * 0.5 + 0.5);
        vec3 environment = mix(u_ground, u_sky, reflect(-v, n).y * 0.5 + 0.5);
        if (nr.a < 0.5) hemisphere = environment = u_indoor_ambient * (0.75 + 0.25 * n.y); // indoors: no sky, a dim fill
        color += (hemisphere * albedo * (1.0 - metal) * (1.0 - fresnel) + environment * fresnel * (1.0 - 0.7 * rough)) * ao;
        color += em.rgb * em.a * 16.0;
#ifdef OUTLINES
        if (inked(nr.a)) color = mix(color, color * 0.04, 0.92 * ink(v_uv, n, view_depth));
#endif
    }
    if (u_nvolumes > 0) { // the gas clouds and hot haze between the eye and what it sees
        vec3 to;
        float dist = 1e30;
        if (is_sky(depth)) {
            vec4 far = u_slice_inv_proj[1] * vec4(v_uv * 2.0 - 1.0, 1.0, 1.0);
            to = normalize(mat3(u_inv_view) * (far.xyz / far.w));
        } else {
            vec3 p = (u_inv_view * vec4(view_position(v_uv, depth), 1.0)).xyz - u_camera;
            dist = length(p);
            to = p / max(dist, 1e-6);
        }
        color = through_volumes(color, u_camera, to, dist, mix(u_ground, u_sky, 0.6));
    }
#ifndef HDR
    const float LDR_EXPOSURE = 4.0; // LDR fallback: no auto exposure, so a typical value for lit scenes
    color = aces(color * LDR_EXPOSURE * u_exposure_bias); // tone-map here, before the 8-bit target
#endif
    o_color = vec4(color, 1.0);
}
#endif
