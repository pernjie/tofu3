// Edo Night-Market sumi-ink outline (pass 2, use as next_pass of edo_toon.gdshader).
//
// Inverted hull (cull_front, unshaded) with a coloured, variable-weight brush line ported
// from the locked studies (outlineVS/stallInkVS in tofu-stall-study/src/02_shaders.js):
//   · rich dark plum sumi (#1e1634 spirits / #1c1428 stalls), NEVER pure black, heavy along
//     undersides and shadow sides; a fine warm-indigo / slate hairline (#524a82 / #6a5a72)
//     on lit crowns and top ridges; slow stable brush-pressure swells
//   · view-distance aware, sized in screen pixels: the authored base weight outline_px is
//     capped by outline_max (world units, so beyond depth ~28 for stalls / ~14 for spirits,
//     i.e. at Game View, the ink thins with the object instead of swamping small props);
//     the brush-weighted width is then clamped to [outline_min_px, outline_max_px] pixels,
//     so lit crowns never break into dotted sub-pixel fragments and shadow sides never turn
//     into heavy bands, from Front Compare to 2.5D Game View
//   · resolution independent: outline_px / outline_max_px are authored at reference_height
//     (720p) and scaled with the viewport height, so the ink holds the same visual weight at
//     720p / 1080p / 1440p / 4K (canvas_items stretch renders 3D at native resolution);
//     outline_min_px is in real screen pixels (the anti-dotting floor)
//   · per-vertex ink weight in UV2.y (0 = no ink: arm roots, emblems, pip lenses)
//   · spirit body: same cloak deformation as pass 1, and the hull sinks (depth only) under
//     the arm roots so the arms never show seam rings
//   · Midnight parade beast (beast_paper.gdshader's next_pass): the same spirit ink, bent by the
//     beast's walk (beast_walk.gdshaderinc); the ink weight there is COLOR.a (eyes, catchlights
//     and nose carry none), since a beast's UV2 drives its tails
shader_type spatial;
render_mode unshaded, cull_front, depth_draw_opaque, skip_vertex_transform;

#include "res://assets/shaders/edo_common.gdshaderinc"
#include "res://assets/shaders/beast_walk.gdshaderinc"

// 0 = stall / prop / street · 1 = spirit body · 2 = spirit arm · 3 = parade beast
uniform int outline_mode : hint_range(0, 3) = 0;
uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
uniform float anim_time = 0.0;
// Authored base weight in pixels at 720p-equivalent, and the world-space cap on that base
// (bites once outline_px would be wider than outline_max at that depth: Game View and beyond).
uniform float outline_px = 2.3;
uniform float outline_max = 0.032;
// Final brush-weighted width: floor in real screen pixels (no sub-pixel, dotted hull lines;
// vertices with UV2.y = 0 stay ink-free) and ceiling in 720p-equivalent pixels.
uniform float outline_min_px = 1.25;
uniform float outline_max_px = 3.0;
// outline_px / outline_max_px are in pixels at this viewport height; 0 viewport_scaling =
// fixed pixel width.
uniform float reference_height = 720.0;
uniform float viewport_scaling : hint_range(0.0, 1.0) = 1.0;
uniform vec3 key_dir_dusk = vec3(0.5, 0.74, 0.52);
uniform vec3 key_dir_midnight = vec3(0.46, 0.78, 0.5);
uniform vec3 ink_dark_dusk = vec3(0.110, 0.078, 0.157);
uniform vec3 ink_dark_midnight = vec3(0.090, 0.067, 0.165);
uniform vec3 ink_light_dusk = vec3(0.416, 0.353, 0.447);
uniform vec3 ink_light_midnight = vec3(0.369, 0.322, 0.502);

group_uniforms spirit_rig;
uniform float rig_scale = 0.66;
uniform float rig_origin_y = -1.3357;
uniform vec4 hem = vec4(0.036, 0.036, 1.0, 1.0);
uniform vec3 trail = vec3(0.0, 0.02, -0.03);
uniform float phase = 0.0;
// Spirit critters: the wisp wave (edo_wisp_wave); 0 for guests.
uniform float wisp_wave = 0.0;
uniform float wisp_rate = 1.0;
// Arm hinge axes in body-local units (origin at the buried root, direction along the arm).
uniform vec3 arm_o0 = vec3(0.5, -0.5, 0.06);
uniform vec3 arm_d0 = vec3(1.0, 0.0, 0.0);
uniform vec3 arm_o1 = vec3(-0.5, -0.5, 0.06);
uniform vec3 arm_d1 = vec3(-1.0, 0.0, 0.0);
group_uniforms;

varying float v_ink_dark;
// A beast's soft cloud (beast_cloud) gets a thinner, pale blue-grey line.
varying float v_cloud;

float arm_cover(vec3 p, vec3 o, vec3 d) {
	vec3 r = p - o;
	float a = dot(r, d);
	float rad = length(r - d * a);
	float root = step(-0.05, a) * (1.0 - smoothstep(0.30, 0.40, a));
	return 1.0 - (1.0 - smoothstep(0.11, 0.19, rad)) * root;
}

void vertex() {
	float ink_weight = UV2.y;
	v_cloud = 0.0;
	if (outline_mode == 3) {
		v_cloud = beast_cloud(UV, UV2);
		ink_weight = step(0.75, COLOR.a) * (1.0 - 0.45 * v_cloud);
		beast_walk(VERTEX, NORMAL, UV, UV2);
	}
	vec3 p = VERTEX;
	vec3 brush_p = VERTEX;
	vec3 pb = VERTEX;
	if (outline_mode == 1) {
		pb = VERTEX / rig_scale + vec3(0.0, rig_origin_y, 0.0);
		vec3 pd = edo_form_deform(pb, UV2.x, UV.y, atan(pb.x, pb.z), anim_time, hem, trail, phase);
		pd = edo_wisp_wave(pd, UV2.x, UV.y, anim_time + phase, wisp_wave, wisp_rate);
		p = (pd - vec3(0.0, rig_origin_y, 0.0)) * rig_scale;
		brush_p = pb;
	} else if (outline_mode == 2) {
		brush_p = VERTEX / rig_scale;
	}
	vec3 wp = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	vec3 n = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	if (outline_mode == 0) {
		brush_p = wp;
	}
	vec4 vp = VIEW_MATRIX * vec4(wp, 1.0);
	float depth = max(-vp.z, 0.1);
	// World size of one screen pixel at this depth. abs(): the Compatibility renderer flips Y
	// in the projection when rendering to a target.
	float px_world = 2.0 / (abs(PROJECTION_MATRIX[1][1]) * VIEWPORT_SIZE.y) * depth;
	float px_scale = mix(1.0, clamp(VIEWPORT_SIZE.y / reference_height, 0.5, 4.0), viewport_scaling);
	vec3 key_dir = normalize(mix(normalize(key_dir_dusk), normalize(key_dir_midnight), midnight_blend));
	float ndl = dot(n, key_dir);
	float w;
	if (outline_mode == 0) {
		// stalls: heavy under eaves/bases & shadow side, fine hairline on lit top ridges
		float shade = smoothstep(0.4, -0.5, ndl);
		float under = smoothstep(0.1, -0.85, n.y);
		float top = smoothstep(0.35, 0.95, n.y) * smoothstep(0.0, 0.6, ndl);
		float brush = 1.0 + 0.16 * sin(dot(brush_p, vec3(4.3, 6.1, 3.7)) + 0.4)
				+ 0.08 * sin(dot(brush_p, vec3(-11.3, 9.7, 7.9)));
		w = (0.5 + 0.95 * shade + 0.8 * under - 0.28 * top) * brush;
		w = max(w, 0.42 + 0.25 * smoothstep(10.0, 21.0, depth));
		v_ink_dark = clamp(0.18 + 0.9 * shade + 0.85 * under - 0.4 * top, 0.0, 1.0);
	} else {
		// spirits: rich & heavy along the underside and shadow side, hairline on the lit crown
		float shade = smoothstep(0.45, -0.55, ndl);
		float under = smoothstep(0.15, -0.85, n.y);
		float crown = smoothstep(0.3, 0.95, n.y) * smoothstep(0.05, 0.7, ndl);
		float brush = 1.0 + (0.2 * sin(dot(brush_p, vec3(5.3, 7.9, 4.1)) + 0.6)
				+ 0.1 * sin(dot(brush_p, vec3(-13.7, 11.9, 9.1)) + 2.1)) * (1.0 - 0.7 * crown);
		w = (0.42 + 1.15 * shade + 0.85 * under - 0.22 * crown) * brush;
		w = max(w, 0.3 + 0.3 * smoothstep(9.0, 18.0, depth));
		v_ink_dark = clamp(0.15 + 0.95 * shade + 0.8 * under - 0.3 * crown, 0.0, 1.0);
	}
	// Everything in screen pixels: base weight (world-capped), brush weight, pixel clamp.
	float base_px = min(outline_px * px_scale, outline_max / px_world);
	float line_px = clamp(base_px * w, outline_min_px, outline_max_px * px_scale);
	float thick = line_px * px_world * ink_weight;
	wp += n * thick;
	vp = VIEW_MATRIX * vec4(wp, 1.0);
	// Push the hull 0.3% of its depth away from the camera so it never z-fights the surface
	// it outlines. (0.1-0.2% restores a few more lines on tiny parts but lets the hull speckle
	// through closely stacked faces such as the theatre roof's corrugated side wings.)
	vp.z -= 0.003 * depth;
	// a cloud's hull sits further back, so it shows only round the outside, never as specks where
	// one billow meets the next
	vp.z -= 0.02 * v_cloud * depth;
	vec4 clip = PROJECTION_MATRIX * vp;
	if (outline_mode == 1) {
		// Under an arm root the hull would dither through the arm: sink only its depth.
		float sink = 1.0 - arm_cover(pb, arm_o0, arm_d0) * arm_cover(pb, arm_o1, arm_d1);
		if (sink > 0.0) {
			vec4 cs = PROJECTION_MATRIX * (vp - vec4(0.0, 0.0, 0.25 * sink, 0.0));
			clip.z = cs.z / cs.w * clip.w;
		}
	}
	VERTEX = vp.xyz;
	POSITION = clip;
}

void fragment() {
	vec3 light = mix(ink_light_dusk, ink_light_midnight, midnight_blend);
	vec3 dark = mix(ink_dark_dusk, ink_dark_midnight, midnight_blend);
	vec3 ink = mix(light, dark, smoothstep(0.0, 1.0, v_ink_dark));
	ALBEDO = edo_to_output(mix(ink, vec3(0.44, 0.48, 0.62), v_cloud));
}
