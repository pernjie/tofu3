extends RefCounted
## A stall's slot markers (pips), shared by every stall: one lens per real stock or guest place,
## counted rather than shown as a share (stall variant guidelines, rule 8).
##
##   lit lens      one stock (product) or one guest inside (service)
##   dark lens     an empty place, up to the stall's usual amount (restock amount or capacity)
##   dim lens      while a product stall waits to restock, its places fill up again dimly
##   gold bead     past 5, a larger gold bead stands for 5, as on an Edo abacus (soroban): 7 is
##                 one gold bead and 2 lit lenses
##
## Everything sits in one row, gold beads first, centred on the model's marker panel (every
## stall's panel is the same width, stall_roofs.STALL_COUNTER_HW). The row holds 7 places, so
## every count up to 23 shows exactly (23 is 4 gold beads and 3 lenses). From 24 the row is all
## gold, 7 beads: "more than 23", never a lower number that looks exact.
##
## Built as one mesh in the edo_toon channels (COLOR = rgb + emissive, UV2 = (material code, ink
## weight), UV = (index, state)): the stall shader reads the state from UV.y on its pip material
## (edo_toon.gdshader), so the markers need no per-frame work and rebuild only when they change.
## The mesh's origin is the marker bar's front face (the model's Anchor_Markers).

## Lens states in UV.y for the pip material.
const LIT: float = 1.0
const DIM: float = 2.0
const GOLD: float = 3.0
const DARK: float = 4.0
## Places in the row (gold beads and lenses together), and the highest count it shows exactly.
const ROW: int = 7
const MAX_EXACT: int = 23
const SPACING: float = 0.24
const LENS_R: float = 0.07
const GOLD_R: float = 0.08
## A lens's cup rim, and a lone gold bead's dark backing disc, as shares of its radius.
const RIM_SCALE: float = 1.32
const BACKING_SCALE: float = 1.5
const BAR_HALF_H: float = 0.105
const BAR_COLOR: Color = Color(0.165, 0.098, 0.082, 0.0)
## A dark bronze cup for lenses, so an empty one stays dark even under a bright stage light; a
## bright gold one for the gold beads.
const RIM_COLOR: Color = Color(0.36, 0.25, 0.16, 0.0)
const GOLD_RIM: Color = Color(0.86, 0.64, 0.26, 0.0)
const MAT_GOLD: int = 5
const MAT_PIP: int = 4


## What to show for `count` (stock or guests), against the stall's usual `full` amount, with
## `refill` (0..1) of the way to its next restock while it waits empty (0 = not waiting).
## Returns {gold: int, units: Array[float] of lens states, left to right after the gold beads}.
static func layout(count: int, full: int, refill: float = 0.0) -> Dictionary:
	count = maxi(count, 0)
	full = maxi(full, 0)
	if count > MAX_EXACT:
		var all_gold: Array[float] = []
		return {"gold": ROW, "units": all_gold}
	var gold := 0
	var lit := count
	if count > 5:
		gold = count / 5
		lit = count - gold * 5
	var places := mini(ROW - gold, maxi(full - gold * 5, lit)) if gold > 0 else mini(ROW, maxi(full, count))
	var units: Array[float] = []
	var dim := 0
	if count == 0 and refill > 0.0:
		dim = mini(ceili(places * refill), places)
	for i in places:
		if i < lit:
			units.append(LIT)
		elif i < dim:
			units.append(DIM)
		else:
			units.append(DARK)
	return {"gold": gold, "units": units}


## The marker mesh for a layout (see layout()); null when there is nothing to show.
static func build(spec: Dictionary) -> ArrayMesh:
	var gold: int = spec["gold"]
	var units: Array = spec["units"]
	if gold == 0 and units.is_empty():
		return null
	var mesh := ArrayMesh.new()
	var n := gold + units.size()
	var half_w := (n - 1) * SPACING / 2.0 + SPACING * 0.5
	# the wooden bar the lenses sit in, one row, centred on the anchor
	_add_box(mesh, Vector3(0.0, 0.0, -0.022), Vector3(half_w * 2.0, BAR_HALF_H * 2.0, 0.044), BAR_COLOR, 0, 0.6)
	for i in n:
		var x := (i - (n - 1) / 2.0) * SPACING
		if i < gold:
			_add_lens(mesh, Vector3(x, 0.0, 0.0), GOLD_R, GOLD, GOLD_RIM)
		else:
			_add_lens(mesh, Vector3(x, 0.0, 0.0), LENS_R, units[i - gold], RIM_COLOR)
	return mesh


## One gold bead on a small disc of the marker bar's dark wood, facing the street, centred on the
## origin: the enhancement lanterns' tally bead (LanternChain), so "more than shown" reads the
## same on the lanterns as on the Stock, and stands out against the lantern paper.
static func gold_bead() -> ArrayMesh:
	var mesh := ArrayMesh.new()
	var backing := CylinderMesh.new()
	backing.top_radius = GOLD_R * BACKING_SCALE
	backing.bottom_radius = GOLD_R * BACKING_SCALE
	backing.height = 0.03
	backing.radial_segments = 20
	backing.rings = 1
	_add_part(mesh, backing, Vector3(0.0, 0.0, -0.035), BAR_COLOR, 0, 0.6, 0.0, true)
	_add_lens(mesh, Vector3.ZERO, GOLD_R, GOLD, GOLD_RIM)
	return mesh


static func _add_lens(mesh: ArrayMesh, at: Vector3, r: float, state: float, rim_color: Color) -> void:
	# a cup rim, and the domed lens in it facing the street
	var rim := CylinderMesh.new()
	rim.top_radius = r * RIM_SCALE
	rim.bottom_radius = r * RIM_SCALE
	rim.height = 0.04
	rim.radial_segments = 20
	rim.rings = 1
	_add_part(mesh, rim, at + Vector3(0.0, 0.0, -0.012), rim_color, MAT_GOLD, 0.6, 0.0, true)
	var lens := SphereMesh.new()
	lens.radius = r
	lens.height = r * 2.0
	lens.radial_segments = 20
	lens.rings = 8
	var squash := Basis.from_scale(Vector3(1.0, 1.0, 0.45))
	_add_part(mesh, lens, at + Vector3(0.0, 0.0, 0.01), Color(1.0, 0.85, 0.5, 0.0), MAT_PIP, 0.0, state, false,
			squash)


static func _add_box(mesh: ArrayMesh, centre: Vector3, size: Vector3, color: Color, state: float, ink: float) -> void:
	var box := BoxMesh.new()
	box.size = size
	_add_part(mesh, box, centre, color, 0, ink, state, false)


## Bakes a primitive into `mesh`: the edo_toon channels, with the lens state in UV.y. `face` turns
## a Y-axis primitive (a cylinder) to face the street (+Z).
static func _add_part(mesh: ArrayMesh, prim: PrimitiveMesh, centre: Vector3, color: Color, mat: int, ink: float,
		state: float, face: bool, shape: Basis = Basis.IDENTITY) -> void:
	var arrays := prim.get_mesh_arrays()
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var turn := Basis(Vector3.RIGHT, PI / 2.0) if face else Basis.IDENTITY
	var xf := turn * shape
	var n_xf := xf.inverse().transposed()
	var colors := PackedColorArray()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	for i in verts.size():
		verts[i] = xf * verts[i] + centre
		normals[i] = (n_xf * normals[i]).normalized()
		colors.append(color)
		uv.append(Vector2(0.0, state))
		uv2.append(Vector2(mat, ink))
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TANGENT] = null
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_TEX_UV] = uv
	arrays[Mesh.ARRAY_TEX_UV2] = uv2
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
