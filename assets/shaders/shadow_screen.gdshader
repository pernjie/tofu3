// Backlit warm-parchment shadow-puppet screen (Shadow Theatre hero prop).
//
// Port of puppetFS (tofu-stall-study/src/02_shaders.js): washi lit from behind with three
// faint panel seams, soft distant scenery (rolling hill, a tiered pine/pagoda silhouette,
// a cloud) and razor-sharp sumi-ink puppets on rods — a little horned qilin prancing and a
// dancing spirit from the guests' family — all SDF with screen-space AA, so the single quad
// stays crisp at any zoom with zero z-fighting.
//   Active / Busy: show = 1 (puppets up).  Empty: show = 0 — the puppets drop below the
//   frame and only the quiet pine/pagoda scenery remains; glow dims.
// UV: (0,0) bottom-left .. (1,1) top-right of the screen (Screen node in stall_theatre.glb).
shader_type spatial;
render_mode unshaded, cull_back, depth_draw_opaque;

#include "res://assets/shaders/edo_common.gdshaderinc"

uniform float anim_time = 0.0;
uniform float glow : hint_range(0.0, 1.5) = 1.0;
// 0..1: the stall can't take a guest now (full): the screen goes dark toward closed_glow
uniform float closed : hint_range(0.0, 1.0) = 0.0;
uniform float closed_glow = 0.3;
uniform float show : hint_range(0.0, 1.0) = 1.0;
uniform float aspect = 1.45;
uniform vec3 paper_a = vec3(0.9, 0.55, 0.24);
uniform vec3 paper_b = vec3(1.0, 0.9, 0.62);
uniform vec3 ink = vec3(0.1, 0.055, 0.085);

float h12(vec2 p) {
	p = fract(p * vec2(234.34, 435.345));
	p += dot(p, p + 34.23);
	return fract(p.x * p.y);
}

float vn2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(h12(i), h12(i + vec2(1.0, 0.0)), u.x), mix(h12(i + vec2(0.0, 1.0)), h12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float sd_cap(vec2 p, vec2 a, vec2 b, float r) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h) - r;
}

float sd_ell(vec2 p, vec2 r) {
	return (length(p / r) - 1.0) * min(r.x, r.y);
}

float smin(float a, float b, float k) {
	float h = clamp(0.5 + 0.5 * (b - a) / k, 0.0, 1.0);
	return mix(b, a, h) - k * h * (1.0 - h);
}

vec2 rot2(vec2 p, float a) {
	float c = cos(a);
	float s = sin(a);
	return vec2(c * p.x - s * p.y, s * p.x + c * p.y);
}

float leg(vec2 p, vec2 hip, float a, float len) {
	vec2 knee = hip + vec2(sin(a), -cos(a)) * len * 0.55;
	vec2 foot = knee + vec2(sin(a * 0.4), -cos(a * 0.4)) * len * 0.5;
	return min(sd_cap(p, hip, knee, 0.075), sd_cap(p, knee, foot, 0.06));
}

// little horned qilin, facing -x (local units: body ~1.3 long)
float qilin(vec2 p, float t) {
	float d = sd_ell(p, vec2(0.6, 0.29));
	d = smin(d, sd_cap(p, vec2(-0.4, 0.08), vec2(-0.6, 0.45), 0.15), 0.08);
	d = smin(d, sd_ell(p - vec2(-0.72, 0.55), vec2(0.24, 0.17)), 0.06);
	d = smin(d, sd_cap(p, vec2(-0.8, 0.5), vec2(-1.02, 0.45), 0.085), 0.04);
	d = min(d, sd_cap(p, vec2(-0.64, 0.68), vec2(-0.5, 1.0), 0.042));
	d = min(d, sd_cap(p, vec2(-0.56, 0.86), vec2(-0.4, 0.92), 0.032));
	d = min(d, sd_cap(p, vec2(-0.78, 0.69), vec2(-0.74, 1.02), 0.042));
	d = min(d, sd_cap(p, vec2(-0.76, 0.88), vec2(-0.88, 0.97), 0.03));
	for (int i = 0; i < 4; i++) {
		float fi = float(i);
		vec2 c = vec2(-0.5 + 0.27 * fi, 0.3 + 0.05 * sin(fi * 2.1));
		d = smin(d, length(p - c) - 0.1, 0.05);
	}
	float sw = sin(t * 4.2);
	d = smin(d, leg(p, vec2(-0.38, -0.12), 0.38 * sw, 0.6), 0.05);
	d = smin(d, leg(p, vec2(-0.22, -0.12), -0.38 * sw, 0.6), 0.05);
	d = smin(d, leg(p, vec2(0.3, -0.12), -0.34 * sw, 0.6), 0.05);
	d = smin(d, leg(p, vec2(0.46, -0.12), 0.34 * sw, 0.6), 0.05);
	float tw = 0.08 * sin(t * 3.1);
	d = smin(d, sd_cap(p, vec2(0.52, 0.1), vec2(0.82, 0.28 + tw), 0.055), 0.04);
	d = min(d, sd_cap(p, vec2(0.82, 0.28 + tw), vec2(0.9, 0.52 + tw), 0.05));
	d = min(d, sd_ell(p - vec2(0.8, 0.62 + tw), vec2(0.13, 0.09)));
	// punched filigree: eye, swirl crescent, dots
	float holes = length(p - vec2(-0.75, 0.59)) - 0.042;
	float cres = max(length(p - vec2(0.02, 0.02)) - 0.14, -(length(p - vec2(0.07, 0.07)) - 0.12));
	holes = min(holes, cres);
	holes = min(holes, length(p - vec2(0.33, 0.02)) - 0.045);
	holes = min(holes, length(p - vec2(-0.25, 0.0)) - 0.04);
	return max(d, -holes);
}

// dancing spirit: dome head, scalloped cloak, waving arms, punched eyes + smile
float dancer(vec2 p, float t) {
	float d = length(p - vec2(0.0, 0.3)) - 0.42;
	vec2 pc = p - vec2(0.0, -0.1);
	pc.x /= 1.0 + 0.45 * clamp(-pc.y * 1.6, 0.0, 1.0);
	float cloak = sd_ell(pc, vec2(0.42, 0.56));
	float hem_y = -0.56 + 0.075 * cos(p.x * 13.0 + t * 3.0);
	cloak = max(cloak, hem_y - p.y);
	d = smin(d, cloak, 0.1);
	float w = sin(t * 3.2);
	d = smin(d, sd_cap(p, vec2(-0.34, 0.0), vec2(-0.74, 0.32 + 0.16 * w), 0.1), 0.05);
	d = smin(d, sd_cap(p, vec2(0.34, 0.0), vec2(0.74, 0.32 - 0.16 * w), 0.1), 0.05);
	float eyes = min(sd_ell(p - vec2(-0.15, 0.36), vec2(0.06, 0.09)), sd_ell(p - vec2(0.15, 0.36), vec2(0.06, 0.09)));
	float mouth = max(length(p - vec2(0.0, 0.22)) - 0.07, -(p.y - 0.2));
	return max(d, -min(eyes, mouth));
}

void fragment() {
	vec2 uv = UV;
	vec2 p = vec2(uv.x * aspect, uv.y);
	float t = anim_time;
	// backlit washi: hot lamp behind the lower centre
	vec2 lc = vec2(0.5 * aspect, 0.42);
	float hot = exp(-dot(p - lc, p - lc) * 1.5);
	vec3 col = mix(paper_a, paper_b, hot);
	float fib = vn2(p * vec2(70.0, 9.0)) * 0.6 + vn2(p * vec2(14.0, 46.0)) * 0.4;
	col *= 0.94 + 0.1 * fib;
	// three washi panels: faint seams
	float sx = min(abs(uv.x - 1.0 / 3.0), abs(uv.x - 2.0 / 3.0)) * aspect;
	col *= 1.0 - 0.16 * (1.0 - smoothstep(0.0, 0.005 + fwidth(sx), sx));
	vec2 e = min(uv, 1.0 - uv);
	col *= 0.7 + 0.3 * smoothstep(0.0, 0.2, min(e.x * aspect, e.y));
	col *= mix(0.6, 1.1, glow) * mix(1.0, closed_glow, closed);

	// soft distant scenery: hill, tiered pine / pagoda, cloud (further from the paper -> softer)
	float hill = p.y - (0.12 + 0.035 * sin(p.x * 4.6 + 0.6) + 0.018 * sin(p.x * 12.0));
	float pag = sd_cap(p, vec2(0.3, 0.1), vec2(0.3, 0.52), 0.035);
	for (int i = 0; i < 3; i++) {
		float fi = float(i);
		float y = 0.24 + fi * 0.12;
		float wv = 0.14 - fi * 0.03;
		pag = min(pag, max(abs(p.x - 0.3) - wv + (p.y - y) * 1.4, abs(p.y - y - 0.02) - 0.022));
	}
	float cloud = min(sd_ell(p - vec2(1.12, 0.86), vec2(0.16, 0.045)), sd_ell(p - vec2(1.22, 0.9), vec2(0.1, 0.05)));
	float scen = min(min(hill, pag), cloud);
	float soft = 1.0 - smoothstep(-0.008, 0.012, scen);
	col = mix(col, mix(col, ink, 0.55), soft * (step(scen, hill + 1e-5) * 0.35 + 0.4));

	// puppets on rods (razor-sharp against the paper)
	float drop = 1.0 - show;
	vec2 qc = vec2(1.2 + 0.04 * sin(t * 0.45), 0.36 + 0.03 * sin(t * 2.1) - drop);
	float s1 = 0.21;
	float d_q = qilin((p - qc) / s1, t) * s1;
	vec2 dc = vec2(0.76 + 0.04 * sin(t * 0.9), 0.52 + 0.045 * sin(t * 1.8) - drop);
	float s2 = 0.2;
	float sway = 0.2 * sin(t * 1.25);
	float d_d = dancer(rot2((p - dc) / s2, -sway), t) * s2;
	float rr = 0.0045;
	float rods = sd_cap(p, qc + vec2(0.0, -0.02), vec2(qc.x + 0.06, -0.05), rr);
	rods = min(rods, sd_cap(p, qc + vec2(-0.18, 0.13), vec2(qc.x - 0.1, -0.05), rr));
	vec2 dh = dc + rot2(vec2(0.0, -0.5), sway) * s2;
	rods = min(rods, sd_cap(p, dh, vec2(dc.x - 0.03, -0.05), rr));
	vec2 da = dc + rot2(vec2(0.74, 0.32 - 0.16 * sin(t * 3.2)), sway) * s2;
	rods = min(rods, sd_cap(p, da, vec2(da.x + 0.08, -0.05), rr));
	float d = min(min(d_q, d_d), rods);
	float aa = fwidth(d) * 0.85 + 1e-5;
	float ink_a = (1.0 - smoothstep(-aa, aa, d)) * smoothstep(0.0, 0.25, show);
	float pen = (1.0 - smoothstep(0.0, 0.03, d)) * 0.2 * show;
	col *= 1.0 - pen;
	col = mix(col, ink, ink_a);
	ALBEDO = edo_to_output(col);
}
