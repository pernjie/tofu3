// A slot mark's particles (StreetSlotMarks): where they start and how they move, in the pad's
// own space (local coords, origin at the pad centre on the ground). Most start on a band round
// the pad's edge, the front edge weighted, so they show round a stall built there.
//   mode 0  motes: gold sparks rising slowly from the pad's edge, swaying, softly twinkling
//   mode 1  ghost fire: flames hovering low over the pool, drifting lazily, flickering slowly
// CUSTOM = (seed, age 0..1, sprite size, phase); COLOR.a = the sprite's strength
// (slot_mark_sprite.gdshader draws them).
shader_type particles;

uniform int mode = 0;
uniform vec2 pad_half = vec2(1.74, 1.22);
// The ground decal's reach past the pad's left / right edges, its back and its front.
uniform vec3 spill = vec3(0.55, 0.35, 1.1);

float rand(inout uint s) {
	s = s * 747796405u + 2891336453u;
	uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u;
	return float((w >> 22u) ^ w) / 4294967295.0;
}

// A point on the ground decal round the pad, from `inner` inside the pad's edge out to `outer`
// of the decal's reach: on the front edge, the street that shows in front of a stall, over half
// the time, else a side or the back.
vec2 rim_point(inout uint s, float inner, float outer) {
	float side = rand(s);
	float along = rand(s) * 2.0 - 1.0;
	float out_ = rand(s);
	if (side < 0.55) {
		return vec2(along * (pad_half.x + spill.x * 0.5), pad_half.y + mix(-inner, spill.z * outer, out_));
	} else if (side < 0.85) {
		return vec2(sign(side - 0.7) * (pad_half.x + mix(-inner, spill.x * outer, out_)), along * pad_half.y);
	}
	return vec2(along * pad_half.x, -pad_half.y - mix(-inner, spill.y * outer, out_));
}

void start() {
	uint s = NUMBER * 2654435761u + RANDOM_SEED;
	float seed = rand(s);
	vec3 pos;
	float size;
	if (mode == 0) {
		vec2 q = rim_point(s, 0.1, 0.8);
		pos = vec3(q.x, mix(0.05, 0.4, rand(s)), q.y);
		size = mix(0.26, 0.38, rand(s));
	} else {
		vec2 q = rand(s) < 0.2 ? (vec2(rand(s), rand(s)) * 2.0 - 1.0) * pad_half * 0.8 : rim_point(s, 0.0, 0.45);
		pos = vec3(q.x, mix(0.1, 0.3, rand(s)), q.y);
		size = mix(0.34, 0.48, rand(s));
	}
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = pos;
	VELOCITY = vec3(0.0);
	COLOR = vec4(1.0, 1.0, 1.0, 0.0);
	CUSTOM = vec4(seed, 0.0, size, rand(s) * 6.2832);
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;
	if (CUSTOM.y > 1.0) {
		ACTIVE = false;
	}
	float age = CUSTOM.y;
	float t = age * LIFETIME;
	float ph = CUSTOM.w;
	if (mode == 0) {
		VELOCITY = vec3(sin(t * 0.9 + ph) * 0.07, mix(0.2, 0.34, CUSTOM.x), cos(t * 0.7 + ph) * 0.04);
		float twinkle = 0.45 + 0.55 * pow(0.5 + 0.5 * sin(t * mix(2.0, 3.4, CUSTOM.x) + ph), 3.0);
		COLOR.a = smoothstep(0.0, 0.2, age) * (1.0 - smoothstep(0.5, 1.0, age)) * twinkle;
	} else {
		VELOCITY = vec3(cos(ph) * 0.05 + sin(t * 0.5 + ph) * 0.05, cos(t * 1.1 + ph) * 0.04,
				sin(ph) * 0.04 + cos(t * 0.4 + ph) * 0.04);
		float flicker = 0.65 + 0.35 * sin(t * 2.3 + ph) * sin(t * 0.9 + ph * 2.0);
		COLOR.a = smoothstep(0.0, 0.25, age) * (1.0 - smoothstep(0.6, 1.0, age)) * flicker;
	}
}
