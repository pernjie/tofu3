// Tall Hanafuda card surface (src/art_test/hanafuda_card.gd): lacquer frame + handmade plates.
//
// Drawn on a ColorRect covering the card; the ink layer (title, cartouche, stat row, text)
// is drawn on top by the card script. Positions are in design units (150 x 240 grid, 5:8),
// scaled by `card_size.x / 150`, so the grain and motifs stay identical at every card size.
//   - thick dark sumi-lacquer outer wrap with a faint lacquer sheen, crisp 4.5-unit corners
//   - hairline coloured inner frame (cinnabar / bronze-gold / wisteria-plum), which also rules
//     the bottom edge of the illustration field
//   - washi mulberry-paper fibre grain on the art paper and plates, lantern-lit edge warmth on
//     Stall / Spell plates
//   - whisper-faint asanoha (hemp-leaf) emboss on the Relic midnight-indigo plate
//   - whisper-faint cinnabar hanko ink-stamp watermark behind the Spell plate text
shader_type canvas_item;
render_mode unshaded;

uniform vec2 card_size = vec2(150.0, 240.0);
uniform float wrap_w = 7.5;
uniform float hair_w = 1.75;
uniform float radius = 4.5;
uniform float art_bottom = 128.0;
uniform float banner_bottom = 154.5;
uniform vec4 wrap_color : source_color = vec4(0.090, 0.063, 0.078, 1.0);
uniform vec4 rule_color : source_color = vec4(0.651, 0.173, 0.133, 1.0);
uniform vec4 art_color : source_color = vec4(0.914, 0.824, 0.671, 1.0);
uniform vec4 plate_color : source_color = vec4(0.961, 0.910, 0.808, 1.0);
// 0 = Stall, 1 = Relic, 2 = Spell
uniform int kind = 0;
uniform float seed = 0.0;
uniform float grain = 1.0;
uniform float edge_warmth = 0.32;
uniform float asanoha_opacity = 0.065;
uniform vec4 asanoha_color : source_color = vec4(0.812, 0.639, 0.329, 1.0);
uniform float hanko_opacity = 0.08;
uniform vec4 hanko_color : source_color = vec4(0.70, 0.17, 0.12, 1.0);
uniform vec2 hanko_center = vec2(104.0, 196.0);
uniform float hanko_size = 21.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 4; i++) {
		v += amp * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.2);
		amp *= 0.5;
	}
	return v;
}

// Long, thin mulberry (kozo) fibres: noise stretched along a few random directions.
float fibres(vec2 p) {
	float f = 0.0;
	for (int i = 0; i < 4; i++) {
		float a = hash(vec2(float(i) * 3.7, seed + 1.3)) * 3.14159;
		vec2 q = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * p;
		float n = vnoise(q * vec2(0.07, 0.95) + vec2(float(i) * 31.0, seed * 7.0));
		f += smoothstep(0.80, 0.95, n) * (0.6 + 0.4 * vnoise(q * 0.05));
	}
	return clamp(f, 0.0, 1.0);
}

float sd_round_box(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + r;
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

float sd_segment(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

// Asanoha: a triangle lattice where every triangle's centroid connects to its three corners.
float asanoha(vec2 p, float cell) {
	vec2 q = p / cell;
	float v = q.y / 0.8660254;
	float u = q.x - 0.5 * v;
	vec2 g = floor(vec2(u, v));
	vec2 f = vec2(u, v) - g;
	vec2 a;
	vec2 b;
	vec2 c;
	if (f.x + f.y < 1.0) {
		a = g; b = g + vec2(1.0, 0.0); c = g + vec2(0.0, 1.0);
	} else {
		a = g + vec2(1.0, 0.0); b = g + vec2(1.0, 1.0); c = g + vec2(0.0, 1.0);
	}
	vec2 pa = vec2(a.x + 0.5 * a.y, a.y * 0.8660254);
	vec2 pb = vec2(b.x + 0.5 * b.y, b.y * 0.8660254);
	vec2 pc = vec2(c.x + 0.5 * c.y, c.y * 0.8660254);
	vec2 m = (pa + pb + pc) / 3.0;
	float d = min(sd_segment(q, pa, pb), min(sd_segment(q, pb, pc), sd_segment(q, pc, pa)));
	d = min(d, min(sd_segment(q, m, pa), min(sd_segment(q, m, pb), sd_segment(q, m, pc))));
	return d * cell;
}

// Abstract square seal (not a real glyph): border + a few carved strokes, eroded like ink.
float hanko(vec2 p) {
	vec2 d = p - hanko_center;
	float a = -0.14;
	d = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * d;
	vec2 q = d / hanko_size;
	float box = max(abs(q.x), abs(q.y));
	float border = 1.0 - smoothstep(0.075, 0.11, abs(box - 0.86));
	float s = 0.0;
	s = max(s, step(abs(q.x + 0.28), 0.075) * step(abs(q.y), 0.62));
	s = max(s, step(abs(q.y + 0.38), 0.07) * step(abs(q.x - 0.18), 0.42));
	s = max(s, step(abs(q.y - 0.06), 0.07) * step(abs(q.x - 0.2), 0.38));
	s = max(s, step(abs(q.x - 0.34), 0.07) * step(abs(q.y - 0.2), 0.42));
	s = max(s, step(abs(q.y - 0.52), 0.07) * step(abs(q.x), 0.6));
	float ink = max(border, s) * step(box, 0.98);
	float wear = smoothstep(0.28, 0.62, fbm(p * 0.45 + seed));
	return ink * wear;
}

void fragment() {
	float scale = card_size.x / 150.0;
	vec2 px = UV * card_size;
	vec2 p = px / scale;
	vec2 half_size = vec2(75.0, 120.0);
	vec2 c = p - half_size;
	float aa = 0.75 / scale;

	float d_outer = sd_round_box(c, half_size, radius);
	float d_frame = sd_round_box(c, half_size - wrap_w, max(radius - wrap_w * 0.55, 1.2));
	float d_inner = sd_round_box(c, half_size - wrap_w - hair_w, max(radius - wrap_w * 0.55 - hair_w, 0.8));

	// sumi lacquer wrap: deep, with a soft top-lit sheen and a faint polished inner lip
	float sheen = 0.06 * (1.0 - p.y / 240.0) + 0.03 * smoothstep(1.6, 0.0, abs(d_outer + 1.2));
	vec3 col = wrap_color.rgb + vec3(sheen * 0.9, sheen * 0.7, sheen * 0.75);
	col += (vnoise(p * 1.7 + seed) - 0.5) * 0.012;

	col = mix(col, rule_color.rgb, smoothstep(aa, -aa, d_frame));

	bool in_art = p.y < art_bottom - hair_w * 0.5;
	vec3 paper = in_art ? art_color.rgb : plate_color.rgb;
	float dark = kind == 1 ? 1.0 : 0.0;

	// washi: cloudy pulp + long mulberry fibres (lighter fibres on light paper, gold on indigo)
	float cloud = fbm(p * 0.09 + seed * 3.1) - 0.5;
	float fib = fibres(p + seed * 11.0);
	vec3 surf = paper * (1.0 + cloud * mix(0.055, 0.11, dark) * grain);
	surf = mix(surf, mix(paper * 1.045 + 0.015, paper + vec3(0.05, 0.04, 0.02), dark), fib * 0.55 * grain);
	surf *= 1.0 - (vnoise(p * 2.3 + seed) - 0.5) * 0.018 * grain;

	// gentle inner shadow under the frame
	float inset = -d_inner;
	surf *= 1.0 - 0.07 * smoothstep(3.0, 0.0, inset);

	if (in_art) {
		// soft vignette towards the frame: the blank illustration field reads as a recessed sheet
		float vig = smoothstep(0.0, 24.0, inset);
		surf *= mix(0.94, 1.0, vig);
	} else {
		if (p.y < banner_bottom) {
			surf *= mix(0.985, 1.06, dark);
		}
		if (kind != 1) {
			// lantern-lit edge warmth: a toasted amber glow creeping in from the plate edges
			float warm = smoothstep(16.0, 0.0, inset) * edge_warmth;
			warm += smoothstep(40.0, 0.0, 230.75 - p.y) * edge_warmth * 0.35;
			surf = mix(surf, surf * vec3(1.0, 0.9, 0.76), clamp(warm, 0.0, 1.0));
		}
		if (kind == 1) {
			float line_d = asanoha(p + vec2(seed * 5.0, 0.0), 15.0);
			float line = smoothstep(0.85, 0.25, line_d);
			// embossed: a lit hairline over a slightly darker groove
			float groove = smoothstep(1.6, 0.6, asanoha(p + vec2(seed * 5.0, 0.0) + vec2(0.0, 0.7), 15.0));
			surf = mix(surf, surf * 0.82, groove * asanoha_opacity * 0.9);
			surf = mix(surf, asanoha_color.rgb, line * asanoha_opacity);
		}
		if (kind == 2) {
			surf = mix(surf, hanko_color.rgb, hanko(p) * hanko_opacity);
		}
	}

	// the inner frame also rules the bottom edge of the illustration field
	float art_rule = smoothstep(hair_w * 0.5 + aa, hair_w * 0.5 - aa, abs(p.y - art_bottom));
	col = mix(col, surf, smoothstep(aa, -aa, d_inner) * (1.0 - art_rule));
	COLOR = vec4(col, smoothstep(aa, -aa, d_outer));
}
