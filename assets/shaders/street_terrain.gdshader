// Terraced street backdrop: cobble decks, ashlar retaining walls, slot pads, gates.
//
// The non-interactable half of the foreground / background separation rules
// (docs/art-direction.md): NO inverted-hull outline pass is ever attached to this shader,
// joints are faint low-contrast indigo seams, and every stone colour stays in a narrow,
// desaturated cool indigo / plum value band. The only warm light on the terrain is spill:
// the stalls' amber pools, the entry-gate chochin and the slot pads' corner inlays (which
// brighten under the hovered pad). Locked lanes and the street beyond the gates fade into
// a soft violet mist.
//
// Mesh channels (tools/blender/edo_street_kit.py): COLOR = rgb + emissive, UV2.x = street
// material code, UV = metres (x = lane-local x, y = lane-local z on decks / y on walls).
// Patterns use WORLD x so tiled SLOT_W segments never show a seam.
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

#include "res://assets/shaders/edo_common.gdshaderinc"

uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
uniform float anim_time = 0.0;

group_uniforms lane_metrics;
uniform float rise = 5.7;
uniform float walk_z = 1.95;
uniform vec2 pad_half = vec2(1.78, 1.22);

group_uniforms backdrop_light;
uniform vec3 key_dir_dusk = vec3(0.5, 0.74, 0.52);
uniform vec3 key_dir_midnight = vec3(0.46, 0.78, 0.5);
uniform vec3 ambient_dusk = vec3(0.44, 0.4, 0.62);
uniform vec3 ambient_midnight = vec3(0.34, 0.32, 0.58);
uniform vec3 key_dusk = vec3(0.3, 0.29, 0.42);
uniform vec3 key_midnight = vec3(0.2, 0.21, 0.38);
uniform vec3 shadow_tint_dusk = vec3(0.84, 0.8, 1.0);
uniform vec3 shadow_tint_midnight = vec3(0.78, 0.76, 1.0);
uniform vec3 moss_tint = vec3(0.6, 0.78, 0.74);

group_uniforms stall_spill;
// One entry per placed stall: xyz = slot origin (lane deck, slot centre), w = light strength
// (0 = dark but present -> footprint contact shade only; y < -500 = no stall).
uniform vec4 pools[24];
uniform vec3 pool_cols[24];
uniform vec2 pool_radius = vec2(2.2, 1.55);
uniform float pool_front = 1.0;
// Gate lanterns: xyz world position, w strength.
uniform vec4 gate_lights[6];
uniform vec3 gate_cols[6];
// Spirit contact shadows: xyz world foot point, w radius (0 = off).
uniform vec4 shadows[16];

group_uniforms interaction;
// Hovered empty pad: xyz = pad centre (world), w = highlight 0..1.
uniform vec4 hover_pad = vec4(0.0, -1000.0, 0.0, 0.0);
uniform float niche_glow = 1.0;

group_uniforms mist;
// Locked lanes (behind mist_z, or above mist_y: their gates overhang the wall line) and the
// street beyond the gates fade into violet mist.
uniform float mist_z = -1000.0;
uniform float mist_y = 1000.0;
uniform float mist_amount = 0.0;
uniform float board_half_w = 14.5;
uniform float edge_haze = 0.55;
uniform vec3 mist_dusk = vec3(0.165, 0.13, 0.25);
uniform vec3 mist_midnight = vec3(0.1, 0.085, 0.2);
group_uniforms;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_world_nrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
}

vec3 mb3(vec3 a, vec3 b) {
	return mix(a, b, midnight_blend);
}

float sd_box2(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Running-bond stones: returns (signed edge distance, cell hash, edge tilt x, edge tilt y).
vec4 stones(vec2 m, vec2 cs, float jx, float jy, float jitter) {
	vec2 g = m / cs;
	float row = floor(g.y);
	g.x += mod(row, 2.0) * 0.5 + (edo_h21(vec2(row, 3.1)) - 0.5) * jitter;
	vec2 cell = floor(g);
	float r1 = edo_h21(cell);
	vec2 f = (fract(g) - 0.5) * cs;
	vec2 hb = cs * 0.5 - vec2(jx, jy);
	float rad = min(hb.x, hb.y) * 0.45;
	float d = sd_box2(f, hb - rad) - rad;
	vec2 q = abs(f) - (hb - rad);
	vec2 gdir = (q.x > q.y) ? vec2(sign(f.x), 0.0) : vec2(0.0, sign(f.y));
	return vec4(d, r1, gdir);
}

// Ashlar courses with per-course block lengths (wall faces, embankment).
vec3 ashlar(vec2 m, float course, float len_lo, float len_hi) {
	float row = floor(m.y / course);
	float len = mix(len_lo, len_hi, edo_h21(vec2(row, 7.7)));
	float x = m.x / len + edo_h21(vec2(row, 1.3));
	float col_i = floor(x);
	vec2 f = vec2((fract(x) - 0.5) * len, (fract(m.y / course) - 0.5) * course);
	vec2 hb = vec2(len, course) * 0.5 - 0.016;
	float d = sd_box2(f, hb - 0.03) - 0.03;
	return vec3(d, edo_h21(vec2(col_i, row)), f.y / course + 0.5);
}

void fragment() {
	vec3 N = normalize(v_world_nrm);
	vec3 P = v_world_pos;
	vec3 V = normalize(CAMERA_POSITION_WORLD - P);
	vec3 key_dir = normalize(mb3(normalize(key_dir_dusk), normalize(key_dir_midnight)));
	vec3 ambient = mb3(ambient_dusk, ambient_midnight);
	vec3 key_col = mb3(key_dusk, key_midnight);
	vec3 shadow_tint = mb3(shadow_tint_dusk, shadow_tint_midnight);
	vec3 base = COLOR.rgb;
	float emis = COLOR.a;
	float code = floor(UV2.x + 0.5);
	float n_a = edo_vnoise3(P * 1.7 + 3.1);
	float n_b = edo_vnoise3(P * 5.3 + 1.7);
	vec3 ns = N;
	float relief = 1.0;
	float top_face = smoothstep(0.6, 0.9, N.y);

	if (code == 1.0) {
		// cobble deck: running-bond setts, larger smoother flags along the spirit walkway
		vec2 m = vec2(P.x, UV.y);
		float walk = 1.0 - smoothstep(0.55, 0.68, abs(UV.y - walk_z));
		vec4 s = walk > 0.5 ? stones(m + vec2(0.0, 0.31), vec2(0.62, 0.42), 0.022, 0.02, 0.6)
				: stones(m, vec2(0.36, 0.27), 0.026, 0.024, 0.35);
		float aa = fwidth(s.x) + 1e-4;
		float in_stone = 1.0 - smoothstep(-aa, aa, s.x);
		float tilt = 1.0 - clamp(-s.x / 0.07, 0.0, 1.0);
		ns = normalize(vec3(s.z * tilt * 0.8, 1.0, s.w * tilt * 0.8));
		base *= 0.9 + 0.2 * s.y + 0.06 * walk;
		base = mix(base, base * vec3(1.06, 0.95, 1.05), step(0.84, s.y) * 0.5);
		relief = mix(0.74, 1.0, in_stone);
	} else if (code == 2.0 || code == 8.0) {
		// ashlar retaining wall / riverside embankment: low-contrast seams, moss, rain stains
		bool embank = code == 8.0;
		vec2 m = vec2(P.x + P.z * 0.3, P.y);
		vec3 a = embank ? ashlar(m, 0.52, 0.9, 1.7) : ashlar(m, 0.44, 0.75, 1.35);
		float aa = fwidth(a.x) + 1e-4;
		float in_stone = 1.0 - smoothstep(-aa, aa, a.x);
		base *= 0.92 + 0.14 * a.y;
		// a soft lit top bevel on every block (toon step), no hard outline
		float bevel = edo_band(a.z, 0.8) * in_stone;
		relief = mix(0.8, 1.0, in_stone) * (1.0 + 0.07 * bevel);
		float y_wall = embank ? 1.0 : fract(P.y / rise + 1e-4);
		if (!embank) {
			// terrace depth: darker toward the deck behind the stalls, a soft shadow band
			// under the cap ledge, a little cool sky fill on the upper courses
			relief *= mix(0.7, 1.0, smoothstep(0.0, 0.6, y_wall));
			relief *= 1.0 - 0.22 * smoothstep(0.86, 0.93, y_wall);
			relief *= 1.0 + 0.06 * smoothstep(0.5, 0.85, y_wall);
		}
		float streak = edo_vnoise3(vec3(P.x * 2.6, P.y * 0.35, P.z));
		relief *= 1.0 - 0.07 * smoothstep(0.55, 0.85, streak) * smoothstep(0.35, 0.9, y_wall);
		float moss_n = edo_vnoise3(vec3(P.x * 1.4, P.y * 2.4, P.z * 1.4)) * 0.7 + n_b * 0.3;
		float moss = smoothstep(0.52, 0.72, moss_n) * (smoothstep(0.7, 0.93, y_wall) + smoothstep(0.18, 0.02, y_wall));
		if (embank) {
			moss = smoothstep(0.5, 0.7, moss_n) * 0.8;
			base *= 0.8 + 0.2 * smoothstep(-1.4, -0.4, P.y);
		}
		base = mix(base, base * moss_tint, clamp(moss, 0.0, 1.0) * 0.55);
	} else if (code == 3.0 || code == 4.0) {
		// dressed stone (caps, curbs, frames, footings) and the smooth inlaid pad slab
		base *= 0.94 + 0.12 * n_a;
	}

	// muted cool key: one soft cel step, narrow value range
	float ndl = dot(ns, key_dir) + (n_a - 0.5) * 0.06;
	float lit = edo_band(ndl, 0.05);
	vec3 col = base * (ambient * shadow_tint + key_col * (0.45 + 0.55 * lit)) * relief;
	col *= 1.0 + (n_a * 0.55 + n_b * 0.45 - 0.5) * 0.08 * (1.0 - lit);
	col *= 1.0 - 0.22 * smoothstep(0.05, -0.9, N.y);

	// warm stall spill: deck pools in front of each stall + a soft wash up the wall behind
	vec3 warm = vec3(0.0);
	float foot = 0.0;
	for (int i = 0; i < 24; i++) {
		vec4 L = pools[i];
		if (L.y < -500.0) {
			continue;
		}
		vec3 d = P - L.xyz;
		float on_deck = top_face * (1.0 - smoothstep(0.12, 0.3, abs(d.y)));
		vec2 q = vec2(d.x / pool_radius.x, (d.z - pool_front) / pool_radius.y);
		float f = clamp(1.0 - length(q), 0.0, 1.0);
		float pool = (f * f * 0.55 + edo_band(f, 0.22) * 0.22 + edo_band(f, 0.5) * 0.16) * on_deck;
		float wall = (1.0 - smoothstep(0.0, 0.5, abs(d.z + 1.75))) * smoothstep(0.3, 0.9, N.z);
		float wf = clamp(1.0 - length(vec2(d.x / 3.4, (d.y - 1.4) / 3.4)), 0.0, 1.0);
		pool += wf * wf * 0.45 * wall;
		warm += pool_cols[i] * pool * L.w;
		float r = sd_box2(vec2(d.x, d.z + 0.06), vec2(1.62, 1.16));
		foot = max(foot, (1.0 - smoothstep(0.0, 0.42, r)) * step(0.0, r) * on_deck);
	}
	for (int i = 0; i < 6; i++) {
		vec4 G = gate_lights[i];
		if (G.w <= 0.0) {
			continue;
		}
		vec3 d = P - G.xyz;
		float f = clamp(1.0 - length(d * vec3(1.0, 0.7, 1.0)) / 2.3, 0.0, 1.0);
		warm += gate_cols[i] * (f * f * 0.5 + edo_band(f, 0.35) * 0.15) * G.w;
	}
	col += (base * 1.9 + 0.08) * warm;
	col *= 1.0 - 0.38 * foot;

	// spirit contact shadows
	float sh = 0.0;
	for (int i = 0; i < 16; i++) {
		vec4 S = shadows[i];
		if (S.w <= 0.0) {
			continue;
		}
		vec3 d = P - S.xyz;
		float g = (1.0 - smoothstep(0.2, 1.0, length(vec2(d.x, d.z * 1.25)) / S.w)) * (1.0 - smoothstep(0.1, 0.3, abs(d.y)));
		sh = max(sh, g * 0.42);
	}
	col *= 1.0 - sh * top_face;

	// hovered pad (only the pad under the cursor; inlays light up, the slab warms softly)
	vec3 hp = P - hover_pad.xyz;
	float in_pad = (1.0 - smoothstep(-0.02, 0.06, sd_box2(hp.xz, pad_half))) * (1.0 - step(0.3, abs(hp.y)));
	float hov = hover_pad.w * in_pad;

	if (code == 5.0) {
		// warm corner inlays: subtle at rest, glowing gently on hover / drag
		float face = clamp(dot(N, V), 0.0, 1.0);
		vec3 e = base * (0.7 + 0.3 * face);
		col = mix(col, e, clamp(emis + hov * 0.75, 0.0, 1.0));
		col += vec3(1.0, 0.72, 0.4) * hov * 0.22;
	} else if (code == 4.0 || code == 3.0) {
		// soft warm wash over the slab + a glowing inner rim (lantern light, not a neon grid)
		float rim = 1.0 - smoothstep(0.0, 0.3, abs(sd_box2(hp.xz, pad_half - 0.16)));
		float pulse = 0.85 + 0.15 * sin(anim_time * 2.6);
		col += vec3(1.0, 0.66, 0.36) * hov * (0.1 * step(3.5, code) + 0.22 * rim) * pulse;
	} else if (code == 6.0) {
		// lantern paper (gate chochin) / niche toro window
		float face = clamp(dot(N, V), 0.0, 1.0);
		float k = emis > 0.6 ? 1.0 : niche_glow;
		vec3 e = base * (0.78 + 0.3 * face);
		col = mix(col, e, clamp(emis * k, 0.0, 1.0));
	} else if (code == 7.0) {
		col = base * (0.8 + 0.4 * smoothstep(-0.4, 0.4, P.y - floor(P.y / rise) * rise - (rise - 1.6)));
		col += vec3(1.0, 0.62, 0.32) * 0.035 * niche_glow;
	} else if (code == 0.0) {
		col = mix(col, base, emis);
	}

	// locked lanes + the street beyond the gates dissolve into violet mist
	vec3 mist_col = mb3(mist_dusk, mist_midnight);
	float mist = max(smoothstep(mist_z, mist_z - 1.4, P.z), smoothstep(mist_y, mist_y + 0.6, P.y)) * mist_amount;
	mist = max(mist, smoothstep(board_half_w + 1.5, board_half_w + 10.0, abs(P.x)) * edge_haze);
	col = mix(col, mist_col, clamp(mist, 0.0, 0.92));
	ALBEDO = edo_to_output(col);
}
