extends RefCounted
## Builds the terraced street from the modular street_*.glb kit and owns its backdrop
## materials (street_terrain / river_edge / street_haze). None of these surfaces ever gets
## an edo_outline next_pass: sumi ink is reserved for stalls, lanterns and spirits.
##
## Layout per lane (StreetLayout): one two-zone lane-deck segment per slot (plus EXT_SLOTS of
## street beyond each end that fade into mist), retaining-wall segments centred on the slot
## boundaries (stone-lantern niches peek out between stalls, arched culverts show behind
## empty pads, moss drapes over the upper lip on timber brackets) and quiet side-buffer props
## (closed townhouses, bamboo, pines, crates) past the route pieces. Lane 1 shows its
## riverside embankment; the wall behind the top lane is sunk to a low parapet so Lane 3's
## roofs silhouette against the skyline.
##
## Snake route (one per street): the river-dock entry archway at Lane 1's left end, a stair
## flight at the far end of every lane but the top one, and a moon-gate exit at the far end
## of each lane; set_active_lanes() shows only the stairs between active lanes and the exit
## of the highest active lane.

const StreetLayout = preload("res://src/street3d/street_layout.gd")
const TERRAIN_SHADER: Shader = preload("res://assets/shaders/street_terrain.gdshader")
const RIVER_SHADER: Shader = preload("res://assets/shaders/river_edge.gdshader")
const HAZE_SHADER: Shader = preload("res://assets/shaders/street_haze.gdshader")
const DECK_SCENE: PackedScene = preload("res://assets/models/street_lane_deck.glb")
const WALL_SCENE: PackedScene = preload("res://assets/models/street_retaining_wall.glb")
const PAD_SCENE: PackedScene = preload("res://assets/models/street_slot_pad.glb")
const STAIRS_SCENE: PackedScene = preload("res://assets/models/street_stairs.glb")
const ENTRY_SCENE: PackedScene = preload("res://assets/models/street_entry_dock.glb")
const EXIT_SCENE: PackedScene = preload("res://assets/models/street_exit_moongate.glb")
const PROPS_SCENE: PackedScene = preload("res://assets/models/street_buffer_props.glb")
const SKYLINE_SCENE: PackedScene = preload("res://assets/models/street_skyline.glb")

## Street segments beyond each end (revealed on wide screens / at the 3-lane distance).
const EXT_SLOTS: int = 7
## Height of the parapet behind the top lane.
const PARAPET_H: float = 1.05
const MOSS_VARIANTS: int = 3
const ENTRY_LIGHT: Vector3 = Vector3(1.0, 0.66, 0.34)
const TORO_LIGHT: Vector3 = Vector3(1.0, 0.6, 0.3)
const GLOW_LIGHT: Vector3 = Vector3(0.9, 0.9, 0.66)
const BRAZIER_LIGHT: Vector3 = Vector3(1.0, 0.54, 0.26)
const StreetLights = preload("res://src/street3d/street_lights.gd")
## Route light strength on the real lights (entry chochin, stair toro, moon-gate glow, brazier).
const ROUTE_GAIN: float = 1.6
## Side-buffer props per lane end: [piece, distance beyond the board edge, lane-local z, yaw,
## x scale]. Three arrangements rotate by lane / side so the periphery never reads as a
## stamped column of identical townhouses.
const BUFFER_SETS: Array = [
	[["Crates", 3.1, -0.55, 0.15, 1.0], ["Townhouse", 5.9, -1.55, 0.0, 1.0], ["Bamboo", 8.7, -1.2, 0.0, 1.0],
		["Pine", 10.6, -0.7, 0.4, 1.0], ["Townhouse", 13.7, -1.55, 0.0, 0.86], ["Bamboo", 16.4, -1.1, 1.3, 1.0]],
	[["Crates", 3.0, -0.75, -0.3, 1.0], ["Pine", 4.9, -1.0, -0.5, 0.9], ["Townhouse", 8.1, -1.55, 0.0, 1.08],
		["Bamboo", 10.9, -1.25, 0.7, 1.0], ["Pine", 13.2, -0.9, 1.6, 1.1], ["Townhouse", 16.3, -1.55, 0.0, 0.9]],
	[["Crates", 3.2, -0.4, 2.6, 0.9], ["Bamboo", 5.0, -1.3, 2.1, 1.0], ["Pine", 7.0, -0.8, -0.9, 1.0],
		["Townhouse", 10.2, -1.55, 0.0, 0.94], ["Bamboo", 12.9, -1.2, -0.4, 1.0], ["Townhouse", 15.9, -1.55, 0.0, 1.05]],
]

var terrain: ShaderMaterial
var river: ShaderMaterial
var haze: ShaderMaterial
var materials: Array[ShaderMaterial] = []
var river_node: MeshInstance3D
var skyline: Node3D
## Vector2i(lane, slot) -> pad root.
var pads: Dictionary = {}
## Vector2i(lane, slot) -> the wall culvert behind that slot's pad (lanes below the top).
var culverts: Dictionary = {}
## Real route lights: [OmniLight3D, colour, strength, flickers]. Each is a child of its route
## piece, so it shows and hides with the stairs / moon gate for the active lanes.
var _route_lights: Array = []
var entry: Node3D
## Stair flight from lane i up to lane i + 1.
var stairs: Array[Node3D] = []
## Moon gate shown when i + 1 lanes are active.
var exits: Array[Node3D] = []
## World light positions: the two entry chochin, each stair's corner toro and each exit's
## [glow, brazier].
var entry_lights: Array[Vector3] = []
var stair_lights: Array[Vector3] = []
var exit_lights: Array = []
var river_edge_z: float = 2.92
var active_lanes: int = 0


## Lane metrics exported as glTF extras by the street kit (fallback: StreetLayout defaults).
static func read_metrics() -> Dictionary:
	var deck := DECK_SCENE.instantiate()
	var root := deck.find_child("StreetLaneDeck", true, false)
	var extras: Dictionary = root.get_meta("extras", {}) if root else {}
	deck.free()
	return extras


func build(parent: Node3D, layout: StreetLayout) -> void:
	terrain = _material(TERRAIN_SHADER, {
		"rise": layout.rise, "walk_z": layout.walk_z, "pad_half": layout.pad_half,
		"board_half_w": layout.board_half_w() + layout.route_gap + StreetLayout.ROUTE_HALF_W,
		"emissive_hdr": 1.35,
	})
	river = _material(RIVER_SHADER, {})
	haze = _material(HAZE_SHADER, {})
	var n := layout.slots_per_lane
	for lane in StreetLayout.LANE_COUNT:
		var o := layout.lane_origin(lane)
		var top := lane == StreetLayout.LANE_COUNT - 1
		var lane_node := Node3D.new()
		lane_node.name = "Lane%d" % (lane + 1)
		parent.add_child(lane_node)
		for i in range(-EXT_SLOTS, n + EXT_SLOTS):
			var deck := _place(DECK_SCENE, lane_node, o + Vector3(layout.slot_x(i), 0.0, 0.0), terrain)
			_child(deck, "Embankment").visible = lane == 0
		var wall_y := o.y if not top else o.y + PARAPET_H - layout.rise
		for i in range(-EXT_SLOTS - 1, n + EXT_SLOTS):
			var wall := _place(WALL_SCENE, lane_node, Vector3(layout.slot_x(i) + layout.slot_w * 0.5, wall_y, o.z),
					terrain)
			_child(wall, "Niche").visible = not top and posmod(i + lane, 2) == 0
			_child(wall, "Brackets").visible = not top
			# culvert sits on the slot centre at the wall foot: behind empty pads (see
			# set_slot_occupied) and out on the street extension, never right behind a route piece
			var on_board := i >= 0 and i < n
			var beyond := not on_board and i != -1 and i != n and posmod(i * 7 + lane * 3, 3) == 0
			var culvert := _child(wall, "Culvert")
			culvert.visible = not top and (on_board or beyond)
			if on_board and not top:
				culverts[Vector2i(lane, i)] = culvert
			var moss_pick := posmod(i * 5 + lane * 11 + 2, MOSS_VARIANTS * 2 + 1)
			for v in MOSS_VARIANTS:
				_child(wall, "Moss_%d" % v).visible = moss_pick == v
		for slot in n:
			pads[Vector2i(lane, slot)] = _place(PAD_SCENE, lane_node, layout.slot_origin(lane, slot), terrain)
		_place_buffer(lane_node, layout, lane)
	_build_route(parent, layout)
	_place_river_props(parent, layout)
	# calm river below Lane 1's embankment (toe of the battered face at the water line)
	river_edge_z = layout.front + 0.32
	river_node = MeshInstance3D.new()
	river_node.name = "River"
	var plane := PlaneMesh.new()
	plane.size = Vector2(360.0, 90.0)
	river_node.mesh = plane
	river_node.position = Vector3(0.0, layout.river_y, river_edge_z - 0.4 + 45.0)
	river_node.material_override = river
	river_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(river_node)
	river.set_shader_parameter("edge_z", river_edge_z)
	var top_o := layout.lane_origin(StreetLayout.LANE_COUNT - 1)
	skyline = _place(SKYLINE_SCENE, parent, Vector3(0.0, top_o.y + PARAPET_H, top_o.z + layout.back), haze)
	set_active_lanes(StreetLayout.LANE_COUNT)


## Shows the stairs between active lanes and the moon gate at the top active lane's far end.
func set_active_lanes(value: int) -> void:
	active_lanes = clampi(value, 1, StreetLayout.LANE_COUNT)
	for i in stairs.size():
		stairs[i].visible = i < active_lanes - 1
	for i in exits.size():
		exits[i].visible = i == active_lanes - 1


## A stall / relic on a slot hides its inlaid pad and the culvert peeking out behind it.
func set_slot_occupied(key: Vector2i, occupied: bool) -> void:
	if pads.has(key):
		(pads[key] as Node3D).visible = not occupied
	if culverts.has(key):
		(culverts[key] as Node3D).visible = not occupied


## Route lights: [[world pos, colour, strength], ...] for the river reflections and FX.
func route_lights(flick: float) -> Array:
	var out: Array = []
	for p in entry_lights:
		out.append([p, ENTRY_LIGHT, 0.55 * flick])
	for i in active_lanes - 1:
		out.append([stair_lights[i], TORO_LIGHT, 0.24 * flick])
	var ex: Array = exit_lights[active_lanes - 1]
	out.append([ex[0], GLOW_LIGHT, 0.5])
	out.append([ex[1], BRAZIER_LIGHT, 0.3 * flick])
	return out


## Pushes the route lights' flicker / midnight strength (k = the stall light midnight boost).
func update_lights(flick: float, k: float = 1.0) -> void:
	for entry_light: Array in _route_lights:
		var f: float = flick if entry_light[3] else 1.0
		StreetLights.set_color(entry_light[0], (entry_light[1] as Vector3) * (float(entry_light[2]) * f * k * ROUTE_GAIN))


func broadcast(param: StringName, value: Variant) -> void:
	for mat in materials:
		mat.set_shader_parameter(param, value)


func _build_route(parent: Node3D, layout: StreetLayout) -> void:
	var route := Node3D.new()
	route.name = "Route"
	parent.add_child(route)
	entry = _place(ENTRY_SCENE, route, layout.entry_origin(), terrain)
	entry.name = "EntryDock"
	entry_lights = [_anchor(entry, "Light_0"), _anchor(entry, "Light_1")]
	for p in entry_lights:
		_add_route_light(entry, p, ENTRY_LIGHT, 0.55, true)
	for lower in StreetLayout.LANE_COUNT - 1:
		var flight := _place(STAIRS_SCENE, route, layout.stair_origin(lower), terrain)
		flight.name = "Stairs_L%d_L%d" % [lower + 1, lower + 2]
		var outer := "R" if layout.stair_side(lower) > 0 else "L"
		_child(flight, "Lantern_L").visible = outer == "L"
		_child(flight, "Lantern_R").visible = outer == "R"
		stairs.append(flight)
		stair_lights.append(_anchor(flight, "Light_" + outer))
		_add_route_light(flight, stair_lights[-1], TORO_LIGHT, 0.24, true)
	for active in range(1, StreetLayout.LANE_COUNT + 1):
		var gate := _place(EXIT_SCENE, route, layout.exit_origin(active), terrain)
		gate.name = "MoonGate_%dLanes" % active
		var outer := "R" if layout.exit_side(active) > 0 else "L"
		_child(gate, "Brazier_L").visible = outer == "L"
		_child(gate, "Brazier_R").visible = outer == "R"
		exits.append(gate)
		exit_lights.append([_anchor(gate, "Light_Glow"), _anchor(gate, "Light_Brazier_" + outer)])
		_add_route_light(gate, exit_lights[-1][0], GLOW_LIGHT, 0.3, false)
		_add_route_light(gate, exit_lights[-1][1], BRAZIER_LIGHT, 0.3, true)


func _place_buffer(lane_node: Node3D, layout: StreetLayout, lane: int) -> void:
	for side in [-1, 1]:
		var set_i := posmod(lane * 2 + (1 if side > 0 else 0), BUFFER_SETS.size())
		for entry_spec: Array in BUFFER_SETS[set_i]:
			var x: float = side * (layout.board_half_w() + float(entry_spec[1]))
			var pos := layout.lane_origin(lane) + Vector3(x, 0.0, float(entry_spec[2]))
			var prop := _place_prop(lane_node, entry_spec[0], pos, float(entry_spec[3]) * side)
			prop.scale.x = float(entry_spec[4])


func _place_river_props(parent: Node3D, layout: StreetLayout) -> void:
	var node := Node3D.new()
	node.name = "RiverProps"
	parent.add_child(node)
	var edge := layout.board_half_w()
	var f := layout.front
	var y := layout.river_y
	_place_prop(node, "Sampan", Vector3(edge + 6.4, y, f + 2.7), 0.12)
	_place_prop(node, "Pilings", Vector3(edge + 3.9, y, f + 1.5), 0.3)
	_place_prop(node, "Pilings", Vector3(edge + 9.6, y, f + 3.6), -0.6)
	_place_prop(node, "Pilings", Vector3(-edge - 6.6, y, f + 2.3), 1.1)
	_place_prop(node, "Sampan", Vector3(-edge - 10.5, y, f + 3.4), -0.2)


func _place_prop(parent: Node3D, piece: String, pos: Vector3, yaw: float) -> Node3D:
	var prop := _place(PROPS_SCENE, parent, pos, terrain)
	prop.rotation.y = yaw
	prop.name = "%s_%d" % [piece, parent.get_child_count()]
	for child in prop.find_children("*", "MeshInstance3D", true, false):
		(child as Node3D).visible = child.name == piece
	return prop


func _place(scene: PackedScene, parent: Node3D, pos: Vector3, mat: ShaderMaterial) -> Node3D:
	var node := scene.instantiate() as Node3D
	node.position = pos
	parent.add_child(node)
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _add_route_light(piece: Node3D, world_pos: Vector3, rgb: Vector3, strength: float, flickers: bool) -> void:
	var light := StreetLights.make(StreetLights.ROUTE, rgb * strength * ROUTE_GAIN)
	light.name = "RouteLight_%d" % _route_lights.size()
	light.position = piece.transform.affine_inverse() * world_pos
	piece.add_child(light)
	_route_lights.append([light, rgb, strength, flickers])


static func _child(node: Node, child_name: String) -> Node3D:
	return node.find_child(child_name, true, false) as Node3D


## World position of an empty exported by the street kit.
static func _anchor(node: Node3D, anchor_name: String) -> Vector3:
	var a := _child(node, anchor_name)
	return node.transform * a.position if a else node.position


func _material(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key in params:
		mat.set_shader_parameter(key, params[key])
	materials.append(mat)
	return mat
