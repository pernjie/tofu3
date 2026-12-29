// Midnight parade beast motion (beast_paper.gdshader and the beast ink, edo_outline.gdshader in
// its beast mode, both run it, so the ink hull bends exactly with the body).
// tools/blender/build_beast.py writes, per vertex, which part moves it (UV.x * 8: 1 front right, 2 front left, 3 back right, 4 back left leg, 5 tail,
// 6 head; 0 the body) and how much (UV.y, blended across the join, and growing along the tail from
// its root, so the tail bends and its base never leaves the body). UV2.x says which tail of a fan
// it is (0..1), so several tails ripple one after another; a single tail has 0.
//
// Walking (walk = 1): a trot, diagonal legs swinging together from the hips and shoulders, the head
// nodding twice a stride and tilting toward the stepping side, the tail swinging wide behind the
// stride with follow-through, the body bobbing as the legs pass under it and rocking gently.
// At rest (walk = 0): a slow tail sway and the head looking about. BeastRig drives stride_phase
// (from the distance walked, so the feet keep pace with the ground), walk and idle_time.
// (stride_phase, not phase: edo_outline.gdshader, which outlines beasts too, has its own phase.)
uniform float stride_phase = 0.0;
uniform float walk = 0.0;
uniform float idle_time = 0.0;
// Rig pivots (glb units), from the glb's BeastBase extras.
uniform vec3 leg_fr = vec3(0.16, 0.4, 0.23);
uniform vec3 leg_fl = vec3(-0.16, 0.4, 0.23);
uniform vec3 leg_br = vec3(0.17, 0.4, -0.23);
uniform vec3 leg_bl = vec3(-0.17, 0.4, -0.23);
uniform vec3 tail_root = vec3(0.0, 0.57, -0.34);
uniform vec3 neck = vec3(0.0, 0.68, 0.25);
// How far the tail swings side to side and lifts with the stride (radians), from the glb's extras.
uniform float tail_sway = 0.34;
uniform float tail_lift = 0.1;
// Phase lag from the first tail of a fan to the last.
const float BEAST_TAIL_WAVE = 2.6;

mat3 beast_rx(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 beast_ry(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 beast_rz(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

void beast_walk(inout vec3 v, inout vec3 n, vec2 uv, vec2 uv2) {
	int id = int(round(uv.x * 8.0));
	float w = clamp(uv.y, 0.0, 1.0);
	float s = sin(stride_phase);
	float rest = 1.0 - walk;
	float a = 0.6 * s * walk;
	vec3 piv = vec3(0.0);
	mat3 r = mat3(1.0);
	if (id == 1) { piv = leg_fr; r = beast_rx(-a); }
	else if (id == 2) { piv = leg_fl; r = beast_rx(a); }
	else if (id == 3) { piv = leg_br; r = beast_rx(a); }
	else if (id == 4) { piv = leg_bl; r = beast_rx(-a); }
	else if (id == 5) {
		piv = tail_root;
		float lag = uv2.x * BEAST_TAIL_WAVE;
		float sway = tail_sway * sin(stride_phase - 1.1 - lag) * walk + 0.41 * tail_sway * sin(idle_time * 1.7 - lag) * rest;
		r = beast_rz(sway) * beast_ry(0.53 * tail_sway * sin(stride_phase - 1.4 - lag) * walk + 0.18 * tail_sway * sin(idle_time * 1.7 - 0.5 - lag) * rest)
				* beast_rx(tail_lift * cos(2.0 * stride_phase - 0.8 - lag) * walk + 0.4 * tail_lift * sin(idle_time * 1.3 - lag) * rest);
	}
	else if (id == 6) {
		piv = neck;
		r = beast_rx(0.09 * sin(2.0 * stride_phase - 0.6) * walk + 0.03 * sin(idle_time * 1.1) * rest)
				* beast_rz(0.1 * sin(stride_phase - 0.5) * walk) * beast_ry(0.07 * sin(stride_phase * 0.5) * walk + 0.12 * sin(idle_time * 0.45) * rest);
	}
	if (id >= 1 && id <= 6) {
		v = mix(v, piv + r * (v - piv), w);
		n = normalize(mix(n, r * n, w));
	}
	mat3 rock = beast_rx(0.04 * sin(2.0 * stride_phase) * walk) * beast_rz(0.03 * s * walk);
	v = rock * v + vec3(0.0, 0.03 * walk * abs(cos(stride_phase)) + 0.008 * rest * (0.5 + 0.5 * sin(idle_time * 2.0)), 0.0);
	n = normalize(rock * n);
}
