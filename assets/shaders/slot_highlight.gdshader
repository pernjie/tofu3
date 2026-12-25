// Placement highlight drawn flat on the 3D street (Street3DView), so it hugs the terrace in
// perspective, is occluded by stalls and spirits in front of it and stays crisp at native
// resolution. One quad per board cell:
//   mode 0  slot pad / walkway tile: soft warm fill, inset rounded edge and hanafuda-plate
//           corner brackets (valid target, hovered target, invalid hover, aura range)
//   mode 1  Merge ring: pulsing double ellipse around a matching stall's base
// Unshaded, alpha-blended, never writes depth. MSAA cannot smooth shader-drawn edges, so every
// edge is anti-aliased from its screen derivative (fwidth): crisp, never stair-stepped, at any
// resolution and on the foreshortened top / bottom edges.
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

// Filled region x < 0 with an edge softened by `soft` (world / quad units), never sharper than
// one screen pixel (fw = fwidth of x).
float aa_fill(float x, float soft, float fw) {
	float s = max(soft, fw * 0.85);
	return 1.0 - smoothstep(-s, s, x);
}

// Stroke |x| <= half_w with edges softened by `soft`. A stroke thinner than ~1 screen pixel is
// drawn 1 px wide at proportionally lower opacity instead of breaking up into dashes.
float aa_stroke(float x, float half_w, float soft, float fw) {
	float s = max(soft, fw * 0.85);
	float hw = max(half_w, fw * 0.5);
	return (1.0 - smoothstep(hw - s, hw + s, abs(x))) * (half_w / hw);
}

void fragment() {
	vec2 p = (UV - 0.5) * quad_size;
	float a = 0.0;
	if (mode == 0) {
		vec2 h = quad_size * 0.5 - vec2(0.12);
		float d = box_sdf(p, h, 0.22);
		float fw = fwidth(d);
		// Same 50% widths and world-space softness as the authored look; the softness only
		// grows where it would be sharper than a pixel.
		float inside = aa_fill(d, 0.02, fw);
		float edge = aa_stroke(d + edge_px, edge_px * 0.5 + 0.015, 0.015, fw);
		// corner brackets: thicker strokes near each corner, along both edges
		vec2 c = abs(p) - (h - vec2(0.45));
		vec2 fc = max(fwidth(c), vec2(1e-6)) * 0.85;
		float corner = smoothstep(-fc.x, fc.x, c.x) * smoothstep(-fc.y, fc.y, c.y);
		float bracket = corner * aa_stroke(d + 0.1, 0.07, 0.02, fw);
		a = inside * fill_alpha * (0.85 + 0.15 * pulse) + edge * edge_alpha + bracket * min(edge_alpha + 0.25, 1.0);
	} else {
		vec2 q = p / (quad_size * 0.5);
		float r = length(q);
		float fr = fwidth(r);
		float ring1 = aa_stroke(r - (0.82 + 0.05 * pulse), 0.0325, 0.0175, fr);
		float ring2 = aa_stroke(r - (0.94 + 0.04 * pulse), 0.0225, 0.0125, fr);
		float glow = (1.0 - smoothstep(0.55, 0.98, r)) * fill_alpha;
		a = ring1 * edge_alpha + ring2 * edge_alpha * 0.55 + glow;
	}
	ALBEDO = tint.rgb;
	ALPHA = clamp(a, 0.0, 1.0) * tint.a;
}
