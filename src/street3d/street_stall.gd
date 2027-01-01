extends RefCounted
## One locked-baseline stall placed on the terraced street (tofu = product, theatre = service).
##
## Same diegetic state as the two-stall sandbox (stall_spirit_sandbox.gd): nested roof tiers,
## counter goods, puppet-screen glow and 0-2 chochin enhancement lanterns. Stock / occupancy show
## on the shared slot markers (stall_markers.gd), which count the real stock or guests; the
## model's own pip bar is hidden. Its warm interior and each hanging lantern are real OmniLight3Ds
## (street_lights.gd), so their glow also falls on neighbouring stalls, the street and passing
## spirits. Each placed stall owns its materials so neighbouring stalls can show different states.
##
## State comes either from a look-dev spec ({kind, need, tier, lanterns, stock: full / half /
## empty}) or, in the live game, from set_state() (Street3DView maps a StallInstance).
##
## One lighting rule for every stall: it is lit while a guest could use it and dims when it can't
## (a product stall out of stock, a service stall full, a crowd stall mid-show). A lit product
## stall still eases a little with its stock; a lit service stall is fully lit, empty or part full.
##
## The roof is its own model, picked by the stall's need (StreetModels.stall_roof_scene: Food,
## Joy or wild), not by the body, and set_need() swaps it when a skill changes the
## need (Silk Market's Midnight shift).
##
## A stall's own model (StreetModels.STALL_MODELS) may add moving parts, found by node name:
## Sway_N (pivoted at a hook: hanging goods swing a little, each out of step) and ServeFan
## (pivoted on its handle: flaps a few times when a guest is served, serve()). Its spec's
## coal_breath lets the charcoal's glow rise and fall slowly.

const GuestArea = preload("res://src/street3d/guest_area.gd")
const LookdevMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetLights = preload("res://src/street3d/street_lights.gd")
const StallMarkers = preload("res://src/street3d/stall_markers.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
## Interior light sits just inside the front opening, so its pool spills out onto the walkway.
const INTERIOR_FORWARD: float = 1.45
const LANTERN_SCENES: Array[PackedScene] = [
	preload("res://assets/models/lantern_fresh.glb"),
	preload("res://assets/models/lantern_exotic.glb"),
]
const STOCK: Array[String] = ["full", "half", "empty"]
## Hanging goods: a limp swing from the hook (radians, side to side / front to back).
const SWAY_SIDE: float = 0.015
const SWAY_FRONT: float = 0.012
## A serve: the fan's flaps (radians, count, seconds) and how much brighter the coals glow.
const SERVE_FLAP: float = 0.45
const SERVE_FLAPS: float = 3.0
const SERVE_TIME: float = 0.9
const SERVE_FLARE: float = 0.6
## A stall no guest can use now (out of stock, full): the one dark level every stall drops to,
## its interior glow turned down and its glowing panels, coals and puppet screen darkened
## (the shaders' `closed`).
const CLOSED_LEVEL: float = 0.3

var kind: String
var lane: int
var slot: int
var spec: Dictionary
var tier: int = 1
## The need the roof shows ("food", "joy" or "any").
var need: String = ""
## 0..1 share of stock left (products) / of the stage in use (services).
var fill: float = 1.0
## Slot markers: stock (product) or guests inside (service), against the stall's usual amount
## (restock amount or capacity), and 0..1 of the way to the next restock while it waits empty.
var marker_count: int = 5
var marker_full: int = 5
var marker_refill: float = 0.0
## Enhancement lanterns hanging from the eave hooks (0..2).
var lantern_total: int = 0
## A service stall shows its guest-lit stage (Street3DView puts the real guests inside).
var occupied: bool = false
## Whether a guest could use the stall now (stock left, a free place): lit if so, dim if not.
var usable: bool = true
var root: Node3D
var material: ShaderMaterial
var screen: ShaderMaterial
var levels: Dictionary = {}
var light_main: Vector3
var light_aux: Vector3
var guest_anchor: Vector3
## The area a service stall's guests stand in, local to the model: its GuestArea, or a plain line
## at Anchor_Guest for a model that marks none ({} on a product stall).
var guest_area: Dictionary = {}
var steam_anchors: Array[Vector3] = []

var _hooks: Array[Node3D] = []
var _lanterns: Array[Node3D] = []
var _roof: Node3D
var _roofs: Array[Node3D] = []
var _mats: LookdevMaterials
var _stock_full: Array[Node3D] = []
var _stock_half: Array[Node3D] = []
var _interior: OmniLight3D
var _lantern_lights: Array[OmniLight3D] = []
var _sway: Array[Node3D] = []
var _sway_rest: Array[Basis] = []
var _fan: Node3D
var _fan_rest: Basis
var _coal_breath: float = 0.0
var _served_at: float = -INF
var _markers: MeshInstance3D
var _marker_key: Array = []
## The model's own nodes (its body), as instanced, before anything is added to root.
var _model_parts: Array[Node] = []
var _top: Vector3 = Vector3.ZERO
var _top_key: Array = []


func _init(scene: PackedScene, parent: Node3D, mats: LookdevMaterials, stall_spec: Dictionary, lane_index: int,
		slot_index: int, origin: Vector3) -> void:
	kind = stall_spec["kind"]
	spec = stall_spec
	lane = lane_index
	slot = slot_index
	root = scene.instantiate() as Node3D
	root.name = "Stall_L%d_S%d" % [lane + 1, slot + 1]
	root.position = origin
	_model_parts = root.get_children()
	parent.add_child(root)
	var tofu := kind == "tofu"
	material = mats.make_stall(LookdevMaterials.TOFU_PIP_ON if tofu else LookdevMaterials.THEATRE_PIP_ON,
			LookdevMaterials.TOFU_PIP_OFF if tofu else LookdevMaterials.THEATRE_PIP_OFF)
	screen = null if tofu else mats.make_screen()
	mats.apply_stall(root, material, screen, true)
	_hooks = [root.find_child("LanternHook_L") as Node3D, root.find_child("LanternHook_R") as Node3D]
	for i in 2:
		var lantern := LANTERN_SCENES[i].instantiate() as Node3D
		lantern.name = "Lantern_%d" % i
		_hooks[i].add_child(lantern)
		mats.apply_stall(lantern, material)
		_lanterns.append(lantern)
		var lamp := StreetLights.make(StreetLights.LANTERN, Vector3.ZERO)
		lamp.name = "Light"
		lamp.position = _hooks[i].basis.inverse() * LookdevMaterials.LANTERN_DROP
		lantern.add_child(lamp)
		_lantern_lights.append(lamp)
	_mats = mats
	set_need(spec.get("need", StreetModels.KIND_NEEDS.get(kind, "food")))
	light_main = origin + (root.find_child("Anchor_LightMain") as Node3D).position
	_interior = StreetLights.make(StreetLights.INTERIOR, Vector3.ZERO)
	_interior.name = "InteriorLight"
	_interior.position = light_main - origin + Vector3(0.0, 0.0, INTERIOR_FORWARD)
	root.add_child(_interior)
	if tofu:
		light_aux = origin + (root.find_child("Anchor_LightHot") as Node3D).position
		_stock_full = [root.find_child("Griddle_Full") as Node3D, root.find_child("Counter_Full") as Node3D]
		_stock_half = [root.find_child("Griddle_Half") as Node3D, root.find_child("Counter_Half") as Node3D]
		# a model may have fewer steam anchors, or none (no steam)
		for i in 3:
			var anchor := root.find_child("Anchor_Steam_%d" % (i + 1)) as Node3D
			if anchor:
				steam_anchors.append(origin + anchor.position)
	else:
		light_aux = origin + (root.find_child("Anchor_LightAccent") as Node3D).position
		guest_anchor = origin + (root.find_child("Anchor_Guest") as Node3D).position
		guest_area = GuestArea.from_node(root.find_child("GuestArea") as Node3D)
		if guest_area.is_empty():
			guest_area = GuestArea.from_anchor((root.find_child("Anchor_Guest") as Node3D).position)
	_build_markers()
	var si := maxi(STOCK.find(spec.get("stock", "full")), 0)
	fill = [1.0, 0.5, 0.0][si]
	marker_full = 5 if tofu else 3
	marker_count = ([5, 3, 0] if tofu else [3, 2, 0])[si]
	occupied = si < 2
	usable = si < 2
	lantern_total = spec.get("lanterns", 0)
	_coal_breath = spec.get("coal_breath", 0.0)
	var i := 1
	while root.find_child("Sway_%d" % i):
		var part := root.find_child("Sway_%d" % i) as Node3D
		_sway.append(part)
		_sway_rest.append(part.basis)
		i += 1
	_fan = root.find_child("ServeFan") as Node3D
	if _fan:
		_fan_rest = _fan.basis
	set_tier(spec.get("tier", 1))


## Puts the roof for a need on the stall, in place of the one it wore.
func set_need(value: String) -> void:
	if value == need and _roof:
		return
	need = value
	if _roof:
		root.remove_child(_roof)
		_roof.free()
	_roof = StreetModels.stall_roof_scene(need).instantiate() as Node3D
	_roof.name = "Roof"
	root.add_child(_roof)
	_mats.apply_stall(_roof, material, null, true)
	_roofs = [_roof.find_child("Roof_T2") as Node3D, _roof.find_child("Roof_T3") as Node3D]
	_roofs[0].visible = tier >= 2
	_roofs[1].visible = tier >= 3


func set_tier(value: int) -> void:
	tier = clampi(value, 1, 3)
	_roofs[0].visible = tier >= 2
	_roofs[1].visible = tier >= 3
	levels = _target_levels()
	_update_markers()


## The top of the stall as it stands now, local to root: the centre of its visible geometry's
## footprint, at the height of its highest point (the roof ridge). Read from the meshes of the
## body and the current roof with only its shown tiers, so any stall model, roof or tier works
## without an anchor node; cached until the roof or tier changes. StreetImp floats above it.
func roof_top() -> Vector3:
	var key := [need, tier]
	if key != _top_key:
		_top_key = key
		var bounds: Array[AABB] = []
		for node: Node in _model_parts + [_roof]:
			if node is Node3D:
				_visible_bounds(node, (node as Node3D).transform, bounds)
		var box := bounds[0]
		for b in bounds:
			box = box.merge(b)
		var centre := box.get_center()
		_top = Vector3(centre.x, box.end.y, centre.z)
	return _top


static func _visible_bounds(node: Node, xform: Transform3D, out: Array[AABB]) -> void:
	if node is Node3D and not (node as Node3D).visible:
		return
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		out.append(xform * (node as MeshInstance3D).get_aabb())
	for child in node.get_children():
		if child is Node3D:
			_visible_bounds(child, xform * (child as Node3D).transform, out)


## The shared slot markers replace the model's own pip bar, at its Anchor_Markers.
func _build_markers() -> void:
	for own in ["PipHousing", "Pips"]:
		var node := root.find_child(own) as Node3D
		if node:
			node.visible = false
	var anchor := root.find_child("Anchor_Markers") as Node3D
	if anchor == null:
		return
	_markers = MeshInstance3D.new()
	_markers.name = "Markers"
	_markers.position = anchor.position
	_markers.material_override = material
	_markers.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(_markers)


## Rebuilds the markers' mesh when what they show changes.
func _update_markers() -> void:
	if _markers == null:
		return
	var key := [marker_count, marker_full, ceili(marker_refill * 8.0)]
	if key == _marker_key:
		return
	_marker_key = key
	_markers.mesh = StallMarkers.build(StallMarkers.layout(marker_count, marker_full, marker_refill))


## Live state: tier 1..3, fill 0..1 (share of stock left / of places taken), slot markers (count,
## usual amount, restock progress), lantern count, service stage in use, and whether a guest could
## use the stall now (lit) or not (dim).
func set_state(p_tier: int, p_fill: float, markers: Vector3, p_lanterns: int, p_occupied: bool,
		p_usable: bool) -> void:
	fill = clampf(p_fill, 0.0, 1.0)
	marker_count = maxi(int(markers.x), 0)
	marker_full = maxi(int(markers.y), 0)
	marker_refill = clampf(markers.z, 0.0, 1.0)
	lantern_total = clampi(p_lanterns, 0, 2)
	occupied = p_occupied
	usable = p_usable
	set_tier(p_tier)


func has_guest() -> bool:
	return kind == "theatre" and levels["guest"] > 0


func has_stock() -> bool:
	return kind == "tofu" and marker_count > 0


func lantern_count() -> int:
	return lantern_total


## Whether a serve shows on this stall (it has a fan to flap).
func has_serve_motion() -> bool:
	return _fan != null


## A guest was just served here (clock time): the fan flaps and the coals flare.
func serve(t: float) -> void:
	_served_at = t


## Pushes glow / pips / light energies; returns the lit lanterns as [[world pos, Color], ...].
func update(t: float, midnight: float, flick: float) -> Array:
	for node in _stock_full:
		node.visible = fill > 0.75
	for node in _stock_half:
		node.visible = fill > 0.0 and fill <= 0.75
	var k: float = light("stall_light", midnight)
	_animate_parts(t)
	if kind == "tofu":
		# the interior glow, with the charcoal's flicker riding on it; a model's coals may also
		# breathe slowly and flare when a guest is served
		var coals := 1.0 + _coal_breath * sin(t * 1.1 + root.position.x) + SERVE_FLARE * _serve_left(t)
		var hot: Vector3 = light("tofu_hot", midnight) * (0.35 * levels["tofu_hot"] * flick * coals)
		StreetLights.set_color(_interior, light("tofu_glow", midnight) * (1.05 * levels["tofu_interior"] * k) + hot * k)
		material.set_shader_parameter("glow", Vector3(levels["tofu_interior"], levels["tofu_hot"] * coals, 1.0))
		material.set_shader_parameter("closed", levels["closed"])
	else:
		var accent: Vector3 = light("theatre_accent", midnight) * (0.3 * (0.5 + 0.5 * levels["screen"]))
		StreetLights.set_color(_interior, (light("screen_glow", midnight) * levels["screen"] + accent) * k)
		material.set_shader_parameter("glow", Vector3(levels["screen"], 0.0, 1.0))
		material.set_shader_parameter("closed", levels["closed"])
		screen.set_shader_parameter("glow", levels["screen"])
		screen.set_shader_parameter("closed", levels["closed"])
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
			StreetLights.set_color(_lantern_lights[i], c * (0.7 * k * flick))
			lit.append([p, Color(c.x, c.y, c.z)])
	return lit


## Moving parts: hanging goods swing, each a little out of step; the fan flaps after a serve.
func _animate_parts(t: float) -> void:
	for i in _sway.size():
		var phase := i * 1.7 + root.position.x
		var side := SWAY_SIDE * sin(t * 0.9 + phase) + 0.3 * SWAY_SIDE * sin(t * 2.1 + 2.0 * phase)
		var front := SWAY_FRONT * sin(t * 0.7 + phase * 1.3)
		_sway[i].basis = _sway_rest[i] * Basis(Vector3.BACK, side) * Basis(Vector3.RIGHT, front)
	if _fan:
		var left := _serve_left(t)
		var flap := SERVE_FLAP * left * sin((1.0 - left) * SERVE_FLAPS * TAU)
		_fan.basis = _fan_rest * Basis(Vector3.UP, flap)


## 1 just after a serve, falling to 0 over SERVE_TIME.
func _serve_left(t: float) -> float:
	return clampf(1.0 - (t - _served_at) / SERVE_TIME, 0.0, 1.0)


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
	# lit while usable (a product stall easing a little from full stock toward its last piece),
	# dim when not: the same rule on every stall
	var boost: float = LookdevMaterials.TIER_BOOST[tier]
	var f := fill
	return {
		"tofu_interior": (lerpf(0.88, 1.0, f) if usable else CLOSED_LEVEL) + boost,
		"tofu_hot": lerpf(0.72, 1.0, f) if usable else 0.12,
		"steam": lerpf(0.6, 1.0, f) if usable else 0.0,
		"screen": (1.0 if usable else CLOSED_LEVEL) + boost * 0.6,
		"closed": 0.0 if usable else 1.0,
		"show": 1.0 if occupied else 0.0,
		"guest": 1 if occupied else 0,
	}


static func light(key: String, midnight: float) -> Variant:
	var pair: Array = LookdevMaterials.STALL_LIGHTING[key]
	if pair[0] is float:
		return lerpf(pair[0], pair[1], midnight)
	return (pair[0] as Vector3).lerp(pair[1], midnight)
