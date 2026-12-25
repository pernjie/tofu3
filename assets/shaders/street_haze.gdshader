// Atmospheric haze behind Lane 3: layered misty rooftop / hillside silhouettes.
//
// Foreground / background separation rule 4 (docs/art-direction.md). Shades the
// street_skyline.glb cards (COLOR.r = layer depth, 0 near .. 1 far): soft dark-violet
// silhouettes that lift into hazy plum with depth and toward their feet (mist rising from
// the town below), plus a few faint, out-of-focus warm bokeh dots on the middle layers.
// Low contrast throughout, so Lane 3's T3 roofs silhouette cleanly against it. No outline.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

#include "res://assets/shaders/edo_common.gdshaderinc"

uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
uniform float anim_time = 0.0;
uniform vec3 near_dusk = vec3(0.115, 0.088, 0.2);
uniform vec3 near_midnight = vec3(0.07, 0.055, 0.155);
uniform vec3 far_dusk = vec3(0.27, 0.19, 0.36);
uniform vec3 far_midnight = vec3(0.15, 0.11, 0.27);
uniform vec3 mist_dusk = vec3(0.3, 0.22, 0.38);
uniform vec3 mist_midnight = vec3(0.17, 0.13, 0.3);
uniform float bokeh_strength = 1.0;
// Global dim for locked-lane views (keeps the backdrop quiet when the camera is close).
uniform float dim = 1.0;

varying vec3 v_obj;

void vertex() {
	v_obj = VERTEX;
}

void fragment() {
	float t = clamp(COLOR.r, 0.0, 1.0);
	float m = midnight_blend;
	vec3 col = mix(mix(near_dusk, near_midnight, m), mix(far_dusk, far_midnight, m), t * t * 0.85 + t * 0.15);
	// mist pooling toward the feet of every layer, stronger on the far ones
	float mist = smoothstep(8.0 + 6.0 * t, -10.0, v_obj.y) * (0.35 + 0.4 * t);
	col = mix(col, mix(mist_dusk, mist_midnight, m), mist);
	col *= 1.0 + (edo_vnoise3(v_obj * vec3(0.12, 0.2, 0.12)) - 0.5) * 0.08;

	// faint out-of-focus warm lantern bokeh on the town / temple layers
	float layer_w = smoothstep(0.15, 0.3, t) * (1.0 - smoothstep(0.75, 0.9, t));
	if (layer_w > 0.0) {
		vec2 cs = vec2(2.3, 1.7);
		vec2 g = v_obj.xy / cs;
		vec2 cell = floor(g);
		float h = edo_h21(cell + t * 17.0);
		if (h < 0.16 && v_obj.y > -3.0) {
			vec2 c = (vec2(edo_h21(cell + 3.7), edo_h21(cell + 9.1)) * 0.6 + 0.2);
			vec2 d = (fract(g) - c) * cs;
			float r = 0.2 + 0.22 * edo_h21(cell + 5.3);
			float dd = length(d);
			float flick = 0.85 + 0.15 * sin(anim_time * (0.9 + h * 4.0) + h * 30.0);
			float disc = (1.0 - smoothstep(r * 0.55, r, dd)) * 0.55 + exp(-dd * dd / (r * r * 2.5)) * 0.25;
			vec3 warm = mix(vec3(1.0, 0.62, 0.32), vec3(1.0, 0.5, 0.42), edo_h21(cell + 1.1));
			col += warm * disc * flick * layer_w * 0.32 * bokeh_strength * mix(1.0, 1.15, m);
		}
	}
	ALBEDO = edo_to_output(col * dim);
}
