// Edo Night-Market 2.5D Toon (pass 1) — locked look-dev finish for stalls, lanterns and spirits.
//
// Port of the locked WebGL studies' fragment shaders (tofu-stall-study/src/02_shaders.js:
// stallFS, bodyFS, toonFS). Custom directional + ambient + banded warm point-light shading,
// so it renders identically under gl_compatibility with no Godot lights at all:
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
render_mode unshaded, cull_disabled, depth_draw_opaque;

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
// Warm interior / lantern rig: xyz world position, w range (0 = off); colour already × strength.
uniform vec4 lights[8];
uniform vec3 light_cols[8];
// x interior glow · y hot coals · z lantern paper
uniform vec3 glow = vec3(1.0, 1.0, 1.0);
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
uniform float lantern_strength_dusk = 1.0;
uniform float lantern_strength_midnight = 1.3;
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

group_uniforms spirit_lantern;
// The stall light this guest is lit by (study: the stall's main interior light).
uniform vec3 lantern_pos = vec3(0.0, 1.75, 0.0);
uniform vec3 lantern_color = vec3(1.0, 0.62, 0.28);
uniform float lantern_flicker = 1.0;

group_uniforms spirit_rig;
// true on the Body mesh: cloak deformation + soft egg-proxy shading normal.
uniform bool spirit_body = false;
uniform float rig_scale = 0.66;
uniform float rig_origin_y = -1.3357;
uniform vec4 hem = vec4(0.036, 0.036, 1.0, 1.0);
uniform vec3 trail = vec3(0.0, 0.02, -0.03);
uniform float phase = 0.0;
group_uniforms;

varying vec3 v_world_pos;
varying vec3 v_world_nrm;
varying vec3 v_light_nrm;
varying vec3 v_obj;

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

vec3 shade_stall(vec3 N, vec3 V, vec3 key_dir, vec4 vcol, vec2 uv, vec2 uv2, vec3 cam) {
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

	// warm interior + lantern lights: banded stylised pools
	vec3 warm = vec3(0.0);
	float rim_acc = 0.0;
	for (int i = 0; i < 8; i++) {
		vec4 L = lights[i];
		if (L.w <= 0.0) {
			continue;
		}
		vec3 lp = L.xyz - v_world_pos;
		float d = length(lp);
		vec3 ld = lp / max(d, 1e-4);
		float q = clamp(1.0 - d / L.w, 0.0, 1.0);
		q *= q;
		float pl = q * 0.62 + edo_band(q, 0.18) * 0.2 + edo_band(q, 0.48) * 0.18;
		float wrap = edo_band(dot(N, ld), -0.08) * 0.82 + 0.18;
		warm += light_cols[i] * pl * wrap;
		rim_acc += pl * smoothstep(0.0, 0.7, dot(N, ld)) * dot(light_cols[i], vec3(0.33));
	}
	col += base * warm;
	// warm lantern rim-bleed on the light-facing silhouette edges
	float fr = 1.0 - clamp(dot(N, V), 0.0, 1.0);
	float rim = edo_band_soft(fr, 0.58, 0.04) * clamp(rim_acc * 1.4, 0.0, 1.0);
	col = mix(col, mb3(env_rim_dusk, env_rim_midnight) * (0.55 + 0.6 * base), rim * 0.4);

	if (mat == 1.0) {
		// interior stage-box glow panels
		vec3 e = base * (0.42 + 0.78 * glow.x) * (0.93 + 0.12 * n_a);
		col = mix(col, e, clamp(emis * (0.35 + 0.75 * glow.x), 0.0, 1.0));
	} else if (mat == 2.0) {
		// charcoal / sizzling oil: flickering ember glow
		float fl = 0.82 + 0.18 * sin(anim_time * 8.0 + v_world_pos.x * 17.0 + n_b * 6.0);
		vec3 e = base * (0.25 + 1.05 * glow.y * fl);
		col = mix(col, e, clamp(emis * (0.25 + 0.9 * glow.y), 0.0, 1.0));
	} else if (mat == 3.0) {
		// chochin paper: translucent, brightest facing the viewer
		float face = clamp(dot(N, V), 0.0, 1.0);
		vec3 e = base * (0.78 + 0.32 * face) * (0.85 + 0.25 * glow.z);
		col = mix(col, e, emis);
	} else if (mat == 4.0) {
		// diegetic pip lens: lit golden glow, or a hollow dark recess
		float on = step(uv.x, pip_lit + 0.5);
		float face = clamp(dot(N, V), 0.0, 1.0);
		vec3 c_on = pip_on * (0.95 + 0.25 * smoothstep(0.55, 0.95, face)) + vec3(0.18) * edo_band(face, 0.9);
		vec3 c_off = pip_off * (0.7 + 0.5 * lit) + pip_off * warm * 0.6;
		col = mix(c_off, c_on, on);
	} else if (mat == 5.0) {
		// gold leaf / brass: toon metal glint
		vec3 H = normalize(key_dir + V);
		float sp = edo_band(dot(N, H), 0.88);
		col += base * warm * 0.35 + vec3(1.0, 0.9, 0.65) * sp * 0.32;
		col += base * edo_band(fr, 0.6) * 0.18;
		col = mix(col, base * 0.95, emis);
	} else {
		col = mix(col, base, emis);
	}
	if (guest_shadow.w > 0.0) {
		vec2 gq = (v_world_pos.xz - guest_shadow.xy) / vec2(guest_shadow.z, guest_shadow.z * 0.8);
		float gs = (1.0 - smoothstep(0.2, 1.0, length(gq))) * guest_shadow.w;
		gs *= smoothstep(0.6, 0.9, N.y) * (1.0 - smoothstep(0.03, 0.09, abs(v_world_pos.y - guest_shadow_y)));
		col *= 1.0 - gs;
	}
	return col;
}

vec3 shade_spirit(vec3 N, vec3 V, vec3 key_dir, bool front, vec4 vcol, vec2 uv, vec2 uv2, vec3 cam) {
	vec3 key_col = mb3(spirit_key_dusk, spirit_key_midnight);
	vec3 shadow_tint = mb3(shadow_tint_dusk, shadow_tint_midnight);
	float lantern_strength = mb1(lantern_strength_dusk, lantern_strength_midnight) * lantern_flicker;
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

	// warm lantern: bounce + bleed into the shadow side + stylised rim
	vec3 lp = lantern_pos - v_world_pos;
	float d = length(lp);
	vec3 ld = lp / d;
	float lf = dot(N, ld);
	float att = lantern_strength / (1.0 + d * d * 0.22);
	col += lantern_color * smoothstep(-0.05, 0.7, lf) * att * 0.13 * (1.0 - 0.5 * lit);
	float fr = 1.0 - clamp(dot(N, V), 0.0, 1.0);
	// judge the lantern side in the picture plane (back-light rim)
	vec3 lv = ld - V * dot(ld, V);
	float lvl = length(lv);
	float side = lvl > 1e-4 ? dot(N, lv / lvl) : 0.0;
	float rim_w = edo_band_soft(fr + 0.3 * side, 0.74 - 0.1 * far, 0.025) * smoothstep(0.05, 0.55, side);
	rim_w = max(rim_w, pow(fr, 2.2) * smoothstep(0.1, 0.8, side) * 0.5);
	rim_w *= clamp(att * 1.3, 0.0, 1.0);
	col = mix(col, mb3(rim_warm_dusk, rim_warm_midnight) * (0.92 + 0.08 * lit), clamp(rim_w, 0.0, 0.9));
	col += lantern_color * smoothstep(0.1, 0.8, side) * fr * sh * att * 0.16;
	float below = clamp(-N.y, 0.0, 1.0);
	col += lantern_color * smoothstep(0.2, 0.8, below) * 0.05 * lantern_strength;

	// cool ice-blue spirit rim on the far side (never fights the warm bleed)
	float rim = edo_band(fr, 0.76) * 0.7 + pow(fr, 5.0) * 0.3;
	col = mix(col, mb3(rim_color_dusk, rim_color_midnight),
			clamp(rim * mb1(rim_strength_dusk, rim_strength_midnight) * (1.0 - rim_w), 0.0, 1.0));

	// frosted washi-lantern hem: luminous, softly lit from within
	col = mix(col, glow_col, hem_w * (0.3 + 0.12 * far) * glow_strength);
	col += glow_col * (hem_w * hem_w * 0.12 + hem_w * pow(fr, 2.0) * 0.18) * glow_strength;
	col += lantern_color * hem_w * hem_w * 0.05 * glow_strength;
	return col;
}

vec3 shade_ink(vec3 N, vec3 key_dir, vec4 vcol) {
	// flat matte sumi-ink face shells (mostly emissive base colour, a whisper of light)
	vec3 base = vcol.rgb;
	float emis = vcol.a;
	float ndl = dot(N, key_dir);
	float lit = edo_band(ndl, 0.0);
	float hi = edo_band(ndl, 0.55);
	vec3 light = vec3(0.55, 0.52, 0.75) + vec3(0.95, 0.95, 1.0) * (lit * 0.75 + hi * 0.25);
	vec3 lp = lantern_pos - v_world_pos;
	float d = length(lp);
	float ln = edo_band(dot(N, lp / d), 0.0) * 0.8 + 0.2;
	float q = clamp(1.0 - d / 3.3, 0.0, 1.0);
	q = q * q;
	float pool = q * 0.55 + edo_band(q, 0.22) * 0.25 + edo_band(q, 0.5) * 0.2;
	light += lantern_color * pool * ln * mb1(lantern_strength_dusk, lantern_strength_midnight) * 0.5;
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
	if (toon_mode == 1) {
		col = shade_spirit(N, V, key_dir, FRONT_FACING, COLOR, UV, UV2, CAMERA_POSITION_WORLD);
	} else if (toon_mode == 2) {
		col = shade_ink(N, key_dir, COLOR);
	} else {
		col = shade_stall(N, V, key_dir, COLOR, UV, UV2, CAMERA_POSITION_WORLD);
	}
	ALBEDO = edo_to_output(col);
}
