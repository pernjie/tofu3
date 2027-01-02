extends RefCounted
## One locked-baseline stall placed on the terraced street (tofu = product, theatre = service).
##
## Same diegetic state as the two-stall sandbox (stall_spirit_sandbox.gd): nested roof tiers,
## counter goods, puppet-screen glow and its enhancement lanterns: one chochin on each side hook,
## then small chains of them, with a gold tally bead past what they show (lantern_chain.gd). Stock /
## occupancy show on the shared slot markers (stall_markers.gd), which count the real stock or
## guests; the model's own pip bar is hidden. Its warm interior and each side's lantern chain are
## real OmniLight3Ds (street_lights.gd), so their glow also falls on neighbouring stalls, the street
## and passing spirits. Each placed stall owns its materials so neighbouring stalls can show
## different states.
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
const LanternChain = preload("res://src/street3d/lantern_chain.gd")
const LookdevMaterials = preload("res://src/street3d/edo_materials.gd")
const StreetLights = preload("res://src/street3d/street_lights.gd")
const StallMarkers = preload("res://src/street3d/stall_markers.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
## Interior light sits just inside the front opening, so its pool spills out onto the walkway.
const INTERIOR_FORWARD: float = 1.45
## The enhancement lanterns' emblems, taken in turn in the order the stall gained its enhancements
## (only Fresh and Exotic are designed; HanafudaCardAdapter.CHARM_EMBLEMS alternates them the same
## way), and the light each casts.
const LANTERN_SCENES: Array[PackedScene] = [
	preload("res://assets/models/lantern_fresh.glb"),
	preload("res://assets/models/lantern_exotic.glb"),
]
const LANTERN_LIGHTS: Array[String] = ["lantern_fresh", "lantern_exotic"]
## Triangle sampling step when reading what stands under the hooks.
const ROOM_STEP: float = 0.03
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
## The stall's enhancements: how many lanterns it would hang (LanternChain shows what fits).
var lantern_total: int = 0
## Where they hang now (LanternChain.layout): {columns, scale, tally}.
var lantern_layout: Dictionary = {}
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

## What stands under each hook, per model (scene path -> [left, right] clearance profiles,
## LanternChain.fits), read once from its meshes.
static var _near_cache: Dictionary = {}
static var _tally_mesh: ArrayMesh

var _hooks: Array[Node3D] = []
## One chain node per side hook, holding its lanterns, tally bead and light; it sways as one.
var _chains: Array[Node3D] = []
var _chain_rest: Array[Basis] = []
var _chain_lights: Array[OmniLight3D] = []
var _chain_colors: Array[String] = ["", ""]
## How far each chain swings (LanternChain.sway_angle).
var _chain_sway: Array[float] = [LanternChain.SWAY, LanternChain.SWAY]
var _lantern_key: int = -1
var _near: Array = []
var _roof: Node3D
var _roofs: Array[Node3D] = []
var _mats: LookdevMaterials
var _stock_full: Array[Node3D] = []
var _stock_half: Array[Node3D] = []
var _interior: OmniLight3D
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
	_mats = mats
	_hooks = [root.find_child("LanternHook_L") as Node3D, root.find_child("LanternHook_R") as Node3D]
	for i in LanternChain.SIDES:
		# chain space is the stall's (down is down whatever the hook's turn); the chain sways on it
		var chain := Node3D.new()
		chain.name = "Lanterns_%s" % ["L", "R"][i]
		_chain_rest.append(_hooks[i].basis.inverse())
		chain.basis = _chain_rest[i]
		_hooks[i].add_child(chain)
		_chains.append(chain)
		var lamp := StreetLights.make(StreetLights.LANTERN, Vector3.ZERO)
		lamp.name = "Light"
		chain.add_child(lamp)
		_chain_lights.append(lamp)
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
	_update_lanterns()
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
	lantern_total = maxi(p_lanterns, 0)
	occupied = p_occupied
	usable = p_usable
	set_tier(p_tier)
	_update_lanterns()


func has_guest() -> bool:
	return kind == "theatre" and levels["guest"] > 0


func has_stock() -> bool:
	return kind == "tofu" and marker_count > 0


func lantern_count() -> int:
	return lantern_total


## How many lanterns hang now (lantern_count() past what fits shows as the tally bead).
func shown_lanterns() -> int:
	return LanternChain.shown(lantern_layout)


## Whether a serve shows on this stall (it has a fan to flap).
func has_serve_motion() -> bool:
	return _fan != null


## A guest was just served here (clock time): the fan flaps and the coals flare.
func serve(t: float) -> void:
	_served_at = t


## The lantern chain on a side hook (0 left, 1 right): its lanterns, tally bead and light.
func lantern_chain(side: int) -> Node3D:
	return _chains[side]


## Lays the lanterns out again when the count changes (LanternChain): each side's chain gets its
## lanterns, top first, each keeping its enhancement's emblem, a tally bead on the bottom one past
## what fits, and its light in the middle of its paper.
func _update_lanterns() -> void:
	if lantern_total == _lantern_key:
		return
	_lantern_key = lantern_total
	if _near.is_empty():
		_near = _read_near()
	lantern_layout = LanternChain.layout(lantern_total, _near)
	var scale: float = lantern_layout["scale"]
	for side in LanternChain.SIDES:
		var chain := _chains[side]
		for child in chain.get_children():
			if child != _chain_lights[side]:
				chain.remove_child(child)
				child.free()
		var column: Array = lantern_layout["columns"][side]
		for k in column.size():
			var index: int = column[k]
			var lantern := LANTERN_SCENES[index % LANTERN_SCENES.size()].instantiate() as Node3D
			lantern.name = "Lantern_%d" % index
			lantern.position = Vector3(0.0, -LanternChain.lantern_drop(k, scale), 0.0)
			lantern.scale = Vector3.ONE * scale
			chain.add_child(lantern)
			_mats.apply_stall(lantern, material)
		_chain_colors[side] = "" if column.is_empty() else LANTERN_LIGHTS[int(column[0]) % LANTERN_LIGHTS.size()]
		_chain_lights[side].position = Vector3(0.0, -LanternChain.light_drop(column.size(), scale), 0.0)
		_chain_sway[side] = LanternChain.sway_angle(column.size(), scale, lantern_layout["tally"])
		if lantern_layout["tally"] and not column.is_empty():
			if _tally_mesh == null:
				_tally_mesh = StallMarkers.gold_bead()
			var bead := MeshInstance3D.new()
			bead.name = "Tally"
			bead.mesh = _tally_mesh
			bead.material_override = material
			bead.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			bead.position = Vector3(0.0, -LanternChain.tally_drop(column.size(), scale), LanternChain.TALLY_FORWARD)
			chain.add_child(bead)


## What stands under each side hook, as LanternChain's clearance profile: per depth band below the
## hook, how close the stall body comes to the chain's axis (INF where nothing is near), down to
## the ground. Read from the body's own meshes (goods and moving parts in their rest pose
## included; the roof stays above the hooks, rule 3) by sampling their triangles, once per model
## (every stall of it is the same). Within LanternChain.CORD_END under the hook is the hook's own
## hardware (its block, the beam the cord hangs in front of), which only the thin cord passes.
func _read_near() -> Array:
	var key := root.scene_file_path
	if not key.is_empty() and _near_cache.has(key):
		return _near_cache[key]
	var meshes: Array = []
	for node in _model_parts:
		if node is Node3D:
			_collect_meshes(node, (node as Node3D).transform, meshes)
	var out: Array = []
	for hook in _hooks:
		var near := PackedFloat32Array()
		near.resize(maxi(ceili(hook.position.y / LanternChain.BAND), 0))
		near.fill(INF)
		for entry: Array in meshes:
			_sample_near(entry[0], entry[1], hook.position, near)
		out.append(near)
	if not key.is_empty():
		_near_cache[key] = out
	return out


func _collect_meshes(node: Node, xform: Transform3D, out: Array) -> void:
	if node in _chains:
		return
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		out.append([(node as MeshInstance3D).mesh, xform])
	for child in node.get_children():
		if child is Node3D:
			_collect_meshes(child, xform * (child as Node3D).transform, out)


## Samples the mesh's triangles every ROOM_STEP and keeps, per depth band under `hook`, the
## closest any point comes to the hook's vertical axis (only points a chain could reach count).
static func _sample_near(mesh: Mesh, xform: Transform3D, hook: Vector3, near: PackedFloat32Array) -> void:
	var axis := Vector2(hook.x, hook.z)
	var reach := LanternChain.max_reach(hook.y)
	for s in mesh.get_surface_count():
		var arrays := mesh.surface_get_arrays(s)
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var indices := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			indices = arrays[Mesh.ARRAY_INDEX]
		var corners := indices.size() if not indices.is_empty() else verts.size()
		for t in range(0, corners - 2, 3):
			var tri: Array[Vector3] = []
			for corner in 3:
				tri.append(xform * verts[indices[t + corner] if not indices.is_empty() else t + corner])
			var a := tri[0]
			var b := tri[1]
			var c := tri[2]
			if minf(a.y, minf(b.y, c.y)) > hook.y - LanternChain.CORD_END \
					or maxf(a.x, maxf(b.x, c.x)) < axis.x - reach or minf(a.x, minf(b.x, c.x)) > axis.x + reach \
					or maxf(a.z, maxf(b.z, c.z)) < axis.y - reach or minf(a.z, minf(b.z, c.z)) > axis.y + reach:
				continue
			var edge := maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a)))
			var steps := clampi(ceili(edge / ROOM_STEP), 1, 100)
			for i in steps + 1:
				for j in steps + 1 - i:
					var p := a + (b - a) * (float(i) / steps) + (c - a) * (float(j) / steps)
					var depth := hook.y - p.y
					var band := floori(depth / LanternChain.BAND)
					if depth < LanternChain.CORD_END or band >= near.size():
						continue
					var d := Vector2(p.x, p.z).distance_to(axis)
					if d < near[band]:
						near[band] = d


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
	# one light and one halo per side's chain, whatever it holds, so the light budget stays put
	var lit: Array = []
	for i in LanternChain.SIDES:
		var chain := _chains[i]
		chain.visible = _chain_colors[i] != ""
		var sway: float = _chain_sway[i] * sin(t * 1.3 + i * 1.9 + root.position.x)
		chain.basis = _chain_rest[i] * Basis(Vector3.BACK, sway) * Basis(Vector3.RIGHT, 0.5 * sway)
		if chain.visible:
			var p := root.position + _hooks[i].position + _chain_lights[i].position
			var c: Vector3 = light(_chain_colors[i], midnight)
			StreetLights.set_color(_chain_lights[i], c * (0.7 * k * flick))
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
	s = (s + 0.08 * _lit_chains()) * pool_k
	return [c, s]


## Side chains with a lantern on them (each casts one light).
func _lit_chains() -> int:
	return _chain_colors.size() - _chain_colors.count("")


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
