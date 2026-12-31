// Midnight parade beast, pass 1: a glowing paper lantern animal (docs/art-direction.md, "Midnight
// parade beasts"). Painted washi (COLOR.rgb, the markings) over a bamboo frame, lit from inside:
// brightest where the paper faces you, warmer and dimmer toward the rims, faint rib rings and paper
// fibre. Unshaded, since it is its own light (BeastRig adds a small warm lamp that lights the
// street around it). Pass 2 is the guests' ink, edo_outline.gdshader in its beast mode; both run the same
// walk (beast_walk).
shader_type spatial;
render_mode unshaded, cull_back;

#include "res://assets/shaders/beast_walk.gdshaderinc"

uniform float glow = 1.55;
uniform vec3 lamp = vec3(1.0, 0.86, 0.6);

varying vec3 rest_pos;
// The eyes, catchlights and nose are flat ink, like the guests' faces, not lit paper.
varying float face_ink;
// A soft cloud (beast_cloud): no ribs, softer light and its own slow, billowy mottling.
varying float cloud;

float beast_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float beast_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(beast_hash(i), beast_hash(i + vec3(1, 0, 0)), f.x), mix(beast_hash(i + vec3(0, 1, 0)), beast_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(beast_hash(i + vec3(0, 0, 1)), beast_hash(i + vec3(1, 0, 1)), f.x), mix(beast_hash(i + vec3(0, 1, 1)), beast_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	rest_pos = VERTEX;
	face_ink = (int(round(UV.x * 8.0)) == 6 && UV2.x > 0.5) ? 1.0 : 0.0;
	cloud = beast_cloud(UV, UV2);
	beast_walk(VERTEX, NORMAL, UV, UV2);
}

void fragment() {
	float facing = clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float through = mix(mix(0.55, 0.8, cloud), 1.0, pow(facing, mix(0.6, 1.4, cloud)));
	float rib = smoothstep(0.035, 0.0, abs(fract(rest_pos.y * 9.5) - 0.5) - 0.44) * (1.0 - cloud);
	float fibre = mix(beast_noise(rest_pos * 63.0) * 0.08 + beast_noise(rest_pos * 15.0) * 0.06,
			beast_noise(rest_pos * 7.0) * 0.1 + beast_noise(rest_pos * 19.0) * 0.05, cloud);
	vec3 c = COLOR.rgb * mix(lamp, vec3(0.9, 0.93, 1.0), 0.6 * cloud) * glow * through * (1.0 - 0.18 * rib) * (0.94 + fibre);
	c += vec3(0.25, 0.12, 0.02) * pow(1.0 - facing, 3.0) * 0.6 * (1.0 - cloud);
	// a dark storm cloud keeps its shape on the night street by a pale rim round each billow
	c += vec3(0.55, 0.6, 0.72) * pow(1.0 - facing, 2.5) * cloud;
	ALBEDO = mix(c, COLOR.rgb, face_ink);
}
