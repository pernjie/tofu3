// Midnight parade beast, pass 2 (next_pass of beast_paper.gdshader): the brush ink outline.
// An inverted hull whose width swells and thins along the stroke (COLOR.a < 0.75 draws none: eyes,
// catchlights), bent by the same walk as the body. The hull is pushed a little away from the camera
// along the view ray, so it stays in the same place on screen but hides behind the surface where
// the body folds (the tail bending against the back), never showing stray ink there.
shader_type spatial;
render_mode unshaded, cull_front;

#include "res://assets/shaders/beast_walk.gdshaderinc"

uniform vec3 ink = vec3(0.012, 0.007, 0.005);
uniform float width = 0.021;
uniform float swell = 0.6;
uniform float push = 0.09;

float ink_hash(vec3 p) {
	p = fract(p * 0.3183099 + 0.1);
	p *= 17.0;
	return fract(p.x * p.y * p.z * (p.x + p.y + p.z));
}

float ink_noise(vec3 x) {
	vec3 i = floor(x);
	vec3 f = fract(x);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(mix(ink_hash(i), ink_hash(i + vec3(1, 0, 0)), f.x), mix(ink_hash(i + vec3(0, 1, 0)), ink_hash(i + vec3(1, 1, 0)), f.x), f.y),
		mix(mix(ink_hash(i + vec3(0, 0, 1)), ink_hash(i + vec3(1, 0, 1)), f.x), mix(ink_hash(i + vec3(0, 1, 1)), ink_hash(i + vec3(1, 1, 1)), f.x), f.y), f.z);
}

void vertex() {
	float pressure = ink_noise(VERTEX * 5.0);
	float keep = step(0.75, COLOR.a);
	beast_walk(VERTEX, NORMAL, UV);
	VERTEX += NORMAL * width * (1.0 - swell * 0.5 + swell * pressure) * keep;
	vec4 view_pos = MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	view_pos.xyz += normalize(view_pos.xyz) * push;
	POSITION = PROJECTION_MATRIX * view_pos;
}

void fragment() {
	ALBEDO = ink;
}
