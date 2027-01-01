// A slot mark painted on a placement pad (StreetSlotMarks): the Night's spots, drawn on the
// terrace under the pad. One flat quad per mark, centred on the pad; lit like the street terrain
// (cool moonlit base in EMISSION, the real warm stall / route lights through light()),
// alpha-blended, never writes depth, so stalls and spirits in front hide it.
//
// Every mark has bold `ink` L-brackets with an `accent` line down their middle, set just outside
// the pad's corners: beside the pad, in the gap to the next one, and along its front and back
// edges, so they stay in view round a stall built there (a stall covers the pad). The centre
// motif shows on an empty pad only:
//   mode 0  coin: an Edo mon coin, an `accent` ring round a square hole with an `ink` inner rim
//   mode 1  cracks: a few thin `ink` cracks running out from the pad centre
// Every edge is anti-aliased from its screen derivative and there is no noise: the pad is seen
// at a grazing angle (about 14 px per unit deep at 1280x720), so anything finer aliases.
shader_type spatial;
render_mode blend_mix, depth_draw_never, cull_disabled, ambient_light_disabled, shadows_disabled;

#include "res://assets/shaders/edo_common.gdshaderinc"

// Bracket centre lines beyond the pad's edges, the bracket half-thickness across its side and
// its front / back arms, and the arm lengths (along x, along z). The side arms stay within half
// the gap to the next pad (0.82), the front arms short of the step down to the walkway (0.18 in
// front of the pad).
const vec2 BRACKET_OUT = vec2(0.3, 0.0);
const vec2 BRACKET_HALF = vec2(0.09, 0.13);
const vec2 BRACKET_ARM = vec2(0.8, 0.75);
const float LINE_HALF = 0.025;
// The cracks: segments (from.xz, to.xz) in pad-local units, three running out from the centre.
const vec4 CRACKS[9] = vec4[](
	vec4(0.05, 0.02, -0.38, 0.2), vec4(-0.38, 0.2, -0.66, 0.12), vec4(-0.66, 0.12, -1.02, 0.38),
	vec4(-0.66, 0.12, -0.76, -0.16), vec4(0.05, 0.02, 0.36, -0.24), vec4(0.36, -0.24, 0.6, -0.18),
	vec4(0.6, -0.18, 0.9, -0.5), vec4(0.05, 0.02, 0.16, 0.38), vec4(0.16, 0.38, 0.1, 0.66));
const float CRACK_HALF = 0.03;

uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
uniform float anim_time = 0.0;
uniform int mode = 0;
uniform vec3 ink : source_color = vec3(0.86, 0.3, 0.16);
uniform vec3 accent : source_color = vec3(0.96, 0.75, 0.36);
// How much of the pigment shows its own colour rather than the moonlit one (lacquer and gilt
// read at night like the pads' warm corner inlays).
uniform float self_lit = 0.5;
uniform vec2 pad_half = vec2(1.74, 1.22);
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

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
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
	// the corner brackets, mirrored into every corner: a side arm and a front / back arm
	vec2 q = abs(p);
	vec2 h = pad_half + BRACKET_OUT;
	vec2 side_c = vec2(h.x, h.y - BRACKET_ARM.y * 0.5 + BRACKET_HALF.y * 0.5);
	vec2 side_b = vec2(BRACKET_HALF.x, BRACKET_ARM.y * 0.5 + BRACKET_HALF.y * 0.5);
	vec2 edge_c = vec2(h.x - BRACKET_ARM.x * 0.5 + BRACKET_HALF.x * 0.5, h.y);
	vec2 edge_b = vec2(BRACKET_ARM.x * 0.5 + BRACKET_HALF.x * 0.5, BRACKET_HALF.y);
	float band = min(sd_box2(q - side_c, side_b), sd_box2(q - edge_c, edge_b));
	paint = over(paint, ink, aa_fill(band, fwidth(band)));
	float line = min(sd_segment(q, h, h - vec2(0.0, BRACKET_ARM.y - BRACKET_HALF.y)),
			sd_segment(q, h, h - vec2(BRACKET_ARM.x - BRACKET_HALF.x, 0.0)));
	float lines = aa_stroke(line, LINE_HALF, fwidth(line));
	if (mode == 0) {
		float r = length(p);
		float fr = fwidth(r);
		float hole = aa_fill(sd_box2(p, vec2(0.1)), fwidth(p.x) + fwidth(p.y));
		float rim = aa_stroke(r - 0.25, 0.02, fr);
		lines = max(lines, aa_fill(r - 0.34, fr) * (1.0 - hole) * (1.0 - rim));
		paint = over(paint, ink, rim);
	} else {
		float crack = 1e3;
		for (int i = 0; i < CRACKS.length(); i++) {
			crack = min(crack, sd_segment(p, CRACKS[i].xy, CRACKS[i].zw));
		}
		paint = over(paint, ink, aa_stroke(crack, CRACK_HALF, fwidth(crack)) * 0.9);
	}
	paint = over(paint, accent, lines);
	// a slow glint runs along the accent
	float shine = lines * (0.5 + 0.5 * sin(anim_time * 1.3 - v_world.x * 0.9)) * 0.18;
	vec3 moon = mix(moon_dusk, moon_midnight, midnight_blend);
	vec3 col = paint.rgb * mix(moon, vec3(1.0), self_lit) + accent * shine;
	EMISSION = edo_to_output(col);
	ALBEDO = edo_albedo(paint.rgb) * (1.0 - self_lit);
	ROUGHNESS = 1.0;
	ALPHA = clamp(paint.a, 0.0, 1.0);
}

// Real warm lights (street_lights.gd): the terrain's banded pools, so a stall's glow warms its mark.
void light() {
	float wrap = smoothstep(-0.12, 0.04, dot(NORMAL, LIGHT)) * 0.8 + 0.2;
	DIFFUSE_LIGHT += LIGHT_COLOR / PI * edo_pool(ATTENUATION) * wrap;
}
