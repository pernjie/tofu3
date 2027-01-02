extends RefCounted
## The one lookup from game definitions to 3D street visuals (Street3DView), so undesigned
## content falls back cleanly in a single place:
##
##   stalls   a stall with its own model (STALL_MODELS, by stall id) uses it; every other stall
##            falls back to its operation model's baseline: "product" -> Product Stall
##            (stall_tofu.glb), "service" and "bulk_service" -> Service Stall (stall_theatre.glb).
##            The roof is separate and follows the stall's need, whatever body it uses
##            (STALL_ROOFS): Hotpot is a Food stall on the service body, so it wears the Food roof.
##   relics   no relic models yet: a small procedural stone toro (lantern shrine) in the
##            stall toon finish + sumi outline, its firebox glowing warm.
##   guests   every guest is the Basic Spirit Guest (spirit_base.glb). Bosses are legends, not
##            spirits: they float on the same hem but have a body of their own (boss_base.glb:
##            neck, broad shoulders, longer robe, sleeves and hands, fierce face), larger and in
##            their own body colour. Midnight parade beasts have no models yet; they fall back to
##            the spirit, larger and tinted warm amber-jade.

const PRODUCT_STALL: PackedScene = preload("res://assets/models/stall_tofu.glb")
const SERVICE_STALL: PackedScene = preload("res://assets/models/stall_theatre.glb")
const SPIRIT: PackedScene = preload("res://assets/models/spirit_base.glb")
## The bosses' shared body (tools/blender/build_boss.py), driven by the same SpiritRig.
const BOSS: PackedScene = preload("res://assets/models/boss_base.glb")
## Summoned spirit critters (tools/blender/build_critter.py): their own small body instead of the
## guest's, driven by CritterRig.
const CRITTERS: Dictionary = {
	"cat": preload("res://assets/models/critter_cat.glb"),
}
## Midnight parade beasts with their own body (tools/blender/build_beast.py), driven by BeastRig:
## glowing paper-lantern animals rather than spirits. A beast without one yet uses the guest body
## in the "beast" look.
static var _beast_lengths: Dictionary = {}
const BEASTS: Dictionary = {
	"tanuki": preload("res://assets/models/beast_tanuki.glb"),
	"nine_tailed_fox": preload("res://assets/models/beast_nine_tailed_fox.glb"),
	"qilin": preload("res://assets/models/beast_qilin.glb"),
	"baku": preload("res://assets/models/beast_baku.glb"),
	"hanzaki": preload("res://assets/models/beast_hanzaki.glb"),
	"akashita": preload("res://assets/models/beast_akashita.glb"),
	"kappa": preload("res://assets/models/beast_kappa.glb"),
}
## Imps (tools/blender/build_imp.py): every Imp is the one shared body (StreetImp), in its own body
## colour, holding its own prop, both from its data (ImpDefinition.body_color / prop). A new prop is
## a model there plus its id here.
const IMP: PackedScene = preload("res://assets/models/imp_base.glb")
const IMP_PROPS: Dictionary = {
	"pellet_drum": preload("res://assets/models/imp_prop_pellet_drum.glb"),
}
## StreetStall kinds by operation model (unknown models use the product baseline).
const STALL_KINDS: Dictionary = {"product": "tofu", "service": "theatre", "bulk_service": "theatre"}
const STALL_SCENES: Dictionary = {"tofu": PRODUCT_STALL, "theatre": SERVICE_STALL}
## Stall roofs by need (tools/blender/build_stall_roofs.py): red Food gable, teal Joy hip, and
## the pearl-white "wild" gable for a stall that serves any need (Paper Offerings). A new need
## adds its roof model here. Any other
## need falls back to Food. Every stall body is the same size, so any roof fits any body.
const STALL_ROOFS: Dictionary = {
	"food": preload("res://assets/models/roof_food.glb"),
	"joy": preload("res://assets/models/roof_joy.glb"),
	"any": preload("res://assets/models/roof_any.glb"),
}
## The need a look-dev stall without one wears the roof of (its kind's usual need).
const KIND_NEEDS: Dictionary = {"tofu": "food", "theatre": "joy"}
## Stalls with a model of their own, by stall id. Each is built on its operation model's baseline
## (the same node names, so StreetStall drives it as that kind) and may add moving parts
## (StreetStall: Sway_N, ServeFan). coal_breath: how far its charcoal's glow slowly rises and
## falls (0 = steady, as on the baseline). steam: how the steam over its Anchor_Steam_N looks,
## "puffs" (the tofu wok's, the default) or "wisp" (one curling ribbon, the Barley Tea's kettle).
const STALL_MODELS: Dictionary = {
	"unagi": {"scene": preload("res://assets/models/stall_unagi.glb"), "kind": "tofu", "coal_breath": 0.15},
	"oden": {"scene": preload("res://assets/models/stall_oden.glb"), "kind": "tofu", "coal_breath": 0.1,
			"steam": "wisp"},
	"barley_tea": {"scene": preload("res://assets/models/stall_barley.glb"), "kind": "tofu", "coal_breath": 0.15,
			"steam": "wisp"},
	"ghost_stories": {"scene": preload("res://assets/models/stall_ghost.glb"), "kind": "theatre"},
	"sumo_ring": {"scene": preload("res://assets/models/stall_sumo.glb"), "kind": "theatre"},
	"stone_stacking": {"scene": preload("res://assets/models/stall_stones.glb"), "kind": "theatre"},
	"hotpot": {"scene": preload("res://assets/models/stall_hotpot.glb"), "kind": "theatre"},
	"teahouse": {"scene": preload("res://assets/models/stall_teahouse.glb"), "kind": "theatre"},
	"footbath": {"scene": preload("res://assets/models/stall_footbath.glb"), "kind": "theatre"},
}
## Spirit looks: scale and body gradient (top, mid, bottom); empty colours = baseline palette.
const GUEST_LOOKS: Dictionary = {
	"guest": {"scale": 1.0, "colors": []},
	"boss": {"scale": 1.3, "colors": []},
	"beast": {"scale": 1.3, "colors": [Color(1.0, 0.9, 0.7), Color(0.98, 0.74, 0.5), Color(0.55, 0.8, 0.7)]},
}
## Each boss's own body gradient (top, mid, bottom), or one per form when its forms are different
## creatures (the red Tengu is crimson, the crow Tengu indigo-black). Body colour is kept free for
## game state on every other guest; a boss is the exception, so it reads as a boss at a glance
## (Pern Jie 2026-12-28).
const BOSS_COLORS: Dictionary = {
	"tengu": {
		"red": [Color(1.0, 0.8, 0.76), Color(0.9, 0.5, 0.52), Color(0.66, 0.3, 0.4)],
		"crow": [Color(0.5, 0.56, 0.78), Color(0.27, 0.27, 0.48), Color(0.15, 0.13, 0.27)],
	},
	"monkey_king": [Color(0.88, 0.64, 0.42), Color(0.7, 0.43, 0.25), Color(0.47, 0.27, 0.15)],
}
## How a boss arrives on the street, in place of the guests' rise from the river mist, on the
## spot where it will stand (StreetGuest.entry_animation): the Tengu spins down out of a
## whirlwind; the Monkey King somersaults down onto his golden cloud. His clones pop out of a puff
## of golden hairs instead (StreetGuest.clone_animation).
const ENTRIES: Dictionary = {"tengu": "whirlwind", "monkey_king": "cloud"}
## How a guest's change of form looks (FormPuff styles): the Tengu turns between its red and crow
## forms in a burst of black feathers; everyone else in the lavender puff.
const FORM_PUFFS: Dictionary = {"tengu": "feathers"}
## Relic toro: material codes follow tools/blender/edo_geo.py (0 solid, 3 lantern paper, 5 gold).
const RELIC_HEIGHT: float = 2.35
const RELIC_LIGHT: Vector3 = Vector3(0.0, 1.45, 0.0)

static var _relic_mesh: ArrayMesh


static func stall_kind(def: StallDefinition) -> String:
	var own: Dictionary = STALL_MODELS.get(def.id if def else "", {})
	if not own.is_empty():
		return own["kind"]
	return STALL_KINDS.get(def.operation_model if def else "", "tofu")


## The scene a stall is built from: its own model, or its kind's baseline.
static func stall_model_scene(def: StallDefinition) -> PackedScene:
	var own: Dictionary = STALL_MODELS.get(def.id if def else "", {})
	if not own.is_empty():
		return own["scene"]
	return stall_scene(stall_kind(def))


## The StreetStall spec for a live stall: its kind, its need (for the roof), plus its own model's
## options. need: the stall's current need, when a skill has changed it from the definition's.
static func stall_spec(def: StallDefinition, need: String = "") -> Dictionary:
	var own: Dictionary = STALL_MODELS.get(def.id if def else "", {})
	var kind := stall_kind(def)
	if need.is_empty():
		need = def.need_type if def and not def.need_type.is_empty() else KIND_NEEDS.get(kind, "food")
	return {"kind": kind, "need": need, "coal_breath": own.get("coal_breath", 0.0), "steam": own.get("steam", "puffs")}


## The roof scene for a need ("food", "joy", "any"); anything else wears the Food roof.
static func stall_roof_scene(need: String) -> PackedScene:
	return STALL_ROOFS.get(need, STALL_ROOFS["food"])


static func stall_scene(kind: String) -> PackedScene:
	return STALL_SCENES.get(kind, PRODUCT_STALL)


## The critter scene for a guest id, or null when it uses the guest body.
static func critter_scene(guest_id: String) -> PackedScene:
	return CRITTERS.get(guest_id) as PackedScene


## The beast scene for a guest id, or null when it has no beast body of its own.
static func beast_scene(guest_id: String) -> PackedScene:
	return BEASTS.get(guest_id) as PackedScene


## The room a beast takes along a crowded walkway tile (glb units, at scale 1), or 0 without one:
## a beast walks side-on, so twice its longer reach from where it stands, nose or tail.
static func beast_length(guest_id: String) -> float:
	if _beast_lengths.has(guest_id):
		return _beast_lengths[guest_id]
	var scene := beast_scene(guest_id)
	var length := 0.0
	if scene:
		var node := scene.instantiate() as Node3D
		# room for its longer end on both sides of where it stands, since it may face either way
		# (the Fox's fan reaches much further back than its nose does forward)
		for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
			var box := mesh.get_aabb()
			length = maxf(length, 2.0 * maxf(-box.position.z, box.end.z))
		node.free()
	_beast_lengths[guest_id] = length
	return length


## The body scene a guest is built on: its critter or beast body, the bosses' body, or the guest
## spirit.
static func guest_scene(def: GuestDefinition) -> PackedScene:
	var critter := critter_scene(def.id if def else "")
	if critter:
		return critter
	var beast := beast_scene(def.id if def else "")
	if beast:
		return beast
	if def and def.is_boss:
		return BOSS
	return SPIRIT


## A guest's look in one of its forms ("" = the form it starts in): its scale and body colours.
static func guest_look(def: GuestDefinition, form: String = "") -> Dictionary:
	if def and def.is_mythical_beast:
		# a beast with its own body is built to size and painted in its own colours
		return {"scale": 1.0, "colors": []} if BEASTS.has(def.id) else GUEST_LOOKS["beast"]
	if def and def.is_boss:
		var look: Dictionary = GUEST_LOOKS["boss"].duplicate()
		var colors: Variant = BOSS_COLORS.get(def.id, [])
		if colors is Dictionary:
			var by_form: Dictionary = colors
			colors = by_form.get(form, by_form.values()[0])
		look["colors"] = colors
		return look
	return GUEST_LOOKS["guest"]


## Shared relic fallback mesh: a squat stone toro with a glowing paper firebox.
static func relic_mesh() -> ArrayMesh:
	if _relic_mesh:
		return _relic_mesh
	var stone := Color(0.46, 0.43, 0.52, 0.0)
	var stone_dark := Color(0.3, 0.27, 0.36, 0.0)
	var paper := Color(1.0, 0.82, 0.52, 0.9)
	var gold := Color(0.86, 0.66, 0.32, 0.0)
	var mesh := ArrayMesh.new()
	_add_box(mesh, Vector3(0.0, 0.11, 0.0), Vector3(1.5, 0.22, 1.2), stone_dark, 0)
	_add_box(mesh, Vector3(0.0, 0.34, 0.0), Vector3(1.05, 0.24, 0.85), stone, 0)
	_add_cylinder(mesh, Vector3(0.0, 0.78, 0.0), 0.2, 0.24, 0.64, stone, 0, 8)
	_add_box(mesh, Vector3(0.0, 1.14, 0.0), Vector3(0.9, 0.12, 0.8), stone_dark, 0)
	_add_box(mesh, Vector3(0.0, 1.45, 0.0), Vector3(0.62, 0.5, 0.55), paper, 3)
	_add_cylinder(mesh, Vector3(0.0, 1.86, 0.0), 0.06, 0.72, 0.32, stone_dark, 0, 4)
	_add_cylinder(mesh, Vector3(0.0, 2.1, 0.0), 0.0, 0.11, 0.24, gold, 5, 6)
	_add_box(mesh, Vector3(0.0, 2.27, 0.0), Vector3(0.1, 0.1, 0.1), gold, 5)
	_relic_mesh = mesh
	return mesh


static func _add_box(mesh: ArrayMesh, centre: Vector3, size: Vector3, color: Color, mat: int) -> void:
	var box := BoxMesh.new()
	box.size = size
	_add_part(mesh, box, centre, color, mat)


static func _add_cylinder(mesh: ArrayMesh, centre: Vector3, top: float, bottom: float, height: float, color: Color,
		mat: int, segments: int) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = top
	cyl.bottom_radius = bottom
	cyl.height = height
	cyl.radial_segments = segments
	cyl.rings = 1
	_add_part(mesh, cyl, centre, color, mat)


## Bakes a primitive into `mesh` with the edo_toon vertex channels: COLOR = rgb + emissive,
## UV2 = (material code, sumi ink weight).
static func _add_part(mesh: ArrayMesh, prim: PrimitiveMesh, centre: Vector3, color: Color, mat: int) -> void:
	var arrays := prim.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var colors := PackedColorArray()
	var uv2 := PackedVector2Array()
	for i in verts.size():
		verts[i] += centre
		colors.append(color)
		uv2.append(Vector2(mat, 1.0))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
