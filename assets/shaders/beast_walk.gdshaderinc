// Midnight parade beast motion (beast_paper.gdshader and the beast ink, edo_outline.gdshader in
// its beast mode, both run it, so the ink hull bends exactly with the body).
// tools/blender/build_beast.py writes, per vertex, which part moves it (UV.x * 8: 1 front right, 2 front left, 3 back right, 4 back left leg, 5 tail,
// 6 head, 7 a mane, 8 a trunk; 0 the body) and how much (UV.y, blended across the join, and growing along the tail from
// its root, so the tail bends and its base never leaves the body). UV2.x says which tail of a fan
// it is (0..1), so several tails ripple one after another; a single tail has 0.
//
// Walking (walk = 1): a trot, diagonal legs swinging together from the hips and shoulders, each
// bending at the knee as it swings forward so the foot lifts and plants, the head nodding twice a
// stride and tilting toward the stepping side, the tail swinging wide behind the stride with
// follow-through, the body bouncing as the legs pass under it and rocking gently.
// At rest (walk = 0): a slow tail sway and the head looking about. BeastRig drives stride_phase
// (from the distance walked, so the feet keep pace with the ground), walk and idle_time.
// (stride_phase, not phase: edo_outline.gdshader, which outlines beasts too, has its own phase.)
// The face: the head looks ahead and turns toward the camera (+X) as it glances (glance 0..1),
// and the eyes close to a line as it blinks (blink 0..1). UV2 on the face: x = 1 open eye or
// catchlight, y = its height above the eye's centre. (BeastRig swaps in the happy eyes.)
// A mane (7) burns like flame: UV2.y grows from 0 at the crest to 1 at a flame's tip, UV2.x says
// which flame tongue it is, and UV.y is how far it turns with the head, matching the neck under
// it, so the crest stays one piece.
uniform float stride_phase = 0.0;
uniform float walk = 0.0;
uniform float idle_time = 0.0;
uniform float glance = 0.0;
uniform float blink = 0.0;
// Rig pivots (glb units), from the glb's BeastBase extras.
uniform vec3 leg_fr = vec3(0.16, 0.4, 0.23);
uniform vec3 leg_fl = vec3(-0.16, 0.4, 0.23);
uniform vec3 leg_br = vec3(0.17, 0.4, -0.23);
uniform vec3 leg_bl = vec3(-0.17, 0.4, -0.23);
uniform vec3 tail_root = vec3(0.0, 0.57, -0.34);
uniform vec3 neck = vec3(0.0, 0.68, 0.25);
uniform vec3 trunk_root = vec3(0.0, 0.74, 0.6);
// How far a trunk is lifted to sniff (0..1), set by BeastRig while the beast is happy.
uniform float sniff = 0.0;
// How far the tail swings side to side and lifts with the stride (radians), from the glb's extras.
uniform float tail_sway = 0.34;
uniform float tail_lift = 0.1;
// How far each tail of a fan sways within the fan on its own (radians; 0 for a single tail). A
// fan's tails swing sideways together, so tails standing at different depths never meet.
uniform float tail_flutter = 0.0;
// How far a long-bodied beast's spine wriggles side to side (glb units; the Hanzaki's), a wave
// that runs from head to tail as it walks.
uniform float wriggle = 0.0;
// 0: the wave runs along the body (a beast on all fours); 1: up the body (one standing upright).
uniform float wriggle_up = 0.0;
// 1 for a beast that floats instead of walking (the Akashita's cloud): its front legs are small
// paws that paddle the air instead of stepping, and it bobs gently instead of bouncing on its feet.
uniform float hover = 0.0;
// A cloud's billows (glb units: centre and radius), from the glb's extras: each swells and settles
// at its own slow pace, so the cloud billows instead of moving as one block.
uniform vec4 puffs[24];
uniform int puff_count = 0;
// How far a waddler rocks side to side in step.
uniform float waddle = 0.0;
// How far the legs swing in step (1 = a full trot; the Kappa takes short flat steps).
uniform float stride_swing = 1.0;
// A hopper (the Kappa, 1) moves in short springy frog hops: each stride is a hop with both hind legs
// kicking back and the hands reaching ahead, then a squash on landing and a pause.
uniform float hop = 0.0;
// A bow (0..1, set by BeastRig as it meets a guest): everything above bow_root tips forward.
uniform float bow = 0.0;
uniform vec3 bow_root = vec3(0.0, 0.3, 0.0);
// The splash from a Kappa's head dish (0..1 through one spill; 0 hides it): drops (part 9) fly
// out from splash_root along arcs.
uniform float splash = 0.0;
uniform vec3 splash_root = vec3(0.0, 1.0, 0.0);
// Phase lag from the first tail of a fan to the last.
const float BEAST_TAIL_WAVE = 2.6;
// How far the head turns toward the camera at a full glance (radians).
const float BEAST_GLANCE = 0.8;
// How far a leg bends at the knee at the top of its swing (radians); the knee sits halfway down.
const float BEAST_KNEE = 0.8;
// How far a flame tip stretches and licks (glb units), and how far it streams back at a walk.
const float BEAST_FLAME = 0.05;
const float BEAST_FLAME_STREAM = 0.03;
// How high a floating beast drifts above where it would stand (glb units).
const float BEAST_FLOAT = 0.1;
// How far a billow swells and settles (glb units).
const float BEAST_BILLOW = 0.022;
// How deep a bow tips (radians), and how far a splash flies (glb units).
const float BEAST_BOW = 0.8;
const float BEAST_SPLASH = 0.2;
// How high a hop springs (glb units).
const float BEAST_HOP = 0.1;

// How much a vertex is soft cloud (the Akashita's cloud and horns): UV2.y on the body, a tail or
// the head (not on the face's ink, a mane or a trunk, which use UV2 for themselves). A cloud has no
// lantern ribs, softer light with a pale rim where it turns away, and a thinner, pale outline.
float beast_cloud(vec2 uv, vec2 uv2) {
	int id = int(round(uv.x * 8.0));
	if (id >= 7 || (id == 6 && uv2.x > 0.5)) {
		return 0.0;
	}
	return clamp(uv2.y, 0.0, 1.0);
}

mat3 beast_rx(float a) { float c = cos(a), s = sin(a); return mat3(vec3(1, 0, 0), vec3(0, c, s), vec3(0, -s, c)); }
mat3 beast_ry(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, 0, -s), vec3(0, 1, 0), vec3(s, 0, c)); }
mat3 beast_rz(float a) { float c = cos(a), s = sin(a); return mat3(vec3(c, s, 0), vec3(-s, c, 0), vec3(0, 0, 1)); }

// The eyes, in rest space: an open eye squashes to a line about its centre as it blinks.
void beast_face(inout vec3 v, vec2 uv2) {
	if (uv2.x > 0.5 && uv2.x < 1.5) {
		v.y -= uv2.y * blink;
	}
}

// A leg bends at the knee while it swings forward (lift > 0), so the foot lifts off the ground.
void beast_knee(inout vec3 v, inout vec3 n, vec3 hip, float lift) {
	vec3 knee = vec3(hip.x, hip.y * 0.5, hip.z);
	float lower = smoothstep(knee.y + 0.05, knee.y - 0.05, v.y);
	mat3 k = beast_rx(BEAST_KNEE * stride_swing * walk * (1.0 - hover) * (1.0 - hop) * max(lift, 0.0) * lower);
	v = knee + k * (v - knee);
	n = k * n;
}

// The head's turn about the neck: glances, the nod and tilt of the trot, and looking about at rest.
mat3 beast_head() {
	float rest = 1.0 - walk;
	float look = BEAST_GLANCE * glance + 0.05 * sin(stride_phase * 0.5) * walk + 0.06 * sin(idle_time * 0.45) * rest;
	return beast_ry(look) * beast_rx(0.12 * sin(2.0 * stride_phase - 0.6) * walk + 0.03 * sin(idle_time * 1.1) * rest)
			* beast_rz(0.1 * sin(stride_phase - 0.5) * walk);
}

// A flame tongue of the mane burns on its own (UV2.x says which, so no two move together): it
// stretches up and sinks back, a lick runs up it from the crest to its tip, its tip wavers side to
// side, and it streams back while the beast walks. The crest itself (UV2.y = 0) stays still.
void beast_flame(inout vec3 v, vec2 uv2) {
	float t = uv2.y;
	float lick = t * t;
	float p = uv2.x * 23.0;
	float tt = idle_time;
	vec3 rise = vec3(0.0, 0.9, -0.44);
	vec3 across = vec3(0.0, 0.44, 0.9);
	v += rise * BEAST_FLAME * t * (0.7 * sin(tt * 5.3 + p) + 0.3 * sin(tt * 9.7 + p * 1.9));
	v += across * BEAST_FLAME * 0.8 * lick * sin(tt * 8.1 - t * 5.0 + p * 1.3);
	v.x += BEAST_FLAME * 0.5 * lick * sin(tt * 6.7 - t * 3.0 + p * 0.7);
	v.z -= BEAST_FLAME_STREAM * lick * walk;
}

// A trunk (8) curls more toward its tip (UV2.y, 0 at its root): it swings as the beast walks,
// drifts at rest, and lifts with quick little twitches when it sniffs. The Akashita's tongue is
// rigged the same way: it flaps softly as it floats, and pokes out with a wiggle when it is happy.
void beast_trunk(inout vec3 v, inout vec3 n, vec2 uv2) {
	float t = uv2.y;
	float rest = 1.0 - walk;
	float curl = 0.25 * sin(2.0 * stride_phase - 0.4) * walk + 0.12 * sin(idle_time * 1.3) * rest
			- sniff * (0.9 + 0.12 * sin(idle_time * 17.0));
	float swing = 0.2 * sin(stride_phase - 0.7) * walk + 0.15 * sin(idle_time * 0.9 + 1.0) * rest;
	mat3 r = beast_ry(swing * t) * beast_rx(curl * t);
	v = trunk_root + r * (v - trunk_root);
	n = r * n;
}

// Each billow swells and settles on its own slow beat. The surface moves along its normal by the
// beats of the billows near it, averaged by nearness, so neighbouring billows blend smoothly and the
// surface never folds over itself between them.
void beast_billow(inout vec3 v, vec3 n, float cloud) {
	if (puff_count == 0 || cloud <= 0.0) {
		return;
	}
	float sum = 0.0;
	float wsum = 1e-4;
	for (int i = 0; i < puff_count; i++) {
		vec4 p = puffs[i];
		float w = 1.0 - smoothstep(p.w * 0.6, p.w * 1.5, length(v - p.xyz));
		float fi = float(i);
		sum += w * sin(idle_time * (0.55 + 0.09 * mod(fi * 7.0, 5.0)) + fi * 2.39);
		wsum += w;
	}
	v += n * (sum / wsum) * BEAST_BILLOW * cloud * smoothstep(0.0, 0.3, wsum);
}

// A splash drop (9): all drops rest as one bead hidden at splash_root; through a spill each grows,
// flies out along its own arc (its direction in UV2.y, a turn) and shrinks away as it falls.
void beast_splash(inout vec3 v, vec2 uv2) {
	float s = clamp(splash, 0.0, 1.0);
	float a = uv2.y * 6.2832;
	vec3 dir = vec3(cos(a), 0.0, sin(a));
	float size = sin(3.1416 * s);
	v = splash_root + (v - splash_root) * size
			+ (dir * 1.3 * s + vec3(0.0, 0.55 * sin(3.1416 * s * 0.8) - 0.6 * s, 0.0)) * BEAST_SPLASH;
}

void beast_walk(inout vec3 v, inout vec3 n, vec2 uv, vec2 uv2) {
	beast_billow(v, n, beast_cloud(uv, uv2));
	int id = int(round(uv.x * 8.0));
	if (id == 9) {
		beast_splash(v, uv2);
	}
	float w = clamp(uv.y, 0.0, 1.0);
	float s = sin(stride_phase);
	float c = cos(stride_phase);
	float rest = 1.0 - walk;
	// a floating beast's paws paddle softly in turn, quicker than its drift, and keep stirring at rest
	float a = mix(0.6 * stride_swing * s * walk, 0.28 * sin(2.0 * stride_phase) * walk + 0.12 * sin(idle_time * 2.3) * rest, hover);
	vec3 piv = vec3(0.0);
	mat3 r = mat3(1.0);
	// a hop: in the air for the first half of each stride, then landing, squashing and pausing
	float air = max(s, 0.0) * walk * hop;
	float land = max(-s, 0.0) * max(-s, 0.0) * walk * hop;
	// each leg swings forward while its hip angle grows: cos > 0 for front right / back left; a
	// hopper's legs move as a pair instead, hind legs kicking back and hands reaching ahead
	if (id == 1) { piv = leg_fr; beast_knee(v, n, piv, c); r = beast_rx(mix(-a, -0.6 * air, hop)); }
	else if (id == 2) { piv = leg_fl; beast_knee(v, n, piv, -c); r = beast_rx(mix(a, -0.6 * air, hop)); }
	else if (id == 3) { piv = leg_br; beast_knee(v, n, piv, -c); r = beast_rx(mix(a, 0.7 * air, hop)); }
	else if (id == 4) { piv = leg_bl; beast_knee(v, n, piv, c); r = beast_rx(mix(-a, 0.7 * air, hop)); }
	else if (id == 5) {
		piv = tail_root;
		float lag = uv2.x * BEAST_TAIL_WAVE;
		float side = tail_flutter > 0.0 ? 0.0 : lag;
		float sway = tail_sway * sin(stride_phase - 1.1 - side) * walk + 0.41 * tail_sway * sin(idle_time * 1.7 - side) * rest;
		// each tail of a fan sways in the fan at its own pace
		float flutter = tail_flutter * sin(idle_time * (1.6 + 0.9 * fract(uv2.x * 4.3)) + uv2.x * 19.0);
		r = beast_rz(sway) * beast_ry(0.53 * tail_sway * sin(stride_phase - 1.4 - side) * walk + 0.18 * tail_sway * sin(idle_time * 1.7 - 0.5 - side) * rest)
				* beast_rx(flutter + tail_lift * cos(2.0 * stride_phase - 0.8 - lag) * walk + 0.4 * tail_lift * sin(idle_time * 1.3 - lag) * rest);
	}
	else if (id == 6) {
		piv = neck;
		beast_face(v, uv2);
		r = beast_head();
	}
	else if (id == 7) {
		beast_flame(v, uv2);
		piv = neck;
		r = beast_head();
	}
	else if (id == 8) {
		beast_trunk(v, n, uv2);
		piv = neck;
		r = beast_head();
	}
	if (id >= 1 && id <= 8) {
		v = mix(v, piv + r * (v - piv), w);
		n = normalize(mix(n, r * n, w));
	}
	// a salamander's walk: the spine bends side to side in a wave running back along the body
	float along = mix(v.z, v.y, wriggle_up);
	v.x += wriggle * sin(stride_phase - along * 4.5) * (walk + 0.3 * rest * sin(idle_time * 0.7));
	// a bow tips the body forward from the hips, the feet staying put
	if (bow > 0.0) {
		float above = smoothstep(bow_root.y - 0.04, bow_root.y + 0.1, v.y);
		mat3 b = beast_rx(BEAST_BOW * bow * above);
		v = bow_root + b * (v - bow_root);
		n = b * n;
	}
	mat3 rock = beast_rx(mix(0.04 * sin(2.0 * stride_phase) * walk, 0.05 * sin(stride_phase * 0.5 + 0.8) * walk + 0.03 * sin(idle_time * 0.9) * rest, hover))
			* beast_rz(mix(0.03 * s * walk, 0.04 * sin(idle_time * 0.7), hover) + waddle * s * walk + 0.3 * waddle * sin(idle_time * 1.1) * rest);
	float step_bob = mix(0.045 * walk * abs(c), BEAST_HOP * air, hop) + 0.008 * rest * (0.5 + 0.5 * sin(idle_time * 2.0));
	// it squashes down and out as it lands, then settles
	v.y *= 1.0 - 0.12 * land;
	v.xz *= 1.0 + 0.06 * land;
	rock = rock * beast_rx(-0.12 * air * hop);
	// it drifts a little above the street, rising and sinking slowly
	float float_bob = BEAST_FLOAT + 0.035 * sin(idle_time * 1.6) + 0.015 * sin(stride_phase * 0.5) * walk;
	v = rock * v + vec3(0.0, mix(step_bob, float_bob, hover), 0.0);
	n = normalize(rock * n);
}
