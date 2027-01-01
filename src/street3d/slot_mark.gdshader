// A slot mark painted on a placement pad (StreetSlotMarks): the Night's spots, drawn on the
// terrace under the pad, so it shows on an empty pad and peeks out beside the stall built on it.
// One flat quad per mark, centred on the pad; lit like the street terrain (cool moonlit base in
// EMISSION, the real warm stall / route lights through light()), alpha-blended, never writes
// depth, so stalls and spirits in front hide it. Every edge is anti-aliased from its screen
// derivative (as slot_highlight.gdshader).
//   mode 0  gilt corners: a soft `accent` glow hugging the pad edge, thick `ink` L-brackets
//           just outside the pad's corners, each with a thin `accent` line inside it, and (coin)
//           an Edo mon coin inlaid at the pad centre
//   mode 1  soot: a ragged, mottled `ink` scorch over the pad that spills past its sides,
//           ringed by smudged `accent` ash
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, ambient_light_disabled, shadows_disabled;

#include "res://assets/shaders/edo_common.gdshaderinc"

uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
uniform float anim_time = 0.0;
uniform int mode = 0;
uniform vec3 ink : source_color = vec3(0.86, 0.3, 0.16);
uniform vec3 accent : source_color = vec3(0.96, 0.75, 0.36);
uniform bool coin = false;
// How much of the pigment shows its own colour rather than the moonlit one (lacquer and gilt
// read at night like the pads' warm corner inlays).
uniform float self_lit = 0.5;
uniform vec2 pad_half = vec2(1.74, 1.22);
// The quad's half-size: everything fades out just inside it, so no mark shows a cut edge.
uniform vec2 quad_half = vec2(2.19, 1.42);
// The street terrain's moonlight (street_terrain.gdshader: ambient * shadow_tint + key, lit top).
uniform vec3 moon_dusk = vec3(0.67, 0.61, 1.04);
uniform vec3 moon_midnight = vec3(0.47, 0.45, 0.96);

varying vec2 v_local;
varying vec3 v_world;

void vertex() {
	v_local = VERTEX.xz;
	v_world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float sd_box2(vec2 p, vec2 b) {
	vec2 d = abs(p) - b;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Stroke |x| <= half_w, never thinner than one screen pixel (slot_highlight.gdshader).
float aa_stroke(float x, float half_w, float fw) {
	float s = fw * 0.85;
	float hw = max(half_w, fw * 0.5);
	return (1.0 - smoothstep(hw - s, hw + s, abs(x))) * (half_w / hw);
}

// Inside x < 0, anti-aliased.
float aa_fill(float x, float fw) {
	return 1.0 - smoothstep(-fw * 0.85, fw * 0.85, x);
}

// Paints colour `c` at coverage `a` over `dst` (rgb, coverage).
vec4 over(vec4 dst, vec3 c, float a) {
	float na = a + dst.a * (1.0 - a);
	return vec4((c * a + dst.rgb * dst.a * (1.0 - a)) / max(na, 1e-4), na);
}

void fragment() {
	vec2 p = v_local;
	vec4 paint = vec4(accent, 0.0);
	float shine = 0.0;
	if (mode == 0) {
		// a soft gilt glow hugging the pad edge, so it shows round a stall's base too
		float dp = sd_box2(p, pad_half);
		float glow = (1.0 - smoothstep(0.0, 0.55, dp)) * smoothstep(-0.35, 0.0, dp);
		paint = over(paint, accent, glow * 0.4);
		shine = glow * 0.3;
		// L-brackets round a box larger than the pad, so their outer arms clear a stall
		vec2 h = pad_half + vec2(0.36, 0.12);
		float d = sd_box2(p, h);
		float fw = fwidth(d);
		vec2 c = abs(p) - (h - vec2(0.85, 0.6));
		vec2 fc = max(fwidth(c), vec2(1e-6)) * 0.85;
		float corner = smoothstep(-fc.x, fc.x, c.x) * smoothstep(-fc.y, fc.y, c.y);
		float gold = aa_stroke(d + 0.32, 0.03, fw) * corner;
		paint = over(paint, ink, aa_stroke(d + 0.12, 0.12, fw) * corner);
		if (coin) {
			// a mon coin: gold ring round a square hole, with a vermilion inner rim
			float r = length(p);
			float fr = fwidth(r);
			float hole = aa_fill(sd_box2(p, vec2(0.1)), fwidth(p.x) + fwidth(p.y));
			float rim = aa_stroke(r - 0.25, 0.02, fr);
			gold = max(gold, aa_fill(r - 0.34, fr) * (1.0 - hole) * (1.0 - rim));
			paint = over(paint, ink, rim);
		}
		paint = over(paint, accent, gold);
		// a slow glint runs across the gilt
		shine += gold * (0.5 + 0.5 * sin(anim_time * 1.3 - v_world.x * 0.9)) * 0.18;
	} else {
		// ragged, mottled soot in the middle, smudged pale ash round its edge
		vec2 q = p / (pad_half + vec2(0.6, 0.0));
		vec2 w = v_world.xz;
		float n = edo_vnoise3(vec3(w * 1.1, 0.5)) * 0.6 + edo_vnoise3(vec3(w * 3.4, 2.5)) * 0.4;
		float e = length(q) + (n - 0.5) * 0.5;
		float ring = smoothstep(0.5, 0.78, e) * (1.0 - smoothstep(0.92, 1.06, e));
		paint = over(paint, accent, ring * smoothstep(0.36, 0.58, edo_vnoise3(vec3(w * 4.5, 4.0))) * 0.9);
		float soot = (1.0 - smoothstep(0.28, 0.86, e)) * (0.55 + 0.3 * edo_vnoise3(vec3(w * 2.2, 6.0)));
		paint = over(paint, ink, soot);
	}
	vec3 pigment = paint.rgb;
	float a = paint.a * (1.0 - smoothstep(-0.22, 0.0, sd_box2(p, quad_half)));
	vec3 moon = mix(moon_dusk, moon_midnight, midnight_blend);
	vec3 col = pigment * mix(moon, vec3(1.0), self_lit) + accent * shine;
	EMISSION = edo_to_output(col);
	ALBEDO = edo_albedo(pigment) * (1.0 - self_lit);
	ROUGHNESS = 1.0;
	ALPHA = clamp(a, 0.0, 1.0);
}

// Real warm lights (street_lights.gd): the terrain's banded pools, so a stall's glow warms its mark.
void light() {
	float wrap = smoothstep(-0.12, 0.04, dot(NORMAL, LIGHT)) * 0.8 + 0.2;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * edo_pool(ATTENUATION) * wrap;
}
