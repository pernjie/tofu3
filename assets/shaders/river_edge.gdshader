// Calm atmospheric river edge below Lane 1 (backdrop only, never gameplay).
//
// Foreground / background separation rule 3 (docs/art-direction.md): a dark, quiet indigo
// mirror that catches soft, blurred, gently swaying warm reflections of the Lane 1 stalls
// and gate lanterns. Deliberately NO foam, NO fast ripples and NO high-frequency detail,
// and it darkens toward the viewer so nothing competes with the card hand drawn over it.
// No outline pass. Display-space colour like the other Edo shaders (OUTPUT_IS_SRGB aware).
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_opaque;

#include "res://assets/shaders/edo_common.gdshaderinc"

uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
uniform float anim_time = 0.0;
// World z of the embankment toe (where the water meets the stone).
uniform float edge_z = 3.2;
uniform vec3 deep_dusk = vec3(0.06, 0.055, 0.135);
uniform vec3 deep_midnight = vec3(0.035, 0.033, 0.105);
uniform vec3 sheen_dusk = vec3(0.16, 0.13, 0.27);
uniform vec3 sheen_midnight = vec3(0.1, 0.085, 0.21);
uniform vec3 wall_dusk = vec3(0.1, 0.085, 0.18);
uniform vec3 wall_midnight = vec3(0.065, 0.055, 0.14);
// Reflected lights: x = world x, y = strength, z = blur width, w = reflection length.
uniform vec4 refl[12];
uniform vec3 refl_cols[12];
uniform float refl_gain = 1.0;

varying vec3 v_world_pos;

void vertex() {
	v_world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec3 P = v_world_pos;
	float dz = max(P.z - edge_z, 0.0);
	float m = midnight_blend;
	vec3 deep = mix(deep_dusk, deep_midnight, m);
	vec3 sheen = mix(sheen_dusk, sheen_midnight, m);
	// soft reflected sky sheen in the middle distance, the dark embankment mirrored at the edge
	vec3 col = mix(deep, sheen, 0.55 * smoothstep(0.0, 1.6, dz) * (1.0 - smoothstep(1.6, 9.0, dz)));
	col = mix(col, mix(wall_dusk, wall_midnight, m), (1.0 - smoothstep(0.0, 1.1, dz)) * 0.7);
	// very slow, very low-contrast long swell (no visible ripple pattern)
	float swell = sin(P.z * 1.1 + sin(P.x * 0.21 + anim_time * 0.17) * 1.4 - anim_time * 0.23);
	col *= 1.0 + 0.035 * swell;

	// blurred warm reflections of the Lane 1 stalls, swaying gently with the water
	vec3 glow = vec3(0.0);
	for (int i = 0; i < 12; i++) {
		vec4 R = refl[i];
		if (R.y <= 0.0) {
			continue;
		}
		float sway = 0.07 * sin(dz * 1.25 - anim_time * 0.55 + R.x) + 0.035 * sin(dz * 2.6 + anim_time * 0.38);
		float w = R.z * (1.0 + dz * 0.12);
		float dx = (P.x - R.x - sway * (0.4 + dz * 0.3)) / w;
		float core = exp(-dx * dx * 2.2);
		float halo = exp(-dx * dx * 0.45) * 0.35;
		float along = smoothstep(0.0, 0.5, dz) * exp(-dz / R.w);
		float band = 0.86 + 0.14 * sin(dz * 3.1 - anim_time * 0.3 + R.x * 0.7);
		glow += refl_cols[i] * (core + halo) * along * band * R.y;
	}
	col += glow * refl_gain * mix(0.5, 0.62, m);
	// fade to deep, quiet indigo toward the viewer (under the card hand)
	col = mix(col, deep * 0.85, smoothstep(4.0, 14.0, dz) * 0.8);
	ALBEDO = edo_to_output(col);
}
