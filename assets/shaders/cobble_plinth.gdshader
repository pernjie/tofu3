// Twilight cobblestone street plinth with warm stall light pools.
//
// Port of streetFS (tofu-stall-study/src/02_shaders.js): procedural running-bond cobbles
// with domed toon stones and dark plum joints on the top face (from the mesh's clean planar
// UVs, see tools/blender/build_plinth.py), stacked dark stone courses on the bevelled sides,
// warm amber (tofu) and crimson-gold (theatre) light pools spilling out of the stalls,
// lantern specks, wet-stone glints and soft contact shadows for spirits + stall footprints.
// midnight_blend shifts the stone palette to a deeper starlit violet; the sandbox scales the
// pools up a little at midnight (lantern pools get warmer and brighter).
// Pair with edo_outline.gdshader (outline_mode 0) as next_pass.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

#include "res://assets/shaders/edo_common.gdshaderinc"

uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
// UV -> street metres: xy = slab size, zw = slab min corner (x, z).
uniform vec4 uv_to_metres = vec4(13.0, 6.1, -6.5, -2.9);
uniform vec3 key_dir_dusk = vec3(0.5, 0.74, 0.52);
uniform vec3 key_dir_midnight = vec3(0.46, 0.78, 0.5);
uniform vec3 env_ambient_dusk = vec3(0.4, 0.36, 0.6);
uniform vec3 env_ambient_midnight = vec3(0.27, 0.25, 0.5);
uniform vec3 env_key_dusk = vec3(0.36, 0.34, 0.5);
uniform vec3 env_key_midnight = vec3(0.2, 0.21, 0.4);
uniform vec3 env_shadow_dusk = vec3(0.82, 0.78, 1.0);
uniform vec3 env_shadow_midnight = vec3(0.76, 0.74, 1.0);
uniform vec3 joint_dusk = vec3(0.08, 0.06, 0.13);
uniform vec3 joint_midnight = vec3(0.05, 0.04, 0.1);
uniform vec3 stone_a_dusk = vec3(0.25, 0.23, 0.36);
uniform vec3 stone_a_midnight = vec3(0.21, 0.2, 0.33);
uniform vec3 stone_b_dusk = vec3(0.35, 0.31, 0.45);
uniform vec3 stone_b_midnight = vec3(0.3, 0.27, 0.42);
uniform vec3 side_dusk = vec3(0.2, 0.17, 0.3);
uniform vec3 side_midnight = vec3(0.16, 0.14, 0.26);

group_uniforms light_pools;
// Stall pools: xz centre, xz radii. pool_k = intensities (0 hides a pool).
uniform vec4 pool0 = vec4(-2.65, 1.55, 2.0, 1.25);
uniform vec4 pool1 = vec4(2.65, 1.6, 2.0, 1.3);
uniform vec3 pool_col0 = vec3(1.0, 0.62, 0.28);
uniform vec3 pool_col1 = vec3(1.0, 0.72, 0.4);
uniform vec3 pool_edge1 = vec3(0.96, 0.38, 0.36);
uniform vec2 pool_k = vec2(0.62, 0.6);
// Hanging lanterns: xz, radius, strength.
uniform vec4 lant[4];
uniform vec3 lant_col[4];

group_uniforms contact_shadows;
// Spirit shadows: xz, radius, alpha.  Stall footprints: centre xz, half extents xz.
uniform vec4 shadow0 = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 shadow1 = vec4(0.0, 0.0, 1.0, 0.0);
uniform vec4 rect0 = vec4(-2.65, -0.08, 1.58, 1.12);
uniform vec4 rect1 = vec4(2.65, -0.06, 1.62, 1.06);
uniform vec2 rect_on = vec2(1.0, 1.0);
group_uniforms;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;
varying vec3 v_local_pos;

void vertex() {
	v_local_pos = VERTEX;
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

float sd_box2(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float pool_shape(vec2 p, vec4 P) {
	vec2 q = (p - P.xy) / P.zw;
	float f = clamp(1.0 - length(q), 0.0, 1.0);
	return f * f * 0.55 + edo_band(f, 0.22) * 0.22 + edo_band(f, 0.5) * 0.18;
}

void fragment() {
	vec3 N = normalize(v_world_nrm);
	vec3 P = v_world_pos;
	vec3 V = normalize(CAMERA_POSITION_WORLD - P);
	vec3 key_dir = normalize(mix(normalize(key_dir_dusk), normalize(key_dir_midnight), midnight_blend));
	vec3 ambient = mix(env_ambient_dusk, env_ambient_midnight, midnight_blend);
	vec3 key_col = mix(env_key_dusk, env_key_midnight, midnight_blend);
	vec3 shadow_tint = mix(env_shadow_dusk, env_shadow_midnight, midnight_blend);
	vec3 joint = mix(joint_dusk, joint_midnight, midnight_blend);
	float top_w = smoothstep(0.85, 0.97, N.y);
	vec3 col;
	vec3 ns = N;
	vec3 stone;
	if (top_w > 0.5) {
		// running-bond cobbles in street metres (from the planar UVs)
		vec2 m = UV * uv_to_metres.xy + uv_to_metres.zw;
		vec2 cs = vec2(0.36, 0.27);
		vec2 g = m / cs;
		float row = floor(g.y);
		g.x += mod(row, 2.0) * 0.5 + (edo_h21(vec2(row, 3.1)) - 0.5) * 0.35;
		vec2 cell = floor(g);
		float r1 = edo_h21(cell);
		float r2 = edo_h21(cell + 7.3);
		float r3 = edo_h21(cell + 13.9);
		vec2 f = (fract(g) - 0.5) * cs;
		f += (vec2(r2, r3) - 0.5) * 0.02;
		vec2 hb = cs * 0.5 - vec2(0.026 + 0.012 * r2, 0.024 + 0.01 * r3);
		float rad = 0.055 + 0.02 * r1;
		float d = sd_box2(f, hb - rad) - rad;
		float aa = fwidth(d) + 1e-4;
		float in_stone = 1.0 - smoothstep(-aa, aa, d);
		// domed stone: tilt toward the nearest edge
		vec2 q = abs(f) - (hb - rad);
		vec2 gdir = (q.x > q.y) ? vec2(sign(f.x), 0.0) : vec2(0.0, sign(f.y));
		if (q.x > 0.0 && q.y > 0.0) {
			gdir = normalize(max(q, 0.0)) * sign(f);
		}
		float tilt = 1.0 - clamp(-d / 0.075, 0.0, 1.0);
		ns = normalize(vec3(gdir.x * tilt * 0.95, 1.0, gdir.y * tilt * 0.95));
		vec3 pm = vec3(m.x, P.y, m.y);
		float wsh = edo_vnoise3(pm * 3.3) * 0.6 + edo_vnoise3(pm * 9.1) * 0.4;
		stone = mix(mix(stone_a_dusk, stone_a_midnight, midnight_blend), mix(stone_b_dusk, stone_b_midnight, midnight_blend),
				r1 * 0.8 + wsh * 0.2);
		stone = mix(stone, stone * vec3(1.08, 0.94, 1.04), step(0.82, r3) * 0.6);
		float lit = edo_band(dot(ns, key_dir), 0.55);
		col = stone * (ambient * shadow_tint + key_col * (0.55 + 0.45 * lit));
		col *= 1.0 + (wsh - 0.5) * 0.12;
		col = mix(joint * (ambient + 0.1), col, in_stone);
	} else {
		// bevelled slab sides: stacked dark stone courses
		vec3 lp = v_local_pos;
		float u = abs(N.x) > abs(N.z) ? lp.z : lp.x;
		float cy = lp.y / 0.17;
		float crow = floor(cy);
		float cu = (u + mod(crow, 2.0) * 0.32) / 0.64;
		vec2 cf = vec2(fract(cu) - 0.5, fract(cy) - 0.5) * vec2(0.64, 0.17);
		float dd = sd_box2(cf, vec2(0.3, 0.068) - 0.02) - 0.02;
		float aa = fwidth(dd) + 1e-4;
		float in_s = 1.0 - smoothstep(-aa, aa, dd);
		stone = mix(side_dusk, side_midnight, midnight_blend) * (0.88 + 0.2 * edo_h21(vec2(floor(cu), crow)));
		col = stone * (ambient * shadow_tint + key_col * edo_band(dot(N, key_dir), 0.0) * 0.6);
		col = mix(joint * ambient * 0.8, col, in_s);
		col += stone * key_col * 0.35 * smoothstep(0.35, 0.8, N.y);
	}

	// warm stall light pools spilling onto the cobbles
	vec2 xz = P.xz;
	float p0 = pool_shape(xz, pool0) * pool_k.x;
	float p1 = pool_shape(xz, pool1) * pool_k.y;
	vec2 q1 = (xz - pool1.xy) / pool1.zw;
	vec3 c1 = mix(pool_col1, pool_edge1, smoothstep(0.25, 0.85, length(q1)));
	vec3 light = pool_col0 * p0 + c1 * p1;
	for (int i = 0; i < 4; i++) {
		vec4 lq = lant[i];
		if (lq.w <= 0.0) {
			continue;
		}
		vec2 dq = (xz - lq.xy) / lq.z;
		float f = clamp(1.0 - length(dq), 0.0, 1.0);
		light += lant_col[i] * (f * f * 0.6 + edo_band(f, 0.4) * 0.25) * lq.w;
	}
	float light_w = top_w > 0.5 ? 1.0 : 0.35;
	col += (stone * 2.1 + 0.13) * light * light_w;
	// wet-stone glints on the stone domes facing the stalls
	vec3 R = reflect(-V, ns);
	float gl0 = edo_band(dot(R, normalize(vec3(pool0.x, 1.6, pool0.y - 1.0) - P)), 0.93) * p0;
	float gl1 = edo_band(dot(R, normalize(vec3(pool1.x, 1.6, pool1.y - 1.0) - P)), 0.93) * p1;
	col += (pool_col0 * gl0 + pool_col1 * gl1) * 0.35 * top_w;

	// soft contact shadows
	float sh = 0.0;
	vec2 s0 = (xz - shadow0.xy) / vec2(shadow0.z, shadow0.z * 0.8);
	sh = max(sh, (1.0 - smoothstep(0.2, 1.0, length(s0))) * shadow0.w);
	vec2 s1 = (xz - shadow1.xy) / vec2(shadow1.z, shadow1.z * 0.8);
	sh = max(sh, (1.0 - smoothstep(0.2, 1.0, length(s1))) * shadow1.w);
	float r0 = sd_box2(xz - rect0.xy, rect0.zw);
	float rr1 = sd_box2(xz - rect1.xy, rect1.zw);
	sh = max(sh, (1.0 - smoothstep(0.0, 0.5, r0)) * step(0.0, r0) * 0.45 * rect_on.x);
	sh = max(sh, (1.0 - smoothstep(0.0, 0.5, rr1)) * step(0.0, rr1) * 0.45 * rect_on.y);
	col *= 1.0 - sh * top_w;
	ALBEDO = edo_to_output(col);
}
