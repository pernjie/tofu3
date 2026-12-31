class_name BackdropPalettes
extends RefCounted

## Per-mood colours and strengths for PaintedStreetBackdrop (docs/art-direction.md, "Colour
## and lighting" and "Sky and backdrop": a cool, muted indigo / plum backdrop; warm amber,
## crimson and jade stay on lanterns, windows and awnings). Colours with an alpha use it as a
## strength; plain floats are 0..1 strengths. blend() mixes two moods key by key.

const DUSK: Dictionary = {
	"sky_top": Color("17173a"), "sky_mid": Color("3a2a56"), "sky_horizon": Color("8a4a6c"),
	"sun": Color(1.0, 0.52, 0.42, 0.22), "moon": 0.85, "stars": 0.7,
	"hills_far": Color("35305c"), "hills_near": Color("27223f"), "mist": Color(0.78, 0.7, 0.92, 0.2),
	"roofs": Color("1f1a34"), "houses": Color("19152b"), "windows": Color(1.0, 0.72, 0.38, 0.9),
	"street": Color("2b2541"), "street_edge": Color("1c182e"), "seams": Color(0.6, 0.55, 0.8, 0.12),
	"awning_a": Color("6e2a30"), "awning_b": Color("2c5a52"), "stalls_open": 1.0,
	"lantern_lit": 1.0, "embers": 0.0, "ink_blots": 0.0, "vignette": Color(0.04, 0.02, 0.08, 0.45),
}

const DAWN: Dictionary = {
	"sky_top": Color("6c6a9c"), "sky_mid": Color("c3a9cb"), "sky_horizon": Color("f4c7a6"),
	"sun": Color(1.0, 0.86, 0.66, 0.55), "moon": 0.18, "stars": 0.0,
	"hills_far": Color("8d87ad"), "hills_near": Color("6b6491"), "mist": Color(0.94, 0.91, 0.99, 0.48),
	"roofs": Color("4e4771"), "houses": Color("3f3961"), "windows": Color(1.0, 0.8, 0.56, 0.14),
	"street": Color("6d6589"), "street_edge": Color("524b71"), "seams": Color(1.0, 1.0, 1.0, 0.1),
	"awning_a": Color("7a4249"), "awning_b": Color("4c6e69"), "stalls_open": 0.0,
	"lantern_lit": 0.0, "embers": 0.0, "ink_blots": 0.0, "vignette": Color(0.16, 0.1, 0.26, 0.22),
}

const RUN_END_LOSS: Dictionary = {
	"sky_top": Color("141520"), "sky_mid": Color("252737"), "sky_horizon": Color("3c3e51"),
	"sun": Color(0.6, 0.62, 0.76, 0.08), "moon": 0.1, "stars": 0.15,
	"hills_far": Color("2a2c3c"), "hills_near": Color("1f2030"), "mist": Color(0.6, 0.62, 0.72, 0.22),
	"roofs": Color("191a26"), "houses": Color("14141f"), "windows": Color(0.66, 0.56, 0.46, 0.1),
	"street": Color("232432"), "street_edge": Color("181823"), "seams": Color(0.6, 0.6, 0.72, 0.07),
	"awning_a": Color("3e2c31"), "awning_b": Color("2b3a3b"), "stalls_open": 0.35,
	"lantern_lit": 0.06, "embers": 0.0, "ink_blots": 0.65, "vignette": Color(0.02, 0.015, 0.03, 0.88),
}

const RUN_END_WIN: Dictionary = {
	"sky_top": Color("2a2552"), "sky_mid": Color("8a4f6c"), "sky_horizon": Color("ffbf6c"),
	"sun": Color(1.0, 0.78, 0.42, 0.9), "moon": 0.0, "stars": 0.08,
	"hills_far": Color("4b3b66"), "hills_near": Color("2f2749"), "mist": Color(1.0, 0.86, 0.66, 0.26),
	"roofs": Color("2b2241"), "houses": Color("231c37"), "windows": Color(1.0, 0.78, 0.4, 0.8),
	"street": Color("3f3252"), "street_edge": Color("2b233d"), "seams": Color(1.0, 0.86, 0.6, 0.12),
	"awning_a": Color("8a3531"), "awning_b": Color("35695b"), "stalls_open": 1.0,
	"lantern_lit": 1.0, "embers": 1.0, "ink_blots": 0.0, "vignette": Color(0.06, 0.03, 0.08, 0.35),
}

const BY_MOOD: Dictionary = {
	&"dusk": DUSK,
	&"dawn": DAWN,
	&"run_end_loss": RUN_END_LOSS,
	&"run_end_win": RUN_END_WIN,
}


static func for_mood(mood: StringName) -> Dictionary:
	return BY_MOOD.get(mood, DUSK)


## Key-by-key mix of two palettes (Colors lerp, floats lerpf), t 0 = a, 1 = b.
static func blend(a: Dictionary, b: Dictionary, t: float) -> Dictionary:
	if t <= 0.0:
		return a
	if t >= 1.0:
		return b
	var out: Dictionary = {}
	for key: String in a:
		var va: Variant = a[key]
		var vb: Variant = b.get(key, va)
		if va is Color:
			out[key] = (va as Color).lerp(vb, t)
		else:
			out[key] = lerpf(float(va), float(vb), t)
	return out
