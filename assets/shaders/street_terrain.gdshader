// Terraced street backdrop: two-zone lane decks (dark terrace strip + lighter cobble
// walkway + curb), ashlar retaining walls with moss / timber brackets / culverts, slot pads,
// the snake-route pieces (river dock + archway, stone stairs, moon gate) and side props.
//
// The non-interactable half of the foreground / background separation rules
// (docs/art-direction.md): NO inverted-hull outline pass is ever attached to this shader,
// joints are faint low-contrast indigo seams, and every stone, timber and foliage colour
// stays in a narrow, desaturated cool indigo / plum value band. The only warm light on the
// terrain is spill and small route accents: the stalls' amber pools, the route lanterns,
// the moon-gate glow, the brazier embers and the slot pads' corner inlays (which brighten
// under the hovered pad). Locked lanes and the street beyond the route pieces fade into a
// soft violet mist.
//
// The warm stall / route light is real Godot lights (src/street3d/street_lights.gd) turned into
// banded toon pools by light(); the cool moonlit stone stays in fragment() as EMISSION.
//
// Mesh channels (tools/blender/edo_street_kit.py): COLOR = rgb + emissive, UV2.x = street
// material code, UV = metres (x = lane-local x, y = lane-local z on decks / y on walls).
// Patterns use WORLD x so tiled SLOT_W segments never show a seam.
shader_type spatial;
render_mode cull_back, depth_draw_opaque, ambient_light_disabled;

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
uniform float river_y = -1.55;
// Moon-gate glow membrane: warm gold rim -> pale jade heart.
uniform vec3 glow_rim = vec3(0.98, 0.8, 0.52);
uniform vec3 glow_core = vec3(0.74, 0.92, 0.84);
uniform vec3 glow_mist = vec3(0.56, 0.58, 0.7);

group_uniforms stall_spill;
// One entry per placed stall: xyz = slot origin (lane deck, slot centre) for its footprint
// contact shade (y < -500 = no stall). The warm spill itself is real lights.
uniform vec4 pools[24];
// Real Godot lights on the stone (warm pools).
uniform float light_gain = 1.0;
// HDR lift on the route's chochin paper so it crosses the glow threshold.
uniform float emissive_hdr = 1.0;
// Spirit contact shadows: xyz world foot point, w radius (0 = off).
uniform vec4 shadows[16];

group_uniforms interaction;
// Hovered empty pad: xyz = pad centre (world), w = highlight 0..1.
uniform vec4 hover_pad = vec4(0.0, -1000.0, 0.0, 0.0);
uniform float niche_glow = 1.0;

group_uniforms mist;
// Locked lanes (behind mist_z, or above mist_y behind mist_lip_z: their walkway lip overhangs
// the wall line) and the street beyond the route pieces fade into violet mist.
uniform float mist_z = -1000.0;
uniform float mist_lip_z = -1000.0;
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
		// front pedestrian walkway: rounded, slightly warmer slate-indigo cobbles / flags
		vec2 m = vec2(P.x, UV.y);
		vec4 s = stones(m + vec2(0.0, 0.17), vec2(0.46, 0.34), 0.024, 0.022, 0.7);
		float aa = fwidth(s.x) + 1e-4;
		float in_stone = 1.0 - smoothstep(-aa, aa, s.x);
		float tilt = 1.0 - clamp(-s.x / 0.09, 0.0, 1.0);
		ns = normalize(vec3(s.z * tilt * 0.9, 1.0, s.w * tilt * 0.9));
		base *= 0.92 + 0.16 * s.y;
		base = mix(base, base * vec3(1.08, 0.97, 1.0), step(0.78, s.y) * 0.45);
		// a gentle worn path down the middle where the spirits glide
		base *= 1.0 + 0.05 * (1.0 - smoothstep(0.1, 0.5, abs(UV.y - walk_z)));
		relief = mix(0.8, 1.0, in_stone);
	} else if (code == 10.0) {
		// raised terrace strip: large, dark, quietly jointed stone slabs under the stalls
		vec2 m = vec2(P.x, UV.y);
		vec4 s = stones(m + vec2(0.13, 0.0), vec2(1.05, 0.78), 0.016, 0.016, 0.5);
		float aa = fwidth(s.x) + 1e-4;
		float in_stone = 1.0 - smoothstep(-aa, aa, s.x);
		base *= 0.93 + 0.1 * s.y;
		relief = mix(0.84, 1.0, in_stone);
	} else if (code == 14.0) {
		// low curb edging: long kerb blocks with faint joints, a slightly lighter lit top
		float len = 1.15;
		float x = P.x / len + 0.37 * floor(P.z / 40.0);
		float joint = abs(fract(x) - 0.5) * len;
		float aa = fwidth(joint) + 1e-4;
		relief = mix(0.82, 1.0, 1.0 - smoothstep(0.5 * len - 0.025 - aa, 0.5 * len - 0.025, joint));
		base *= 0.95 + 0.1 * edo_h21(vec2(floor(x), 2.0)) + 0.06 * top_face;
	} else if (code == 11.0) {
		// night-moss / ivy: soft leafy clumps, darker in the folds, never bright
		float leaf = edo_vnoise3(P * vec3(9.0, 11.0, 9.0)) * 0.6 + edo_vnoise3(P * 3.1) * 0.4;
		base *= 0.78 + 0.34 * leaf;
		relief = 0.9 + 0.12 * smoothstep(0.45, 0.75, leaf);
	} else if (code == 12.0 || code == 16.0) {
		// dark timber (brackets, handrails, archway, dock): soft grain; pilings darken where wet
		float grain = edo_vnoise3(vec3(P.x * 2.0, P.y * 13.0, P.z * 2.0)) * 0.5
				+ edo_vnoise3(vec3(P.x * 11.0, P.y * 1.5, P.z * 11.0)) * 0.5;
		base *= 0.88 + 0.2 * grain;
		if (code == 16.0) {
			base *= mix(0.62, 1.0, smoothstep(river_y - 0.1, river_y + 0.5, P.y));
			base = mix(base, base * moss_tint, smoothstep(river_y + 0.35, river_y, P.y) * 0.5);
		}
	} else if (code == 15.0) {
		// silhouette foliage (bamboo, pines, sampan matting): clumpy, cool, a faint moonlit crown
		float clump = edo_vnoise3(P * 4.3) * 0.65 + edo_vnoise3(P * 13.0) * 0.35;
		base *= 0.8 + 0.3 * clump;
		relief = 0.92 + 0.16 * smoothstep(0.3, 0.9, N.y) * clump;
	} else if (code == 17.0) {
		// tiled roofs (archway, moon-gate coping, townhouses): soft tile channels down the slope
		float ch = abs(fract(P.x / 0.16) - 0.5) * 2.0;
		base *= 0.86 + 0.2 * smoothstep(0.15, 0.75, 1.0 - ch);
		relief = 0.95 + 0.08 * edo_vnoise3(P * 3.0);
	} else if (code == 2.0 || code == 8.0) {
		// ashlar retaining wall / riverside embankment: low-contrast seams, moss, rain stains
		bool embank = code == 8.0;
		vec2 m = vec2(P.x + P.z * 0.3, P.y);
		vec3 a = embank ? ashlar(m, 0.52, 0.9, 1.7) : ashlar(m, 0.44, 0.75, 1.35);
		float aa = fwidth(a.x) + 1e-4;
		float in_stone = 1.0 - smoothstep(-aa, aa, a.x);
		base *= 0.92 + 0.14 * a.y;
		// varied masonry relief: a few proud, rough-faced blocks catch a brighter top bevel and
		// cast a soft shadow lip; the rest stay flush (toon steps, no hard outline)
		float proud = step(0.72, edo_h21(vec2(a.y * 91.7, floor(m.y / 0.44)))) * (embank ? 0.0 : 1.0);
		float bevel = edo_band(a.z, 0.8 - 0.08 * proud) * in_stone;
		float lip = (1.0 - smoothstep(0.0, 0.16, a.z)) * in_stone * proud;
		relief = mix(0.8, 1.0, in_stone) * (1.0 + (0.07 + 0.08 * proud) * bevel) * (1.0 - 0.12 * lip);
		relief *= 1.0 + proud * (edo_vnoise3(P * 6.0) - 0.5) * 0.1;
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

	// stall footprint contact shade (the warm spill is real lights, see light())
	float foot = 0.0;
	for (int i = 0; i < 24; i++) {
		vec4 L = pools[i];
		if (L.y < -500.0) {
			continue;
		}
		vec3 d = P - L.xyz;
		float on_deck = top_face * (1.0 - smoothstep(0.12, 0.3, abs(d.y)));
		float r = sd_box2(vec2(d.x, d.z + 0.06), vec2(1.62, 1.16));
		foot = max(foot, (1.0 - smoothstep(0.0, 0.42, r)) * step(0.0, r) * on_deck);
	}
	col *= 1.0 - 0.38 * foot;
	vec3 surf = (base * 1.9 + 0.08) * relief;
	float recv = 1.0 - 0.38 * foot;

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
	recv *= 1.0 - sh * top_face;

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
		recv *= 1.0 - clamp(emis + hov * 0.75, 0.0, 1.0);
	} else if (code == 4.0 || code == 3.0) {
		// soft warm wash over the slab + a glowing inner rim (lantern light, not a neon grid)
		float rim = 1.0 - smoothstep(0.0, 0.3, abs(sd_box2(hp.xz, pad_half - 0.16)));
		float pulse = 0.85 + 0.15 * sin(anim_time * 2.6);
		col += vec3(1.0, 0.66, 0.36) * hov * (0.1 * step(3.5, code) + 0.22 * rim) * pulse;
	} else if (code == 6.0) {
		// lantern paper (gate chochin) / niche toro window
		float face = clamp(dot(N, V), 0.0, 1.0);
		float k = emis > 0.6 ? 1.0 : niche_glow;
		vec3 e = base * (0.78 + 0.3 * face) * mix(1.0, emissive_hdr, step(0.6, emis));
		col = mix(col, e, clamp(emis * k, 0.0, 1.0));
		recv *= 1.0 - clamp(emis * k, 0.0, 1.0);
	} else if (code == 7.0) {
		col = base * (0.8 + 0.4 * smoothstep(-0.4, 0.4, P.y - floor(P.y / rise) * rise - (rise - 1.6)));
		col += vec3(1.0, 0.62, 0.32) * 0.035 * niche_glow;
	} else if (code == 13.0) {
		// moon-gate mist membrane: slow swirling warm-gold / pale-jade glow (UV = disc coords)
		vec2 d = UV;
		float r = length(d);
		float ang = atan(d.y, d.x);
		float swirl = edo_vnoise3(vec3(cos(ang + anim_time * 0.12 + r * 2.4) * 1.7, sin(ang + anim_time * 0.12 + r * 2.4) * 1.7,
				r * 3.0 - anim_time * 0.18));
		float wisp = edo_vnoise3(vec3(d * 2.6 + vec2(0.0, -anim_time * 0.09), anim_time * 0.05));
		// pale-jade heart -> warm-gold ring, veiled by drifting violet mist so it stays a soft
		// spirit glow rather than a solid disc
		vec3 g = mix(glow_core, glow_rim, smoothstep(0.74, 1.02, r + (swirl - 0.5) * 0.2));
		float veil = smoothstep(0.4, 0.85, wisp) * (1.0 - smoothstep(0.75, 0.95, r));
		g = mix(g, glow_mist, 0.32 * veil);
		float lum = 0.58 + 0.14 * swirl + 0.08 * wisp + 0.16 * (1.0 - smoothstep(0.0, 0.7, r));
		col = g * lum * mix(1.0, 1.1, midnight_blend);
		recv = 0.0;
	} else if (code == 0.0) {
		col = mix(col, base, emis);
		recv *= 1.0 - emis;
	}

	// locked lanes + the street beyond the gates dissolve into violet mist
	vec3 mist_col = mb3(mist_dusk, mist_midnight);
	float lip_mist = smoothstep(mist_y, mist_y + 0.5, P.y) * (1.0 - step(mist_lip_z, P.z));
	float mist = max(smoothstep(mist_z, mist_z - 1.4, P.z), lip_mist) * mist_amount;
	mist = max(mist, smoothstep(board_half_w + 1.5, board_half_w + 10.0, abs(P.x)) * edge_haze);
	col = mix(col, mist_col, clamp(mist, 0.0, 0.92));
	recv *= 1.0 - clamp(mist, 0.0, 1.0);
	EMISSION = edo_to_output(col);
	ALBEDO = edo_albedo(surf) * recv;
	ROUGHNESS = 1.0;
}

// Real warm lights (street_lights.gd): banded pools that wrap a little past the terminator so
// a stall's glow washes the wall beside it and the walkway in front.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float wrap = smoothstep(-0.12, 0.04, ndl) * 0.8 + 0.2;
	// walls (and the stall fronts' backdrop) read the wash a little stronger than the deck, so
	// each stall's glow climbs the retaining wall beside it
	float wall = 1.0 + 0.7 * (1.0 - smoothstep(0.3, 0.7, abs(dot(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz))));
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * edo_pool(ATTENUATION) * wrap * wall * light_gain;
}
