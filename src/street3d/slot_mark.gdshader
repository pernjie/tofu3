// A slot mark's ground decal (StreetSlotMarks): one flat quad on the terrace under the pad,
// spilling `spill` past its edges onto the street round it, so it shows round the base of a stall
// built there (the stall hides the pad itself). Unshaded and premultiplied: a glow adds light, a
// pool darkens the ground, and neither touches anything but the ground (the stall in front hides
// it, and it never writes depth), so a stall's own lighting stays the guests' cue.
//   mode 0  glow: lit from underneath; the pad glows `tint`, brightest along a `core` seam at
//           its edge, and the light spills a little onto the street, breathing slowly
//   mode 1  pool: a shadowy pool creeping a little past the pad, a faint cold mist drifting in
//           it, and a few thin cracks in the pad glowing a faint, flickering `tint` (the ghost
//           fire's light)
// Only low-frequency shapes: the pad is seen at a grazing angle (about 15 px per unit deep at
// 1280x720), so anything finer aliases.
shader_type spatial;
render_mode unshaded, blend_premul_alpha, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;

#include "res://assets/shaders/edo_common.gdshaderinc"

const float CORNER = 0.14;
const vec3 POOL_SHADE = vec3(0.01, 0.035, 0.04);
const float POOL_COVER = 0.88;
const float GLOW_COVER = 0.4;
// The cracks: segments (from.xz, to.xz) in pad-local units, three running out from the centre.
const vec4 CRACKS[9] = vec4[](
	vec4(0.05, 0.02, -0.38, 0.2), vec4(-0.38, 0.2, -0.66, 0.12), vec4(-0.66, 0.12, -1.02, 0.38),
	vec4(-0.66, 0.12, -0.76, -0.16), vec4(0.05, 0.02, 0.36, -0.24), vec4(0.36, -0.24, 0.6, -0.18),
	vec4(0.6, -0.18, 0.9, -0.5), vec4(0.05, 0.02, 0.16, 0.38), vec4(0.16, 0.38, 0.1, 0.66));
// The additive light is added in display space over this assumed night-street value
// (sparkle.gdshader's backdrop trick), so it is as bright on every renderer.
const float BACKDROP = 0.12;

uniform float anim_time = 0.0;
uniform int mode = 0;
uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.28);
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.75);
uniform vec2 pad_half = vec2(1.74, 1.22);
// The quad's reach past the pad's left / right edges, its back and its front; everything fades
// out by it.
uniform vec3 spill = vec3(0.55, 0.35, 1.1);

varying vec2 v_local;

void vertex() {
	v_local = VERTEX.xz;
}

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 d = abs(p) - b + r;
	return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0) - r;
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	return length(pa - ba * clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0));
}

vec3 added_light(vec3 c, vec2 frag) {
	return edo_to_output_at(min(c + BACKDROP, vec3(1.0)), frag) - edo_to_output_at(vec3(BACKDROP), frag);
}

void fragment() {
	vec2 p = v_local;
	float d = sd_round_box(p, pad_half, CORNER);
	// 1 on the pad, easing to 0 at the quad's edge (rounded at the corners)
	vec2 reach = vec2(spill.x, p.y > 0.0 ? spill.z : spill.y);
	float out_of_pad = length(max((abs(p) - pad_half) / reach, 0.0));
	float spread = clamp(1.0 - out_of_pad, 0.0, 1.0);
	vec3 light;
	float cover = 0.0;
	if (mode == 0) {
		float breathe = 0.88 + 0.12 * sin(anim_time * 1.1);
		float seam = exp(-abs(d) / 0.18);
		float under = d < 0.0 ? mix(0.5, 0.8, exp(d / 0.5)) : 0.8 * smoothstep(0.0, 0.9, spread);
		// part of the light covers the moonlit ground, so it reads gold rather than a pink wash
		cover = GLOW_COVER * under;
		light = (tint * under + core * seam * 0.25) * breathe;
	} else {
		float creep = (edo_vnoise3(vec3(p * vec2(0.9, 1.6), anim_time * 0.12)) - 0.5) * 0.6;
		cover = POOL_COVER * smoothstep(0.0, 0.55, spread + creep * (1.0 - spread));
		float crack = 1e3;
		for (int i = 0; i < CRACKS.length(); i++) {
			crack = min(crack, sd_segment(p, CRACKS[i].xy, CRACKS[i].zw));
		}
		float flicker = 0.7 + 0.3 * sin(anim_time * 1.3) * sin(anim_time * 0.53 + 1.7);
		float mist = edo_vnoise3(vec3(p * 0.8, anim_time * 0.2 + 5.0)) * cover;
		light = (core * exp(-crack / 0.025) * 0.5 + tint * (exp(-crack / 0.16) * 0.18 + mist * 0.1)) * flicker;
	}
	vec3 shade = mode == 0 ? tint * 0.35 : POOL_SHADE;
	ALBEDO = edo_albedo(shade) * cover + added_light(light, FRAGCOORD.xy);
	ALPHA = cover;
}
