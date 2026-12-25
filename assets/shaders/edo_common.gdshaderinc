// Edo night-market 2.5D toon finish — shared helpers (gl_compatibility safe).
//
// Every Edo shader computes colour in DISPLAY space exactly like the locked
// WebGL studies (tofu-stall-study/src/02_shaders.js) and hands it to Godot only at
// the very end (edo_to_output). The Compatibility renderer writes ALBEDO straight to
// the sRGB framebuffer (OUTPUT_IS_SRGB), so display colour passes through as-is;
// Forward+ / Mobile work in linear and encode sRGB on output, so it is linearised
// there. Opaque surfaces therefore match the studies 1:1 on every renderer.

// Anti-aliased band edge (narrow smoothstep scaled by the screen derivative). Fragment only.
float edo_band(float x, float e) {
	float w = fwidth(x) * 0.9 + 0.006;
	return smoothstep(e - w, e + w, x);
}

float edo_band_soft(float x, float e, float extra) {
	float w = fwidth(x) * 0.9 + 0.006 + extra;
	return smoothstep(e - w, e + w, x);
}

// Stable object/world-space value noise (rides with the surface, never swims).
float edo_h13(vec3 p) {
	p = fract(p * 0.1031);
	p += dot(p, p.zyx + 31.32);
	return fract((p.x + p.y) * p.z);
}

float edo_vnoise3(vec3 p) {
	vec3 i = floor(p);
	vec3 f = fract(p);
	vec3 u = f * f * (3.0 - 2.0 * f);
	float a = mix(mix(edo_h13(i), edo_h13(i + vec3(1.0, 0.0, 0.0)), u.x),
			mix(edo_h13(i + vec3(0.0, 1.0, 0.0)), edo_h13(i + vec3(1.0, 1.0, 0.0)), u.x), u.y);
	float b = mix(mix(edo_h13(i + vec3(0.0, 0.0, 1.0)), edo_h13(i + vec3(1.0, 0.0, 1.0)), u.x),
			mix(edo_h13(i + vec3(0.0, 1.0, 1.0)), edo_h13(i + vec3(1.0, 1.0, 1.0)), u.x), u.y);
	return mix(a, b, u.z);
}

float edo_h21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

// Display-space (sRGB-encoded) colour -> the renderer's output space.
vec3 edo_to_output(vec3 c) {
	c = max(c, vec3(0.0));
	if (OUTPUT_IS_SRGB) {
		return c;
	}
	return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// Spirit cloak deformation (keep in sync with LookdevSpirit + the v3 study's DEFORM chunk).
// Weight 0 over head/face/shoulders (rock steady) -> 1 at the hem lip. All in body units.
//   hem: x billow, y lobe flutter, z speed, w enable.  trail: hem trails behind travel.
vec3 edo_form_deform(vec3 p, float w, float s, float th, float t_now, vec4 hem, vec3 trail, float phase) {
	if (w <= 0.0) {
		return p;
	}
	float w2 = w * w;
	float w3 = w2 * w;
	vec3 off = vec3(0.0);
	if (hem.w > 0.5) {
		float t = t_now * hem.z + phase;
		vec3 radial = vec3(sin(th), 0.0, cos(th));
		vec3 tang = vec3(cos(th), 0.0, -sin(th));
		float bil = sin(th * 2.0 - t * 1.3 + s * 1.7) * 0.55
				+ sin(th * 3.0 + t * 1.9 + 0.8) * 0.30
				+ sin(s * 8.0 - t * 3.1 + th) * 0.15;
		float fl = sin(t * 2.3 + th * 2.0) * 0.6 + sin(t * 3.6 - th * 3.0 + 1.1) * 0.4;
		float sw = sin(t * 1.15 + s * 2.4) * 0.7 + sin(t * 1.9 - s * 3.1 + 0.6) * 0.3;
		off += radial * (bil * hem.x * w2);
		off += tang * (sw * hem.x * 0.9 * w3);
		off.y += fl * hem.y * w3;
	}
	off += trail * (w2 * (0.55 + 0.45 * w));
	return p + off;
}
