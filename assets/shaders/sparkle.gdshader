// Additive camera-facing sprites for the look-dev sandbox (MultiMesh of unit quads):
// crisp 4-point spirit sparkles, soft floating motes / embers and wide warm halos
// (port of sparkleFS in tofu-stall-study/src/02_shaders.js).
// Per instance: transform origin = world centre, COLOR = tint,
// INSTANCE_CUSTOM = (size in world units, kind 0 sparkle / 1 mote / 2 halo, alpha, roll).
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, skip_vertex_transform;

#include "res://assets/shaders/edo_common.gdshaderinc"

// The study adds sprites in display space; Godot blends in linear space. Adding on top of an
// assumed dark twilight backdrop of this display value keeps halos as bright as the study.
uniform float backdrop = 0.12;

varying vec2 v_corner;
varying vec4 v_params;
varying vec3 v_tint;

void vertex() {
	vec4 params = INSTANCE_CUSTOM;
	vec3 centre = (MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 corner = VERTEX.xy * 2.0;
	float c = cos(params.w);
	float s = sin(params.w);
	vec2 k = vec2(c * corner.x - s * corner.y, s * corner.x + c * corner.y);
	VERTEX = centre + vec3(k * params.x, 0.0);
	v_corner = corner;
	v_params = params;
	v_tint = COLOR.rgb;
}

void fragment() {
	vec2 p = v_corner;
	float r2 = dot(p, p);
	float kind = v_params.y;
	float a = v_params.z;
	vec3 col;
	if (kind < 0.5) {
		float ax = pow(abs(p.x) + 1e-4, 0.55);
		float ay = pow(abs(p.y) + 1e-4, 0.55);
		float st = ax + ay;
		float aa = fwidth(st) * 1.1 + 0.01;
		float star = 1.0 - smoothstep(0.92 - aa, 0.92 + aa, st);
		float core = exp(-r2 * 38.0);
		float halo = exp(-r2 * 6.0) * 0.28;
		col = v_tint * (star * 0.95 + halo) + vec3(1.0) * core * 0.85;
	} else if (kind < 1.5) {
		float d = sqrt(r2);
		float m = 1.0 - smoothstep(0.25, 1.0, d);
		float core = 1.0 - smoothstep(0.0, 0.35, d);
		col = v_tint * (m * m * 0.7) + vec3(1.0) * core * 0.25;
	} else {
		col = v_tint * exp(-r2 * 3.2) * (1.0 - smoothstep(0.7, 1.0, sqrt(r2)));
	}
	vec3 add = col * a;
	ALBEDO = edo_to_output(min(add + backdrop, vec3(1.0))) - edo_to_output(vec3(backdrop));
}
