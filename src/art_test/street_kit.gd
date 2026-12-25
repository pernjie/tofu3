extends RefCounted
## Builds the terraced street from the modular street_*.glb kit and owns its backdrop
## materials (street_terrain / river_edge / street_haze). None of these surfaces ever gets
## an edo_outline next_pass: sumi ink is reserved for stalls, lanterns and spirits.
##
## Layout per lane (StreetLayout): one lane-deck segment per slot (plus EXT_SLOTS of street
## beyond each gate that fade into mist), retaining-wall segments centred on the slot
## boundaries (so the stone-lantern niches peek out between stalls), an entry gate on the
## left and an exit gate on the right. Lane 1 shows its riverside embankment; the wall behind
## the top lane is sunk to a low parapet so Lane 3's roofs silhouette against the skyline.

const StreetLayout = preload("res://src/art_test/street_layout.gd")
const TERRAIN_SHADER: Shader = preload("res://assets/shaders/street_terrain.gdshader")
const RIVER_SHADER: Shader = preload("res://assets/shaders/river_edge.gdshader")
const HAZE_SHADER: Shader = preload("res://assets/shaders/street_haze.gdshader")
const DECK_SCENE: PackedScene = preload("res://assets/models/street_lane_deck.glb")
const WALL_SCENE: PackedScene = preload("res://assets/models/street_retaining_wall.glb")
const PAD_SCENE: PackedScene = preload("res://assets/models/street_slot_pad.glb")
const GATE_ENTRY_SCENE: PackedScene = preload("res://assets/models/street_gate_entry.glb")
const GATE_EXIT_SCENE: PackedScene = preload("res://assets/models/street_gate_exit.glb")
const SKYLINE_SCENE: PackedScene = preload("res://assets/models/street_skyline.glb")

## Street segments beyond each gate (revealed on wide screens / at the 3-lane distance).
const EXT_SLOTS: int = 7
## Height of the parapet behind the top lane.
const PARAPET_H: float = 1.05
## Gates turn a little toward the camera so the archway reads from the 2.5D view.
const GATE_YAW: float = -0.42
## Chochin paper centres in gate-local space (tools/blender/build_street.py).
const ENTRY_LANTERN: Vector3 = Vector3(0.0, 2.3, 1.14)
const EXIT_LANTERN: Vector3 = Vector3(0.0, 1.88, 1.02)
const ENTRY_LIGHT: Vector3 = Vector3(1.0, 0.66, 0.34)
const EXIT_LIGHT: Vector3 = Vector3(0.62, 0.74, 1.0)

var terrain: ShaderMaterial
var river: ShaderMaterial
var haze: ShaderMaterial
var materials: Array[ShaderMaterial] = []
var river_node: MeshInstance3D
var skyline: Node3D
## Vector2i(lane, slot) -> pad root.
var pads: Dictionary = {}
## Per lane: [entry lantern world pos, exit lantern world pos].
var gate_lanterns: Array = []
var river_edge_z: float = 3.17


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
		"board_half_w": layout.board_half_w(),
	})
	river = _material(RIVER_SHADER, {})
	haze = _material(HAZE_SHADER, {})
	var n := layout.slots_per_lane
	for lane in StreetLayout.LANE_COUNT:
		var o := layout.lane_origin(lane)
		var lane_node := Node3D.new()
		lane_node.name = "Lane%d" % (lane + 1)
		parent.add_child(lane_node)
		for i in range(-EXT_SLOTS, n + EXT_SLOTS):
			var deck := _place(DECK_SCENE, lane_node, o + Vector3(layout.slot_x(i), 0.0, 0.0), terrain)
			(deck.find_child("Embankment", true, false) as Node3D).visible = lane == 0
		var wall_y := o.y if lane < StreetLayout.LANE_COUNT - 1 else o.y + PARAPET_H - layout.rise
		for i in range(-EXT_SLOTS - 1, n + EXT_SLOTS):
			var wall := _place(WALL_SCENE, lane_node, Vector3(layout.slot_x(i) + layout.slot_w * 0.5, wall_y, o.z),
					terrain)
			(wall.find_child("Niche", true, false) as Node3D).visible = posmod(i + lane, 2) == 0
		for slot in n:
			pads[Vector2i(lane, slot)] = _place(PAD_SCENE, lane_node, layout.slot_origin(lane, slot), terrain)
		var entry := _place(GATE_ENTRY_SCENE, lane_node, o + Vector3(layout.gate_x(true), 0.0, layout.walk_z), terrain)
		var exit := _place(GATE_EXIT_SCENE, lane_node, o + Vector3(layout.gate_x(false), 0.0, layout.walk_z), terrain)
		entry.rotation.y = GATE_YAW
		exit.rotation.y = -GATE_YAW
		gate_lanterns.append([entry.transform * ENTRY_LANTERN, exit.transform * EXIT_LANTERN])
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
	var top := layout.lane_origin(StreetLayout.LANE_COUNT - 1)
	skyline = _place(SKYLINE_SCENE, parent, Vector3(0.0, top.y + PARAPET_H, top.z + layout.back), haze)


func broadcast(param: StringName, value: Variant) -> void:
	for mat in materials:
		mat.set_shader_parameter(param, value)


func _place(scene: PackedScene, parent: Node3D, pos: Vector3, mat: ShaderMaterial) -> Node3D:
	var node := scene.instantiate() as Node3D
	node.position = pos
	parent.add_child(node)
	for mesh in node.find_children("*", "MeshInstance3D", true, false):
		var mi := mesh as MeshInstance3D
		mi.material_override = mat
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _material(shader: Shader, params: Dictionary) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	for key in params:
		mat.set_shader_parameter(key, params[key])
	materials.append(mat)
	return mat
