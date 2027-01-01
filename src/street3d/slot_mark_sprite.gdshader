// A slot mark's particle sprite (StreetSlotMarks; slot_mark_particles.gdshader moves them):
// additive, unshaded, never writes depth, so it lights nothing. Per particle: CUSTOM.z = size in
// world units, CUSTOM.w = phase, COLOR.a = strength.
//   mode 0  mote: a soft `tint` glow round a `core` spark, with a faint cross glint
//   mode 1  ghost fire: an upright onibi flame, `tint` round a `core` heart, its tail swaying
//           (on the engine clock, like the particles)
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform, shadows_disabled, fog_disabled;

#include "res://assets/shaders/edo_common.gdshaderinc"

// Added in display space over this assumed night-street value (sparkle.gdshader).
const float BACKDROP = 0.12;
// A flame is taller than it is wide, and stands on its particle (its quad raised by this share of
// its height, so the ground never cuts its glow).
const float FLAME_ASPECT = 1.6;
const float FLAME_RAISE = 0.6;

uniform int mode = 0;
uniform vec3 tint : source_color = vec3(1.0, 0.7, 0.28);
uniform vec3 core : source_color = vec3(1.0, 0.95, 0.75);

varying vec2 v_corner;
varying float v_strength;
varying float v_phase;

void vertex() {
	vec3 centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 corner = VERTEX.xy * 2.0;
	v_corner = corner;
	float size = INSTANCE_CUSTOM.z;
	// motes face the camera; flames stand upright (world up, seen from the camera)
	vec3 up = vec3(0.0, 1.0, 0.0);
	if (mode == 1) {
		up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
		corner.y = (corner.y + FLAME_RAISE) * FLAME_ASPECT;
	}
	vec3 right = normalize(cross(up, vec3(0.0, 0.0, 1.0)));
	VERTEX = centre + (right * corner.x + up * corner.y) * size;
	v_strength = COLOR.a;
	v_phase = INSTANCE_CUSTOM.w;
}

// An onibi flame in [-1, 1]: a round head low down, its tail licking up to a tip; negative inside.
float sd_flame(vec2 p) {
	float head = length(p - vec2(0.0, -0.3)) - 0.42;
	float h = clamp((p.y + 0.3) / 1.15, 0.0, 1.0);
	float tail = max(abs(p.x) - 0.42 * pow(1.0 - h, 1.2), p.y - 0.85);
	return min(head, tail);
}

void fragment() {
	vec2 p = v_corner;
	vec3 col;
	if (mode == 0) {
		float r2 = dot(p, p);
		float spark = exp(-r2 * 30.0) * 1.2;
		float glow = exp(-r2 * 6.0) * 0.6;
		float glint = exp(-abs(p.x) * 30.0) * exp(-abs(p.y) * 3.5) + exp(-abs(p.y) * 30.0) * exp(-abs(p.x) * 3.5);
		col = tint * (glow + glint * 0.35 * v_strength) + core * spark;
	} else {
		float sway = sin(p.y * 2.6 - TIME * 3.2 + v_phase) * 0.14 * smoothstep(-0.5, 0.9, p.y);
		vec2 q = vec2(p.x - sway, p.y);
		float d = sd_flame(q);
		float flame = 1.0 - smoothstep(-0.3, 0.1, d);
		vec2 hq = (q - vec2(0.0, -0.38)) * vec2(1.0, 0.8);
		float heart = exp(-dot(hq, hq) * 9.0);
		vec2 h = p - vec2(0.0, -0.3);
		float halo = exp(-dot(h, h) * 2.2) * 0.35 * (1.0 - smoothstep(0.5, 1.0, max(abs(p.x), abs(p.y))));
		col = tint * (flame * 0.7 + halo) + core * heart;
	}
	vec3 add = col * v_strength;
	ALBEDO = edo_to_output(min(add + BACKDROP, vec3(1.0))) - edo_to_output(vec3(BACKDROP));
}
