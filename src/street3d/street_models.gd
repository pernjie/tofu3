extends RefCounted
## The one lookup from game definitions to 3D street visuals (Street3DView), so undesigned
## content falls back cleanly in a single place:
##
##   stalls   operation_model "product" -> Product Stall (stall_tofu.glb), "service" and
##            "bulk_service" -> Service Stall (stall_theatre.glb). Per-stall models are not
##            designed yet; every stall of a model shares its baseline.
##   relics   no relic models yet: a small procedural stone toro (lantern shrine) in the
##            stall toon finish + sumi outline, its firebox glowing warm.
##   guests   every guest is the Basic Spirit Guest (spirit_base.glb). Bosses and midnight
##            parade beasts have no models yet; they fall back to the same spirit, larger and
##            tinted (beasts warm amber-jade, bosses lavender-gold) so they read apart.

const PRODUCT_STALL: PackedScene = preload("res://assets/models/stall_tofu.glb")
const SERVICE_STALL: PackedScene = preload("res://assets/models/stall_theatre.glb")
const SPIRIT: PackedScene = preload("res://assets/models/spirit_base.glb")
## Summoned spirit critters (tools/blender/build_critter.py): their own small body instead of the
## guest's, driven by CritterRig.
const CRITTERS: Dictionary = {
	"cat": preload("res://assets/models/critter_cat.glb"),
}
## StreetStall kinds by operation model (unknown models use the product baseline).
const STALL_KINDS: Dictionary = {"product": "tofu", "service": "theatre", "bulk_service": "theatre"}
const STALL_SCENES: Dictionary = {"tofu": PRODUCT_STALL, "theatre": SERVICE_STALL}
## Spirit looks: scale and body gradient (top, mid, bottom); empty colours = baseline palette.
const GUEST_LOOKS: Dictionary = {
	"guest": {"scale": 1.0, "colors": []},
	"boss": {"scale": 1.2, "colors": [Color(0.96, 0.9, 1.0), Color(0.86, 0.76, 1.0), Color(0.93, 0.78, 0.55)]},
	"beast": {"scale": 1.3, "colors": [Color(1.0, 0.9, 0.7), Color(0.98, 0.74, 0.5), Color(0.55, 0.8, 0.7)]},
}
## Relic toro: material codes follow tools/blender/edo_geo.py (0 solid, 3 lantern paper, 5 gold).
const RELIC_HEIGHT: float = 2.35
const RELIC_LIGHT: Vector3 = Vector3(0.0, 1.45, 0.0)

static var _relic_mesh: ArrayMesh


static func stall_kind(def: StallDefinition) -> String:
	return STALL_KINDS.get(def.operation_model if def else "", "tofu")


static func stall_scene(kind: String) -> PackedScene:
	return STALL_SCENES.get(kind, PRODUCT_STALL)


## The critter scene for a guest id, or null when it uses the guest body.
static func critter_scene(guest_id: String) -> PackedScene:
	return CRITTERS.get(guest_id) as PackedScene


static func guest_look(def: GuestDefinition) -> Dictionary:
	if def and def.is_mythical_beast:
		return GUEST_LOOKS["beast"]
	if def and def.is_boss:
		return GUEST_LOOKS["boss"]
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
