// Ukiyo-e night sky: a Prussian-blue bokashi band over a beni-rose town glow (Hiroshige's
// graded skies), with faint woodblock grain. Velvety twilight / starlit-midnight backdrop.
//
// Port of skyFS (tofu-stall-study/src/02_shaders.js): deep indigo-violet gradient with a warm
// plum horizon, a faint distant market roofline with warm bokeh lanterns, a few stars at
// dusk and a starfield at midnight, soft vignette. Screen-space like the study: the sandbox
// feeds `horizon` (screen-uv height of the horizon from camera pitch + FOV) and `azim`.
// The screen uv is rebuilt from EYEDIR + the camera basis (SCREEN_UV is not usable in
// gl_compatibility sky shaders: it saturates to 1), so the sandbox also feeds cam_*.
shader_type sky;

float sky_h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Compatibility writes sky COLOR straight to the sRGB framebuffer (see edo_common);
// OUTPUT_IS_SRGB is not exposed to sky shaders, so the sandbox sets output_srgb from the
// active rendering method.
uniform bool output_srgb = true;

// Display colour -> output space, with the same deterministic +-0.5/255 pixel-position dither
// as edo_to_output (edo_common.gdshaderinc) so the dark gradient and vignette never band.
vec3 sky_to_output(vec3 c, vec2 frag) {
	float dither = (fract(52.9829189 * fract(dot(frag, vec2(0.06711056, 0.00583715)))) - 0.5) / 255.0;
	c = max(c, vec3(0.0)) + vec3(dither);
	if (output_srgb) {
		return c;
	}
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// 2D value noise for the woodblock grain.
float sky_n2(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(sky_h21(i), sky_h21(i + vec2(1.0, 0.0)), u.x),
			mix(sky_h21(i + vec2(0.0, 1.0)), sky_h21(i + vec2(1.0, 1.0)), u.x), u.y);
}

uniform float anim_time = 0.0;
uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
uniform float horizon = 0.55;
uniform float azim = 0.0;
uniform float aspect = 1.7778;
uniform vec3 cam_right = vec3(1.0, 0.0, 0.0);
uniform vec3 cam_up = vec3(0.0, 1.0, 0.0);
uniform vec3 cam_fwd = vec3(0.0, 0.0, -1.0);
uniform float tan_half_fov = 0.2679;
// 0 hides the built-in distant roofline + bokeh (scenes with their own skyline geometry).
uniform float roofline_strength = 1.0;

void sky() {
	if (AT_CUBEMAP_PASS) {
		COLOR = vec3(0.02, 0.018, 0.045);
	} else {
		float z = max(dot(EYEDIR, cam_fwd), 1e-4);
		vec2 ndc = vec2(dot(EYEDIR, cam_right) / (z * tan_half_fov * aspect), dot(EYEDIR, cam_up) / (z * tan_half_fov));
		vec2 uv = ndc * 0.5 + 0.5;
		float m = midnight_blend;
		float y = uv.y - horizon;
		// ukiyo-e bokashi: a band of Prussian blue (bero-ai) across the top, graded quickly down
		// to a pale washi-indigo, then a soft beni-rose glow over the town (deep plum at midnight).
		// Graded in bands like a printer's wiped block, not a smooth photographic sky.
		vec3 top = mix(vec3(0.070, 0.110, 0.270), vec3(0.028, 0.048, 0.150), m);
		vec3 mid = mix(vec3(0.200, 0.195, 0.355), vec3(0.090, 0.088, 0.215), m);
		vec3 low = mix(vec3(0.420, 0.240, 0.360), vec3(0.200, 0.120, 0.260), m);
		// the printer's wiped edge wanders a little across the block
		float edge = 0.32 + 0.025 * sin(uv.x * aspect * 2.1 + 0.7) + 0.012 * sin(uv.x * aspect * 5.3);
		vec3 col = mix(mid, top, smoothstep(edge - 0.16, edge + 0.1, y));
		col = mix(col, top * 0.82, smoothstep(edge + 0.25, edge + 0.6, y));
		col = mix(col, low, smoothstep(0.14, -0.06, y) * 0.85);
		col = mix(col, mix(vec3(0.13, 0.11, 0.23), vec3(0.075, 0.06, 0.17), m), smoothstep(-0.02, -0.35, y));
		// woodblock grain + washi fibres, whisper-faint (rides with the screen, never swims)
		vec2 gp = vec2(uv.x * aspect, uv.y);
		float grain = sky_n2(vec2(gp.x * 3.0, gp.y * 46.0)) * 0.6 + sky_n2(gp * vec2(90.0, 70.0)) * 0.4;
		col *= 1.0 + (grain - 0.5) * 0.07;

		// distant lantern street: rooftop silhouettes + warm bokeh
		float xs = uv.x * aspect + azim * 0.35;
		float roof = 0.055 + 0.035 * step(0.5, fract(xs * 1.7)) + 0.02 * sin(xs * 9.0) * step(0.6, fract(xs * 0.9 + 0.2));
		float in_roof = smoothstep(roof + 0.004, roof - 0.004, y) * smoothstep(-0.25, -0.05, y);
		col = mix(col, mix(vec3(0.15, 0.10, 0.24), vec3(0.08, 0.055, 0.16), m), in_roof * 0.75 * roofline_strength);
		vec3 bok = vec3(0.0);
		for (int i = 0; i < 9; i++) {
			float fi = float(i);
			vec2 c = vec2(fract(fi * 0.318 + 0.13) * 3.2 + fract(fi * 0.71) * 0.2, 0.02 + 0.05 * fract(fi * 0.57));
			float dx = mod(xs - c.x * aspect * 0.6 + 4.0, 2.2) - 1.1;
			float dd = length(vec2(dx, y - c.y));
			float r = 0.018 + 0.016 * fract(fi * 0.43);
			float flick = 0.85 + 0.15 * sin(anim_time * (1.3 + fi * 0.21) + fi);
			bok += vec3(1.0, 0.62, 0.30) * (1.0 - smoothstep(r * 0.4, r, dd)) * 0.30 * flick;
			bok += vec3(1.0, 0.55, 0.30) * exp(-dd * dd / (r * r * 9.0)) * 0.07;
		}
		col += bok * mix(0.8, 1.05, m) * roofline_strength;

		// stars: a few at dusk, a field at midnight
		vec2 sp = vec2(uv.x * aspect + azim * 0.12, uv.y) * 70.0;
		vec2 cell = floor(sp);
		float rnd = sky_h21(cell);
		float dens = mix(0.025, 0.09, m);
		if (rnd < dens && y > 0.04) {
			vec2 f = fract(sp) - vec2(sky_h21(cell + 1.7), sky_h21(cell + 3.1)) * 0.6 - 0.2;
			float tw = 0.55 + 0.45 * sin(anim_time * (1.5 + rnd * 9.0) + rnd * 40.0);
			float s = exp(-dot(f, f) * 160.0) * tw * smoothstep(0.04, 0.3, y);
			col += vec3(0.85, 0.88, 1.0) * s * mix(0.55, 1.0, m);
		}

		// soft vignette
		vec2 q = uv - 0.5;
		col *= 1.0 - dot(q * vec2(0.9, 1.1), q * vec2(0.9, 1.1)) * 0.65;
		COLOR = sky_to_output(col, FRAGCOORD.xy);
	}
}
