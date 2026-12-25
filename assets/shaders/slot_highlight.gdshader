// Placement highlight drawn flat on the 3D street (Street3DView), so it hugs the terrace in
// perspective, is occluded by stalls and spirits in front of it and stays crisp at native
// resolution. One quad per board cell:
//   mode 0  slot pad / walkway tile: soft warm fill, inset rounded edge and hanafuda-plate
//           corner brackets (valid target, hovered target, invalid hover, aura range)
//   mode 1  Merge ring: pulsing double ellipse around a matching stall's base
// Unshaded, alpha-blended, never writes depth.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled;

uniform vec4 tint : source_color = vec4(0.99, 0.86, 0.6, 1.0);
uniform int mode = 0;
uniform float fill_alpha = 0.1;
uniform float edge_alpha = 0.6;
uniform float edge_px = 0.035;
uniform float pulse = 0.0;
// Quad size in world units (aspect-correct edges and brackets).
uniform vec2 quad_size = vec2(3.6, 2.6);

float box_sdf(vec2 p, vec2 half_size, float r) {
	vec2 q = abs(p) - half_size + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 p = (UV - 0.5) * quad_size;
	float a = 0.0;
	if (mode == 0) {
		vec2 h = quad_size * 0.5 - vec2(0.12);
		float d = box_sdf(p, h, 0.22);
		float inside = 1.0 - smoothstep(-0.02, 0.02, d);
		float edge = 1.0 - smoothstep(edge_px * 0.5, edge_px * 0.5 + 0.03, abs(d + edge_px));
		// corner brackets: thicker strokes near each corner, along both edges
		vec2 c = abs(p) - (h - vec2(0.45));
		float corner = step(0.0, c.x) * step(0.0, c.y);
		float bracket = corner * (1.0 - smoothstep(0.05, 0.09, abs(d + 0.1)));
		a = inside * fill_alpha * (0.85 + 0.15 * pulse) + edge * edge_alpha + bracket * min(edge_alpha + 0.25, 1.0);
	} else {
		vec2 q = p / (quad_size * 0.5);
		float r = length(q);
		float ring1 = 1.0 - smoothstep(0.015, 0.05, abs(r - (0.82 + 0.05 * pulse)));
		float ring2 = 1.0 - smoothstep(0.01, 0.035, abs(r - (0.94 + 0.04 * pulse)));
		float glow = (1.0 - smoothstep(0.55, 0.98, r)) * fill_alpha;
		a = ring1 * edge_alpha + ring2 * edge_alpha * 0.55 + glow;
	}
	ALBEDO = tint.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * tint.a;
}
