// Edo Night-Market 2.5D Toon (pass 1) — locked look-dev finish for stalls, lanterns and spirits.
//
// Port of the locked WebGL studies' fragment shaders (tofu-stall-study/src/02_shaders.js:
// stallFS, bodyFS, toonFS). The cool moonlit key, ambient and shadow
// tint are computed here (EMISSION); every warm lantern / interior light is a real Godot
// OmniLight3D (src/street3d/street_lights.gd) that light() turns into banded toon pools on
// ALBEDO, so light spills across stalls, spirits and props with no hand-fed light lists:
//   · 2–3 stepped cel bands with a soft rounded form shadow (no hard vertical creases)
//   · watercolour pigment pool riding the cel terminator + washi paper wash in the shadow
//     band only (lit surfaces stay clean; no halftone dots)
//   · warm amber/peach lantern rim-bleed on lantern-facing edges vs cool twilight indigo
//   · frosted washi hem glow for spirits (toon_mode = SPIRIT)
//   · emissive channels: interior glow, embers, lantern paper, diegetic pips, gold leaf
//   · midnight_blend: 0 = Dusk Lantern, 1 = Midnight (cooler, deeper ambient; warmer,
//     stronger lantern pools)
// Pair with edo_outline.gdshader as next_pass.
//
// Mesh channels (tools/blender/edo_geo.py): COLOR = rgb + emissive, UV2 = (material code,
// ink weight), UV.x = pip index. Spirit body: UV = (gradient t, spine s), UV2.x = cloak
// deform weight, COLOR.r = silk fold. Face ink shells: COLOR = ink rgb + emissive.
shader_type spatial;
render_mode cull_disabled, depth_draw_opaque, ambient_light_disabled;

#include "res://assets/shaders/edo_common.gdshaderinc"

// 0 = stall / prop (stallFS) · 1 = spirit body + arms (bodyFS) · 2 = flat face ink (toonFS)
uniform int toon_mode : hint_range(0, 2) = 0;
uniform float midnight_blend : hint_range(0.0, 1.0) = 0.0;
// Deterministic animation clock (the sandbox freezes it for screenshot capture).
uniform float anim_time = 0.0;

group_uniforms key_light;
uniform vec3 key_dir_dusk = vec3(0.5, 0.74, 0.52);
uniform vec3 key_dir_midnight = vec3(0.46, 0.78, 0.5);

group_uniforms stall_finish;
uniform vec3 env_ambient_dusk = vec3(0.4, 0.36, 0.6);
uniform vec3 env_ambient_midnight = vec3(0.27, 0.25, 0.5);
uniform vec3 env_key_dusk = vec3(0.36, 0.34, 0.5);
uniform vec3 env_key_midnight = vec3(0.2, 0.21, 0.4);
uniform vec3 sky_fill_dusk = vec3(0.2, 0.2, 0.34);
uniform vec3 sky_fill_midnight = vec3(0.14, 0.16, 0.32);
uniform vec3 env_shadow_dusk = vec3(0.82, 0.78, 1.0);
uniform vec3 env_shadow_midnight = vec3(0.76, 0.74, 1.0);
uniform vec3 pool_tone_dusk = vec3(0.66, 0.58, 0.86);
uniform vec3 pool_tone_midnight = vec3(0.6, 0.54, 0.86);
uniform float env_pool_dusk = 0.85;
uniform float env_pool_midnight = 0.95;
uniform vec3 env_rim_dusk = vec3(1.0, 0.72, 0.45);
uniform vec3 env_rim_midnight = vec3(1.0, 0.66, 0.4);

group_uniforms stall_lights;
// Real Godot lights (warm pools) on this material, and the HDR lift on glowing surfaces
// (interiors, embers, chochin paper, pips) so only they cross the glow threshold.
uniform float light_gain = 0.62;
uniform float emissive_hdr = 1.0;
// x interior glow · y hot coals · z lantern paper
uniform vec3 glow = vec3(1.0, 1.0, 1.0);
// 0..1: a stall no guest can use now (full, out of stock): its glowing interior panels and coals
// go dark, toward closed_glow of their lit colour (the same level on every stall)
uniform float closed : hint_range(0.0, 1.0) = 0.0;
uniform float closed_glow = 0.3;
uniform float pip_lit = 5.0;
uniform vec3 pip_on = vec3(1.0, 0.9, 0.62);
uniform vec3 pip_off = vec3(0.16, 0.1, 0.09);
// Soft guest contact shadow on upward faces (stage deck): xz, radius, alpha; at height guest_shadow_y.
uniform vec4 guest_shadow = vec4(0.0, 0.0, 1.0, 0.0);
uniform float guest_shadow_y = -10.0;

group_uniforms spirit_finish;
uniform vec3 spirit_key_dusk = vec3(1.0, 0.985, 0.965);
uniform vec3 spirit_key_midnight = vec3(0.93, 0.94, 1.0);
uniform vec3 shadow_tint_dusk = vec3(0.77, 0.72, 0.95);
uniform vec3 shadow_tint_midnight = vec3(0.7, 0.66, 0.95);
uniform vec3 rim_color_dusk = vec3(0.78, 0.95, 1.0);
uniform vec3 rim_color_midnight = vec3(0.66, 0.92, 1.0);
uniform float rim_strength_dusk = 0.36;
uniform float rim_strength_midnight = 0.55;
uniform vec3 rim_warm_dusk = vec3(1.0, 0.74, 0.5);
uniform vec3 rim_warm_midnight = vec3(1.0, 0.68, 0.42);
uniform vec3 pool_color_dusk = vec3(0.74, 0.62, 0.86);
uniform vec3 pool_color_midnight = vec3(0.7, 0.58, 0.84);
uniform vec3 pool_ink_dusk = vec3(0.36, 0.27, 0.52);
uniform vec3 pool_ink_midnight = vec3(0.3, 0.22, 0.48);
uniform float pool_strength_dusk = 0.9;
uniform float pool_strength_midnight = 0.95;
uniform vec3 hem_glow_dusk = vec3(0.93, 0.9, 1.0);
uniform vec3 hem_glow_midnight = vec3(0.86, 0.9, 1.0);
uniform float hem_glow_strength_dusk = 0.9;
uniform float hem_glow_strength_midnight = 1.25;
// Pastel moonlight body: ice-blue crown -> periwinkle -> lavender hem.
uniform vec3 col_top = vec3(0.839, 0.949, 1.0);
uniform vec3 col_mid = vec3(0.765, 0.784, 1.0);
uniform vec3 col_bot = vec3(0.678, 0.624, 0.953);

group_uniforms spirit_rig;
// true on the Body mesh: cloak deformation + soft egg-proxy shading normal.
uniform bool spirit_body = false;
uniform float rig_scale = 0.66;
uniform float rig_origin_y = -1.3357;
uniform vec4 hem = vec4(0.036, 0.036, 1.0, 1.0);
uniform vec3 trail = vec3(0.0, 0.02, -0.03);
uniform float phase = 0.0;
// Spirit critters: the wisp wave (edo_wisp_wave); 0 for guests.
uniform float wisp_wave = 0.0;
uniform float wisp_rate = 1.0;
group_uniforms;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;
varying vec3 v_light_nrm;
varying vec3 v_obj;
// fragment -> light(): how much the surface takes warm light (0 on glowing / ink surfaces).
varying float v_recv;
varying float v_far;

vec3 mb3(vec3 dusk, vec3 night) {
	return mix(dusk, night, midnight_blend);
}

float mb1(float dusk, float night) {
	return mix(dusk, night, midnight_blend);
}

void vertex() {
	vec3 p = VERTEX;
	vec3 light_n = NORMAL;
	v_obj = VERTEX;
	if (toon_mode == 1 && spirit_body) {
		vec3 pb = VERTEX / rig_scale + vec3(0.0, rig_origin_y, 0.0);
		vec3 pd = edo_form_deform(pb, UV2.x, UV.y, atan(pb.x, pb.z), anim_time, hem, trail, phase);
		pd = edo_wisp_wave(pd, UV2.x, UV.y, anim_time + phase, wisp_wave, wisp_rate);
		p = (pd - vec3(0.0, rig_origin_y, 0.0)) * rig_scale;
		// Anime normal transfer from a smooth vertical capsule-egg: the cel terminator sweeps
		// as one clean painted curve instead of kinking at the shoulder or the hem lobes.
		float py = clamp(pb.y, -0.95, 0.05);
		vec3 egg_r = vec3(0.80, 0.80, 0.76);
		vec3 proxy_n = normalize((pb - vec3(0.0, py, 0.0)) / (egg_r * egg_r));
		proxy_n = normalize(mix(proxy_n, normalize(pb - vec3(0.0, -0.45, 0.0)), 0.35));
		light_n = normalize(mix(NORMAL, proxy_n, 0.86));
		v_obj = pb;
	}
	VERTEX = p;
	v_world_pos = (MODEL_MATRIX * vec4(p, 1.0)).xyz;
	v_world_nrm = (MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz;
	v_light_nrm = (MODEL_MATRIX * vec4(light_n, 0.0)).xyz;
}

vec3 shade_stall(vec3 N, vec3 V, vec3 key_dir, vec4 vcol, vec2 uv, vec2 uv2, vec3 cam, inout float o_recv, inout float o_far) {
	vec3 base = vcol.rgb;
	float emis = vcol.a;
	float mat = floor(uv2.x + 0.5);
	vec3 ambient = mb3(env_ambient_dusk, env_ambient_midnight);
	vec3 key_col = mb3(env_key_dusk, env_key_midnight);
	vec3 shadow_tint = mb3(env_shadow_dusk, env_shadow_midnight);
	float n_a = edo_vnoise3(v_world_pos * 2.7 + 1.7);
	float n_b = edo_vnoise3(v_world_pos * 6.9 + 4.2);
	float far = smoothstep(10.0, 21.0, length(cam - v_world_pos));

	// cool twilight key: crisp cel band + small highlight band
	float ndl = dot(N, key_dir) + (n_a - 0.5) * 0.07;
	float lit = edo_band(ndl, 0.03);
	float hi = edo_band(ndl, 0.62);
	vec3 col = base * (ambient * shadow_tint + key_col * (lit * 0.82 + hi * 0.18));
	if (mat == 6.0) {
		// cloth: a soft, wide terminator and no highlight band, so fabric reads matte
		col = base * (ambient * shadow_tint + key_col * smoothstep(-0.12, 0.4, ndl) * 0.84);
	}
	col += base * mb3(sky_fill_dusk, sky_fill_midnight) * smoothstep(-0.3, 1.0, N.y) * 0.3;
	// washi paper wash inside the shadow only
	float wash = n_a * 0.55 + n_b * 0.45;
	col *= 1.0 + (wash - 0.5) * 0.1 * (1.0 - lit);
	// watercolour pigment pool riding the cel terminator
	float te = (ndl - 0.03) / (0.12 + 0.04 * n_b);
	float pool = exp(-te * te) * (0.8 + 0.4 * n_a) * mb1(env_pool_dusk, env_pool_midnight);
	col = mix(col, col * mb3(pool_tone_dusk, pool_tone_midnight), clamp(pool, 0.0, 1.0) * (0.5 + 0.15 * far));
	// rich dark sumi under eaves / bases
	float under = smoothstep(0.05, -0.9, N.y);
	col *= 1.0 - 0.32 * under;

	// warm interior / lantern pools + rim-bleed come from real lights in light()
	float fr = 1.0 - clamp(dot(N, V), 0.0, 1.0);
	float recv = 1.0;
	if (mat == 1.0) {
		// interior stage-box glow panels
		vec3 e = base * (0.42 + 0.78 * glow.x) * (0.93 + 0.12 * n_a) * mix(1.0, emissive_hdr, 0.35);
		e *= mix(1.0, closed_glow, closed);
		float k = clamp(emis * (0.35 + 0.75 * glow.x), 0.0, 1.0);
		// a closed stall's pale panels darken all over, not only their glow
		col = mix(col * mix(1.0, closed_glow, closed), e, k);
		recv = 1.0 - k;
	} else if (mat == 2.0) {
		// charcoal / sizzling oil: flickering ember glow
		float fl = 0.82 + 0.18 * sin(anim_time * 8.0 + v_world_pos.x * 17.0 + n_b * 6.0);
		vec3 e = base * (0.25 + 1.05 * glow.y * fl) * emissive_hdr * mix(1.0, closed_glow, closed);
		float k = clamp(emis * (0.25 + 0.9 * glow.y), 0.0, 1.0);
		col = mix(col, e, k);
		recv = 1.0 - k;
	} else if (mat == 3.0) {
		// chochin paper: translucent, brightest facing the viewer
		float face = clamp(dot(N, V), 0.0, 1.0);
		vec3 e = base * (0.78 + 0.32 * face) * (0.85 + 0.25 * glow.z) * emissive_hdr;
		col = mix(col, e, emis);
		recv = 1.0 - emis;
	} else if (mat == 4.0) {
		// diegetic pip lens: lit golden glow, or a hollow dark recess. A model's own lenses are lit
		// by index (UV.x <= pip_lit); the shared markers (stall_markers.gd) carry their state in
		// UV.y: 1 lit, 2 dim (refilling while the stall restocks), 3 gold (stands for 5), 4 dark
		float state = uv.y;
		float on = state < 0.5 ? step(uv.x, pip_lit + 0.5) : float(state < 1.5 || (state > 2.5 && state < 3.5));
		float dim = float(state > 1.5 && state < 2.5);
		float gold = float(state > 2.5 && state < 3.5);
		float face = clamp(dot(N, V), 0.0, 1.0);
		vec3 c_on = (pip_on * (0.95 + 0.25 * smoothstep(0.55, 0.95, face)) + vec3(0.18) * edo_band(face, 0.9))
				* mix(1.0, emissive_hdr, 0.7);
		// gold: a deep, saturated gold, clearly warmer than a lit lens's pale white
		c_on = mix(c_on, vec3(1.0, 0.56, 0.08) * (0.95 + 0.3 * face) * mix(1.0, emissive_hdr, 0.8), gold);
		vec3 c_off = pip_off * (0.7 + 0.5 * lit);
		// a shared marker's empty place: a cool near-black, so stage light never warms it toward
		// the restock amber
		c_off = mix(c_off, vec3(0.05, 0.05, 0.065) * (0.8 + 0.3 * lit), float(state > 3.5));
		col = mix(c_off, c_on, on);
		// dim: a soft amber, clearly warmer than an empty dark lens and far below a lit one
		col = mix(col, pip_on * vec3(1.0, 0.62, 0.3) * (0.55 + 0.2 * face), dim);
		recv = 0.35 * (1.0 - max(on, dim)) * float(state < 3.5);
	} else if (mat == 5.0) {
		// gold leaf / brass: toon metal glint
		vec3 H = normalize(key_dir + V);
		float sp = edo_band(dot(N, H), 0.88);
		col += vec3(1.0, 0.9, 0.65) * sp * 0.32;
		col += base * edo_band(fr, 0.6) * 0.18;
		col = mix(col, base * 0.95, emis);
		recv = 1.35 * (1.0 - emis);
	} else {
		col = mix(col, base, emis);
		recv = 1.0 - emis;
	}
	if (guest_shadow.w > 0.0) {
		vec2 gq = (v_world_pos.xz - guest_shadow.xy) / vec2(guest_shadow.z, guest_shadow.z * 0.8);
		float gs = (1.0 - smoothstep(0.2, 1.0, length(gq))) * guest_shadow.w;
		gs *= smoothstep(0.6, 0.9, N.y) * (1.0 - smoothstep(0.03, 0.09, abs(v_world_pos.y - guest_shadow_y)));
		col *= 1.0 - gs;
		recv *= 1.0 - gs;
	}
	o_recv = recv;
	o_far = far;
	return col;
}

vec3 shade_spirit(vec3 N, vec3 V, vec3 key_dir, bool front, vec4 vcol, vec2 uv, vec2 uv2, vec3 cam, inout float o_recv, inout float o_far) {
	vec3 key_col = mb3(spirit_key_dusk, spirit_key_midnight);
	vec3 shadow_tint = mb3(shadow_tint_dusk, shadow_tint_midnight);
	vec3 glow_col = mb3(hem_glow_dusk, hem_glow_midnight);
	float glow_strength = mb1(hem_glow_strength_dusk, hem_glow_strength_midnight);
	float g = clamp(uv.x, 0.0, 1.0);
	float tail = spirit_body ? uv2.x : 0.0;
	float fold_amt = spirit_body ? vcol.r : 0.0;

	vec3 base = mix(col_top, col_mid, smoothstep(0.08, 0.5, g));
	base = mix(base, col_bot, smoothstep(0.45, 0.95, g));

	// soft rounded form shadow: a smooth, soft-edged terminator that wraps the volume
	float n_a = edo_vnoise3(v_obj * 2.3 + 2.7);
	float n_b = edo_vnoise3(v_obj * 5.1 + 9.1);
	vec3 NL = normalize(v_light_nrm);
	if (!front) {
		NL = -NL;
	}
	float ndl = dot(NL, key_dir) + (n_a - 0.5) * 0.025;
	float lit = smoothstep(-0.02, 0.24, ndl);
	lit = mix(lit, lit * lit * (3.0 - 2.0 * lit), 0.5);
	float mid = 1.0 - smoothstep(0.2, 0.5, ndl);
	float hi = smoothstep(0.78, 0.92, ndl);
	float sh = 1.0 - lit;
	float deep = smoothstep(0.05, -0.6, ndl);

	// modest lavender shadow wash + faint washi paper tone (shadow band only)
	float far = smoothstep(9.0, 18.0, length(cam - v_world_pos));
	vec3 tint = mix(shadow_tint, vec3(1.0), 0.18 - 0.1 * far);
	vec3 shadow_col = base * tint * (1.0 - 0.05 * deep);
	float wash = n_a * 0.55 + n_b * 0.45;
	shadow_col *= 1.0 + (wash - 0.5) * 0.06;
	vec3 col = mix(shadow_col, base * key_col, lit);
	col = mix(col, col * mix(tint, vec3(1.0), 0.6), mid * lit * 0.55);
	col = mix(col, min(base * 1.03 + 0.015, vec3(1.0)), hi * 0.2);

	// silk drape between hem lobes: a very gentle wash on the lower cloak only
	float fold = smoothstep(0.2, 0.8, fold_amt);
	col = mix(col, col * mix(tint, vec3(1.0), 0.6), fold * (0.2 + 0.2 * sh));

	// watercolour pigment pool: a soft, slightly darker wet edge riding along the terminator
	float hem_w = smoothstep(0.35, 1.0, tail);
	float te = (ndl - 0.03) / (0.15 + 0.03 * n_b);
	float pool = exp(-te * te) * (0.85 + 0.3 * n_a);
	float under = smoothstep(0.0, -0.85, NL.y);
	pool = max(pool, sh * under * 0.35);
	pool *= mb1(pool_strength_dusk, pool_strength_midnight) * (1.0 - 0.45 * hem_w);
	float fr_p = 1.0 - clamp(dot(N, V), 0.0, 1.0);
	pool *= 1.0 - 0.65 * smoothstep(0.35, 0.8, fr_p);
	vec3 pig = mix(col * mb3(pool_color_dusk, pool_color_midnight), mb3(pool_ink_dusk, pool_ink_midnight), 0.12);
	col = mix(col, pig, clamp(pool, 0.0, 1.0) * (0.42 + 0.22 * far));

	// warm lantern bounce, shadow-side bleed and back-light rim come from real lights in light()
	float fr = 1.0 - clamp(dot(N, V), 0.0, 1.0);

	// cool ice-blue spirit rim on the far side (light() adds the warm rim on the lantern side)
	float rim = edo_band(fr, 0.76) * 0.7 + pow(fr, 5.0) * 0.3;
	col = mix(col, mb3(rim_color_dusk, rim_color_midnight),
			clamp(rim * mb1(rim_strength_dusk, rim_strength_midnight) * 0.75, 0.0, 1.0));

	// frosted washi-lantern hem: luminous, softly lit from within
	col = mix(col, glow_col, hem_w * (0.3 + 0.12 * far) * glow_strength);
	col += glow_col * (hem_w * hem_w * 0.12 + hem_w * pow(fr, 2.0) * 0.18) * glow_strength;
	o_recv = 1.0 - 0.35 * hem_w;
	o_far = far;
	return col;
}

vec3 shade_ink(vec3 N, vec3 key_dir, vec4 vcol, inout float o_recv, inout float o_far) {
	// flat matte sumi-ink face shells (mostly emissive base colour, a whisper of light)
	vec3 base = vcol.rgb;
	float emis = vcol.a;
	float ndl = dot(N, key_dir);
	float lit = edo_band(ndl, 0.0);
	float hi = edo_band(ndl, 0.55);
	vec3 light = vec3(0.55, 0.52, 0.75) + vec3(0.95, 0.95, 1.0) * (lit * 0.75 + hi * 0.25);
	o_recv = 1.0 - emis;
	o_far = 0.0;
	return mix(base * light, base, emis);
}

void fragment() {
	vec3 N = normalize(v_world_nrm);
	if (!FRONT_FACING) {
		N = -N;
	}
	vec3 V = normalize(CAMERA_POSITION_WORLD - v_world_pos);
	vec3 key_dir = normalize(mb3(normalize(key_dir_dusk), normalize(key_dir_midnight)));
	vec3 col;
	vec3 surf;
	float recv = 1.0;
	float far = 0.0;
	if (toon_mode == 1) {
		col = shade_spirit(N, V, key_dir, FRONT_FACING, COLOR, UV, UV2, CAMERA_POSITION_WORLD, recv, far);
		float g = clamp(UV.x, 0.0, 1.0);
		surf = mix(mix(col_top, col_mid, smoothstep(0.08, 0.5, g)), col_bot, smoothstep(0.45, 0.95, g));
		// shade warm light with the same smooth egg-proxy normal as the cool key
		vec3 NL = normalize(v_light_nrm);
		NORMAL = normalize((VIEW_MATRIX * vec4(FRONT_FACING ? NL : -NL, 0.0)).xyz);
	} else if (toon_mode == 2) {
		col = shade_ink(N, key_dir, COLOR, recv, far);
		surf = COLOR.rgb;
	} else {
		col = shade_stall(N, V, key_dir, COLOR, UV, UV2, CAMERA_POSITION_WORLD, recv, far);
		surf = COLOR.rgb;
	}
	// cool moonlit base as emission; real warm lights land on ALBEDO in light()
	v_recv = recv;
	v_far = far;
	EMISSION = edo_to_output(col);
	ALBEDO = edo_albedo(surf) * clamp(recv, 0.0, 1.5);
	ROUGHNESS = 1.0;
}

// Real warm lights (street_lights.gd) as stylised toon pools.
void light() {
	float ndl = dot(NORMAL, LIGHT);
	float a = ATTENUATION;
	vec3 lc = LIGHT_COLOR / PI * light_gain;
	float fr = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	if (toon_mode == 1) {
		// spirit: soft bounce on the lantern side, bleed into the shadow side, warm back-light rim
		float lit = smoothstep(-0.05, 0.7, ndl);
		DIFFUSE_LIGHT += lc * a * (lit * 0.55 + 0.12);
		vec3 lv = LIGHT - VIEW * dot(LIGHT, VIEW);
		float lvl = length(lv);
		float side = lvl > 1e-4 ? dot(NORMAL, lv / lvl) : 0.0;
		float rim_w = smoothstep(0.7 - 0.1 * v_far, 0.78 - 0.1 * v_far, fr + 0.3 * side) * smoothstep(0.05, 0.55, side);
		rim_w = max(rim_w, pow(fr, 2.2) * smoothstep(0.1, 0.8, side) * 0.5);
		rim_w *= clamp(a * 1.6 * dot(lc, vec3(0.33)), 0.0, 1.0);
		DIFFUSE_LIGHT += lc * smoothstep(0.1, 0.8, side) * fr * a * 0.35;
		SPECULAR_LIGHT += mix(rim_warm_dusk, rim_warm_midnight, midnight_blend) * rim_w * 0.55;
	} else if (toon_mode == 2) {
		float ln = smoothstep(-0.05, 0.05, ndl) * 0.8 + 0.2;
		DIFFUSE_LIGHT += lc * edo_pool(a) * ln * 0.5;
	} else {
		// stalls / props: banded pool, wrapped a little past the terminator, warm rim-bleed
		float pool = edo_pool(a);
		float wrap = smoothstep(-0.14, -0.04, ndl) * 0.82 + 0.18;
		DIFFUSE_LIGHT += lc * pool * wrap;
		float rim = smoothstep(0.54, 0.64, fr) * smoothstep(0.0, 0.7, ndl) * clamp(pool * 1.4 * dot(lc, vec3(0.33)), 0.0, 1.0);
		SPECULAR_LIGHT += mix(env_rim_dusk, env_rim_midnight, midnight_blend) * rim * 0.35 * clamp(v_recv, 0.0, 1.0);
	}
}
