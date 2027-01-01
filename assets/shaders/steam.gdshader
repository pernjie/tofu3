// Rising cel-shaded steam / aroma wisps over the tofu wok (MultiMesh of unit quads).
// Port of steamFS (tofu-stall-study/src/02_shaders.js): five metaball puffs per wisp rise,
// grow and fade, cream lit side vs cool lavender shade with a soft ink rim and a warm base.
// Per instance: transform origin = wisp base (world), INSTANCE_CUSTOM.x = seed.
// wisp = true draws one soft curling ribbon instead of the puffs (a kettle's spout, the Barley
// Tea): it sways side to side as it rises, thinning and fading toward the top.
// The quad is camera-right aligned and world-up, x -1..1 * size.x / 2, y 0..size.y.
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, skip_vertex_transform;

#include "res://assets/shaders/edo_common.gdshaderinc"

uniform float anim_time = 0.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform vec2 size = vec2(0.62, 1.25);
uniform vec3 cream = vec3(0.98, 0.95, 0.9);
uniform vec3 shade = vec3(0.74, 0.71, 0.88);
uniform vec3 ink = vec3(0.42, 0.36, 0.58);
uniform vec3 warm = vec3(1.0, 0.6, 0.3);
uniform bool wisp = false;

varying vec2 v_q;
varying float v_seed;

void vertex() {
	vec3 base = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	vec2 corner = vec2(VERTEX.x * 2.0, VERTEX.y + 0.5);
	vec3 cam_right = normalize(INV_VIEW_MATRIX[0].xyz);
	vec3 wp = base + cam_right * (corner.x * size.x * 0.5) + vec3(0.0, corner.y * size.y, 0.0);
	VERTEX = (VIEW_MATRIX * vec4(wp, 1.0)).xyz;
	v_q = vec2(corner.x * size.x * 0.5, corner.y * size.y);
	v_seed = INSTANCE_CUSTOM.x;
}

void fragment() {
	float H = size.y;
	float d = 1e3;
	vec2 nc = vec2(0.0);
	float nr = 1.0;
	float best = 1e3;
	if (wisp) {
		// one ribbon: its centre line sways more as it rises, a travelling curl moving up it
		float yy = clamp(v_q.y / H, 0.0, 1.0);
		float amp = 0.02 + 0.07 * yy;
		float ph = v_q.y * 8.0 - anim_time * 1.7 + v_seed * 6.3;
		float cx = amp * sin(ph) + 0.05 * yy * sin(anim_time * 0.37 + v_seed);
		float slope = amp * 8.0 * cos(ph) + 0.07 / H * sin(ph);
		float w = mix(0.07, 0.045, yy) * smoothstep(0.0, 0.06, v_q.y);
		d = (abs(v_q.x - cx) - w) / sqrt(1.0 + slope * slope);
		nc = vec2(cx, v_q.y);
		nr = max(w, 1e-3);
		best = d;
	}
	for (int k = 0; k < (wisp ? 0 : 5); k++) {
		float fk = float(k);
		float ph = fract(anim_time * 0.21 + fk / 5.0 + v_seed * 0.37);
		vec2 c = vec2(sin(ph * 5.2 + v_seed * 6.3 + fk * 1.7) * 0.075 * (0.25 + ph), ph * H * 0.86 + 0.04);
		float alive = smoothstep(0.0, 0.14, ph) * (1.0 - smoothstep(0.62, 1.0, ph));
		float r = (0.05 + 0.1 * ph) * alive;
		float dk = length(v_q - c) - r;
		float hs = clamp(0.5 + 0.5 * (d - dk) / 0.045, 0.0, 1.0);
		d = mix(d, dk, hs) - 0.045 * hs * (1.0 - hs);
		if (dk < best) {
			best = dk;
			nc = c;
			nr = max(r, 1e-3);
		}
	}
	float aa = fwidth(d) + 1e-4;
	float inside = 1.0 - smoothstep(-aa, aa, d);
	if (inside < 0.004) {
		discard;
	}
	vec2 o = (v_q - nc) / nr;
	float kk = dot(o, normalize(vec2(-0.55, 0.85)));
	float lit = smoothstep(-0.26, -0.14, kk);
	vec3 col = mix(shade, cream, lit);
	// the puffs pick up the wok's warm glow at their base; the wisp stays cool and soft, so it never
	// reads as a flame at the spout
	col += (wisp ? 0.0 : 0.35) * warm * (1.0 - clamp(v_q.y / H, 0.0, 1.0));
	float rim = 1.0 - smoothstep(0.011 - aa, 0.011 + aa, -d);
	col = mix(col, ink, rim * 0.5);
	// the puffs fade over their top half; the wisp fades out sooner, so it is gone before it
	// reaches the eave
	float hf = 1.0 - (wisp ? smoothstep(0.3, 0.9, v_q.y / H) : smoothstep(0.55, 1.0, v_q.y / H));
	ALBEDO = edo_to_output(col);
	// the wisp fades in from the spout instead of starting solid
	float base_fade = wisp ? 0.75 * smoothstep(0.0, 0.3, v_q.y / H) : 1.0;
	ALPHA = inside * strength * 0.85 * hf * base_fade;
}
