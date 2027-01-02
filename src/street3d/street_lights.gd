extends RefCounted
## Real Godot lights for the Edo night market: every warm light on the street is an
## OmniLight3D made here, and every Edo shader (edo_toon, street_terrain) turns the lights
## that reach it into banded toon pools in its light() function. So a stall's lantern glow
## spills onto its neighbours, the walkway, the wall behind and any spirit walking past,
## with no light lists to feed by hand.
##
## The cool moonlit key, ambient and shadow tint stay in the shaders (they are the art-directed
## base colour); only the warm lantern / interior / route lights are Godot lights.
##
## Anything that should glow just adds one of these as a child, e.g. a guest's held lantern:
##   lantern_node.add_child(StreetLights.make(StreetLights.LANTERN, Vector3(1.0, 0.7, 0.32)))
##
## Light budget (keeps the Mobile renderer possible: it lights at most 8 omni lights per mesh):
##   · stall: 1 interior light (shadowed on Forward+) + 1 per side's lantern chain (0..2, however
##     many lanterns it holds: lantern_chain.gd)
##   · route: entry chochin x2, stair toro, moon-gate glow, brazier (unshadowed)
##   · relic: 1 firebox light
## Shadows are only cast on Forward+; Mobile / Compatibility keep the same light, unshadowed.

## Preset: [range, attenuation, shadow].
const INTERIOR: Array = [6.8, 1.1, true]
const LANTERN: Array = [2.8, 1.4, false]
const ROUTE: Array = [4.2, 1.3, false]
const RELIC: Array = [3.4, 1.3, false]
## Energy that maps the old shader light strengths (colour x strength) onto Godot lights.
const ENERGY_SCALE: float = 1.0


static func shadows_supported() -> bool:
	return RenderingServer.get_current_rendering_method() == "forward_plus"


static func make(preset: Array, rgb: Vector3, energy: float = 1.0) -> OmniLight3D:
	var light := OmniLight3D.new()
	light.omni_range = preset[0]
	light.omni_attenuation = preset[1]
	light.shadow_enabled = bool(preset[2]) and shadows_supported()
	light.shadow_blur = 1.6
	light.shadow_bias = 0.06
	light.shadow_normal_bias = 1.2
	light.light_specular = 0.0
	light.light_bake_mode = Light3D.BAKE_DISABLED
	set_color(light, rgb, energy)
	return light


## rgb may carry the old "colour x strength" product: its brightness goes into the energy so
## the light's hue stays clean.
static func set_color(light: OmniLight3D, rgb: Vector3, energy: float = 1.0) -> void:
	var peak := maxf(maxf(rgb.x, rgb.y), rgb.z)
	if peak <= 0.0001:
		light.light_energy = 0.0
		return
	light.light_color = Color(rgb.x / peak, rgb.y / peak, rgb.z / peak)
	light.light_energy = peak * energy * ENERGY_SCALE
