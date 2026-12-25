extends RefCounted
## One locked-baseline stall placed on the terraced street (tofu = product, theatre = service).
##
## Same diegetic state as the two-stall sandbox (stall_spirit_sandbox.gd): nested roof tiers,
## stock / occupancy pips, counter goods, puppet-screen glow and 0-2 chochin enhancement
## lanterns, lit by its own warm interior + lantern rig (edo_toon `lights`). Each placed
## stall owns its materials so neighbouring stalls can show different states.

const LookdevMaterials = preload("res://src/art_test/lookdev_materials.gd")
const LANTERN_SCENES: Array[PackedScene] = [
	preload("res://assets/models/lantern_fresh.glb"),
	preload("res://assets/models/lantern_exotic.glb"),
]
const STOCK: Array[String] = ["full", "half", "empty"]

var kind: String
var lane: int
var slot: int
var spec: Dictionary
var tier: int = 1
var root: Node3D
var material: ShaderMaterial
var screen: ShaderMaterial
var levels: Dictionary = {}
var light_main: Vector3
var light_aux: Vector3
var guest_anchor: Vector3
var steam_anchors: Array[Vector3] = []

var _hooks: Array[Node3D] = []
var _lanterns: Array[Node3D] = []
var _roofs: Array[Node3D] = []
var _stock_full: Array[Node3D] = []
var _stock_half: Array[Node3D] = []


func _init(scene: PackedScene, parent: Node3D, mats: LookdevMaterials, stall_spec: Dictionary, lane_index: int,
		slot_index: int, origin: Vector3) -> void:
	kind = stall_spec["kind"]
	spec = stall_spec
	lane = lane_index
	slot = slot_index
	root = scene.instantiate() as Node3D
	root.name = "Stall_L%d_S%d" % [lane + 1, slot + 1]
	root.position = origin
	parent.add_child(root)
	var tofu := kind == "tofu"
	material = mats.make_stall(LookdevMaterials.TOFU_PIP_ON if tofu else LookdevMaterials.THEATRE_PIP_ON,
			LookdevMaterials.TOFU_PIP_OFF if tofu else LookdevMaterials.THEATRE_PIP_OFF)
	screen = null if tofu else mats.make_screen()
	mats.apply_stall(root, material, screen)
	_hooks = [root.find_child("LanternHook_L") as Node3D, root.find_child("LanternHook_R") as Node3D]
	for i in 2:
		var lantern := LANTERN_SCENES[i].instantiate() as Node3D
		lantern.name = "Lantern_%d" % i
		_hooks[i].add_child(lantern)
		mats.apply_stall(lantern, material)
		_lanterns.append(lantern)
	_roofs = [root.find_child("Roof_T2") as Node3D, root.find_child("Roof_T3") as Node3D]
	light_main = origin + (root.find_child("Anchor_LightMain") as Node3D).position
	if tofu:
		light_aux = origin + (root.find_child("Anchor_LightHot") as Node3D).position
		_stock_full = [root.find_child("Griddle_Full") as Node3D, root.find_child("Counter_Full") as Node3D]
		_stock_half = [root.find_child("Griddle_Half") as Node3D, root.find_child("Counter_Half") as Node3D]
		for i in 3:
			steam_anchors.append(origin + (root.find_child("Anchor_Steam_%d" % (i + 1)) as Node3D).position)
	else:
		light_aux = origin + (root.find_child("Anchor_LightAccent") as Node3D).position
		guest_anchor = origin + (root.find_child("Anchor_Guest") as Node3D).position
	set_tier(spec.get("tier", 1))


func set_tier(value: int) -> void:
	tier = clampi(value, 1, 3)
	_roofs[0].visible = tier >= 2
	_roofs[1].visible = tier >= 3
	levels = _target_levels()


func has_guest() -> bool:
	return kind == "theatre" and levels["guest"] > 0


func has_stock() -> bool:
	return kind == "tofu" and levels["tofu_pips"] > 0


func lantern_count() -> int:
	return spec.get("lanterns", 0)


## Pushes glow / pips / lights; returns the lit lanterns as [[world pos, Color], ...].
func update(t: float, midnight: float, flick: float) -> Array:
	var stock: String = spec.get("stock", "full")
	for node in _stock_full:
		node.visible = stock == "full"
	for node in _stock_half:
		node.visible = stock == "half"
	var k: float = light("stall_light", midnight)
	var pos := PackedVector4Array()
	var cols := PackedVector3Array()
	pos.resize(LookdevMaterials.LIGHT_SLOTS)
	cols.resize(LookdevMaterials.LIGHT_SLOTS)
	pos.fill(Vector4(0.0, -50.0, 0.0, 1.0))
	cols.fill(Vector3.ZERO)
	if kind == "tofu":
		_set_light(pos, cols, 0, light_main, 3.5, light("tofu_glow", midnight) * (1.05 * levels["tofu_interior"] * k))
		_set_light(pos, cols, 1, light_aux, 2.0, light("tofu_hot", midnight) * (0.9 * levels["tofu_hot"] * k * flick))
		material.set_shader_parameter("glow", Vector3(levels["tofu_interior"], levels["tofu_hot"], 1.0))
		material.set_shader_parameter("pip_lit", float(levels["tofu_pips"]))
	else:
		_set_light(pos, cols, 0, light_main, 3.6, light("screen_glow", midnight) * (levels["screen"] * k))
		_set_light(pos, cols, 1, light_aux, 2.4,
				light("theatre_accent", midnight) * (0.55 * (0.5 + 0.5 * levels["screen"]) * k))
		material.set_shader_parameter("glow", Vector3(levels["screen"], 0.0, 1.0))
		material.set_shader_parameter("pip_lit", float(levels["theatre_pips"]))
		screen.set_shader_parameter("glow", levels["screen"])
		screen.set_shader_parameter("show", levels["show"])
	var lit: Array = []
	for i in 2:
		var lantern := _lanterns[i]
		lantern.visible = i < lantern_count()
		var sway := 0.035 * sin(t * 1.3 + i * 1.9 + root.position.x)
		lantern.basis = Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, 0.5 * sway)
		if lantern.visible:
			var p := root.position + _hooks[i].position + LookdevMaterials.LANTERN_DROP
			var c: Vector3 = light("lantern_fresh" if i == 0 else "lantern_exotic", midnight)
			_set_light(pos, cols, 2 + i, p, 1.6, c * (0.7 * k * flick))
			lit.append([p, Color(c.x, c.y, c.z)])
	material.set_shader_parameter("lights", pos)
	material.set_shader_parameter("light_cols", cols)
	return lit


## Warm spill this stall throws on the street: [colour (already x strength), strength].
func spill(midnight: float, flick: float) -> Array:
	var pool_k: float = light("pool_k", midnight)
	var c: Vector3
	var s: float
	if kind == "tofu":
		c = light("tofu_glow", midnight)
		s = 0.62 * (0.3 + 0.7 * levels["tofu_interior"]) * flick
	else:
		c = light("screen_glow", midnight).lerp(light("theatre_accent", midnight), 0.35)
		s = 0.6 * (0.3 + 0.7 * levels["screen"])
	s = (s + 0.08 * lantern_count()) * pool_k
	return [c, s]


func _target_levels() -> Dictionary:
	var si := maxi(STOCK.find(spec.get("stock", "full")), 0)
	var boost: float = LookdevMaterials.TIER_BOOST[tier]
	return {
		"tofu_interior": [1.0, 0.88, 0.34][si] + boost,
		"tofu_hot": [1.0, 0.72, 0.12][si],
		"steam": [1.0, 0.6, 0.0][si],
		"tofu_pips": [5, 3, 0][si],
		"screen": [1.0, 0.9, 0.5][si] + boost * 0.6,
		"show": [1.0, 1.0, 0.0][si],
		"theatre_pips": [3, 2, 0][si],
		"guest": [1, 1, 0][si],
	}


static func light(key: String, midnight: float) -> Variant:
	var pair: Array = LookdevMaterials.STALL_LIGHTING[key]
	if pair[0] is float:
		return lerpf(pair[0], pair[1], midnight)
	return (pair[0] as Vector3).lerp(pair[1], midnight)


static func _set_light(pos: PackedVector4Array, cols: PackedVector3Array, index: int, p: Vector3, range_val: float,
		c: Vector3) -> void:
	pos[index] = Vector4(p.x, p.y, p.z, range_val)
	cols[index] = c
