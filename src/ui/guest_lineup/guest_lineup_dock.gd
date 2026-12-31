class_name GuestLineupDock
extends Node3D

## The lineup's set: a misty river-dock strip at night (docs/art-direction.md: velvety indigo /
## plum shadows, warm lantern pools, a calm dark river, layered kasumi mist, flat distance
## planes). Built procedurally from standard Godot meshes and materials, so it looks the same on
## Forward+, Mobile and Compatibility; no street3d assets or shaders are touched.
##
##   deck      wooden planks running toward the camera (y = 0 is the plank tops; the guests
##             stand along x at z = 0), a front beam and pilings into the water
##   poles     tall lantern posts behind the row, between the guests, each hanging a warm
##             chōchin with a real OmniLight3D (StreetLights), so the spirits get a warm rim
##   river     a dark indigo mirror with faint sheen streaks
##   distance  two mist bands, a far shore of hills and pagoda roofs, bokeh lantern dots and a
##             bokashi backdrop (Prussian blue to beni rose), all unshaded and unoutlined
##
## Non-interactive and cool: only the lanterns are warm and bright (foreground / background
## separation rules).

const StreetLights = preload("res://src/street3d/street_lights.gd")

const DECK_FRONT: float = 1.45
const DECK_BACK: float = -1.7
const PLANK_W: float = 0.34
const PLANK_GAP: float = 0.035
const PLANK_T: float = 0.12
const WATER_Y: float = -0.42
const POLE_Z: float = -1.4
const POLE_H: float = 2.2
const LANTERN_Y: float = 1.74
const LANTERN_Z: float = -1.02
## [range, attenuation, shadow] of a pole lantern (StreetLights preset).
const LANTERN_LIGHT: Array = [3.8, 1.25, false]
const LANTERN_RGB: Vector3 = Vector3(1.0, 0.64, 0.3)
## The lanterns' warm spill on the water in front of the deck, and how far out it fades.
const SPILL: Color = Color(1.0, 0.62, 0.34)
const SPILL_DEPTH: float = 3.2
const WOOD: Color = Color("8a6748")
const WOOD_DARK: Color = Color("5c4232")
const PAPER: Color = Color("ffa24f")
const LACQUER: Color = Color("2a1a1c")
const MIST: Color = Color(0.64, 0.6, 0.84)
const SHORE: Color = Color("2b2853")
const SHORE_FAR: Color = Color("3a3668")
const SKY_STOPS: Array = [
	[0.0, Color("a7687c")], [0.18, Color("6e4b74")], [0.45, Color("3a3970")], [1.0, Color("1c2550")],
]
## Toon wood: lantern light through the toon diffuse, plus a cool moonlit base in emission
## (brighter on tops), so unlit planks read as indigo-plum, never black.
const WOOD_SHADER_CODE: String = """
shader_type spatial;
render_mode diffuse_toon, specular_disabled;
uniform vec3 moon_tint = vec3(0.62, 0.58, 0.9);
uniform float moon_level = 2.4;
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 1.0;
	vec3 up = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	float top = clamp(dot(NORMAL, up), 0.0, 1.0);
	EMISSION = COLOR.rgb * moon_tint * moon_level * (0.8 + 0.2 * top);
}
"""

static var _wood_shader: Shader

## The pole lanterns' lights (the stage flickers them).
var lantern_lights: Array[OmniLight3D] = []
var _half_width: float = 6.0


## Builds the set for a row spanning [-half_width, half_width]; poles stand at pole_xs.
func build(half_width: float, pole_xs: PackedFloat32Array) -> void:
	for child in get_children():
		remove_child(child)
		child.free()
	lantern_lights.clear()
	_half_width = half_width
	_build_backdrop()
	_build_far_shore()
	_build_mist()
	_build_river()
	_build_deck()
	for x in pole_xs:
		_build_pole(x)


## Gentle lantern flicker at time t.
func flicker(t: float) -> void:
	for i in lantern_lights.size():
		var f := 1.0 + 0.05 * sin(t * 7.3 + i * 1.7) + 0.03 * sin(t * 13.1 + i * 0.9)
		StreetLights.set_color(lantern_lights[i], LANTERN_RGB, 1.35 * f)


# =============================================================================
# Pieces
# =============================================================================

func _build_deck() -> void:
	var mesh := MeshBuilder.new()
	var count := ceili(_half_width * 2.0 / (PLANK_W + PLANK_GAP)) + 2
	var x0 := -float(count) * (PLANK_W + PLANK_GAP) * 0.5
	var depth := DECK_FRONT - DECK_BACK
	for i in count:
		var x := x0 + (float(i) + 0.5) * (PLANK_W + PLANK_GAP)
		var shade := 0.82 + 0.3 * _hash(i, 1)
		var color := WOOD * shade
		if i % 7 == 3:
			color = color.lerp(WOOD_DARK, 0.45)
		var inset := 0.04 * _hash(i, 2)
		mesh.box(Vector3(x, -PLANK_T * 0.5, (DECK_FRONT + DECK_BACK) * 0.5 + inset),
				Vector3(PLANK_W, PLANK_T, depth - inset), color)
	var span := float(count) * (PLANK_W + PLANK_GAP)
	mesh.box(Vector3(0.0, -0.1, DECK_FRONT + 0.05), Vector3(span, 0.2, 0.12), WOOD * 0.8)
	mesh.box(Vector3(0.0, -0.1, DECK_BACK - 0.05), Vector3(span, 0.2, 0.12), WOOD_DARK)
	var n := ceili(span / 2.8)
	for i in n + 1:
		var x := -span * 0.5 + float(i) * span / float(n)
		for z: float in [DECK_FRONT + 0.12, DECK_BACK - 0.12]:
			mesh.cylinder(Vector3(x, (WATER_Y - 1.0 + 0.16) * 0.5, z), 0.1, 1.0 - WATER_Y + 0.16, WOOD_DARK)
	_add_mesh("Deck", mesh.commit(), _wood_material())


func _build_pole(x: float) -> void:
	var mesh := MeshBuilder.new()
	mesh.box(Vector3(x, POLE_H * 0.5 - 0.1, POLE_Z), Vector3(0.1, POLE_H, 0.1), WOOD_DARK)
	mesh.box(Vector3(x, POLE_H - 0.12, (POLE_Z + LANTERN_Z) * 0.5 - 0.02),
			Vector3(0.07, 0.07, absf(LANTERN_Z - POLE_Z) + 0.12), WOOD_DARK)
	mesh.box(Vector3(x, 0.04, POLE_Z), Vector3(0.22, 0.08, 0.22), WOOD_DARK)
	_add_mesh("Pole", mesh.commit(), _wood_material())
	# the chōchin: lacquer caps over glowing paper, on a short cord
	var lantern := Node3D.new()
	lantern.name = "Lantern"
	lantern.position = Vector3(x, LANTERN_Y, LANTERN_Z)
	add_child(lantern)
	var paper := MeshInstance3D.new()
	var body := SphereMesh.new()
	body.radius = 0.15
	body.height = 0.38
	body.radial_segments = 16
	body.rings = 8
	paper.mesh = body
	paper.material_override = _glow_material(PAPER, 1.5)
	lantern.add_child(paper)
	for cap_y: float in [0.18, -0.18]:
		var cap := MeshInstance3D.new()
		var cap_mesh := CylinderMesh.new()
		cap_mesh.top_radius = 0.09
		cap_mesh.bottom_radius = 0.09
		cap_mesh.height = 0.05
		cap.mesh = cap_mesh
		cap.position = Vector3(0.0, cap_y, 0.0)
		cap.material_override = _flat_material(LACQUER)
		lantern.add_child(cap)
	var cord := MeshInstance3D.new()
	var cord_mesh := BoxMesh.new()
	cord_mesh.size = Vector3(0.015, POLE_H - 0.12 - LANTERN_Y - 0.2, 0.015)
	cord.mesh = cord_mesh
	cord.position = Vector3(0.0, (POLE_H - 0.12 - LANTERN_Y) * 0.5 + 0.1, 0.0)
	cord.material_override = _flat_material(LACQUER)
	lantern.add_child(cord)
	var light := StreetLights.make(LANTERN_LIGHT, LANTERN_RGB, 1.35)
	light.name = "LanternLight"
	lantern.add_child(light)
	lantern_lights.append(light)


func _build_river() -> void:
	var water := MeshInstance3D.new()
	water.name = "River"
	var plane := PlaneMesh.new()
	plane.size = Vector2(_half_width * 2.0 + 140.0, 90.0)
	water.mesh = plane
	water.position = Vector3(0.0, WATER_Y, -25.0)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color("22264e")
	mat.roughness = 0.14
	mat.metallic_specular = 0.75
	mat.emission_enabled = true
	mat.emission = Color("323672")
	mat.emission_energy_multiplier = 0.75
	water.material_override = mat
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)
	# calm sheen: a few faint horizontal streaks lying on the water
	var streaks := MeshBuilder.new()
	for i in 26:
		var z := lerpf(DECK_FRONT + 0.6, -16.0, _hash(i, 7))
		var x := lerpf(-_half_width - 8.0, _half_width + 8.0, _hash(i, 8))
		var w := 1.4 + 3.6 * _hash(i, 9)
		streaks.quad_flat(Vector3(x, WATER_Y + 0.005, z), Vector2(w, 0.035 + 0.04 * _hash(i, 10)),
				Color(0.62, 0.6, 0.92, 0.07 + 0.08 * _hash(i, 11)))
	_add_mesh("Sheen", streaks.commit(), _unshaded_material(Color.WHITE, true, true))
	# the lanterns' warm spill on the water along the front of the deck, fading toward the camera
	var spill := MeshBuilder.new()
	spill.fade_flat(Vector3(0.0, WATER_Y + 0.01, DECK_FRONT), Vector2(_half_width * 2.0 + 120.0, SPILL_DEPTH),
			Color(SPILL, 0.16), Color(SPILL, 0.0))
	_add_mesh("LanternSpill", spill.commit(), _unshaded_material(Color.WHITE, true, true))


func _build_mist() -> void:
	for band: Array in [[-3.6, 2.4, 0.5], [-10.0, 4.2, 0.62], [-20.0, 6.0, 0.7]]:
		var quad := MeshInstance3D.new()
		quad.name = "Mist"
		var mesh := QuadMesh.new()
		mesh.size = Vector2(_half_width * 2.0 + 120.0, band[1])
		quad.mesh = mesh
		quad.position = Vector3(0.0, WATER_Y + float(band[1]) * 0.5, band[0])
		var tex := _gradient_texture([[0.0, Color(MIST, band[2])], [0.45, Color(MIST, float(band[2]) * 0.55)],
				[1.0, Color(MIST, 0.0)]], false)
		quad.material_override = _unshaded_material(Color.WHITE, true, false, tex)
		quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(quad)


func _build_far_shore() -> void:
	var near := MeshBuilder.new()
	var far := MeshBuilder.new()
	var span := _half_width * 2.0 + 90.0
	near.ridge(-span * 0.5, span, WATER_Y, -14.0, 1.1, 0.9, 3, SHORE)
	far.ridge(-span * 0.5, span, WATER_Y, -24.0, 3.2, 1.6, 11, SHORE_FAR)
	# pagoda roofs and pines on the near shore: stacked flat tiers
	for i in 9:
		var x := lerpf(-span * 0.45, span * 0.45, (float(i) + _hash(i, 3) * 0.6) / 9.0)
		var tiers := 2 + int(_hash(i, 4) * 3.0)
		var base_y := WATER_Y + 0.7
		for k in tiers:
			var w := (1.5 - 0.3 * k) * (0.8 + 0.4 * _hash(i, 5))
			near.roof(Vector3(x, base_y + 0.55 * k, -14.2), w, 0.22, SHORE)
		near.box(Vector3(x, base_y + 0.5 * tiers * 0.55, -14.3), Vector3(0.5, 0.55 * tiers, 0.1), SHORE)
	_add_mesh("FarShore", far.commit(), _unshaded_material(Color.WHITE, false, false))
	_add_mesh("NearShore", near.commit(), _unshaded_material(Color.WHITE, false, false))
	# warm bokeh: out-of-focus lantern dots along the near shore
	var dots := MeshBuilder.new()
	for i in 22:
		var x := lerpf(-span * 0.4, span * 0.4, _hash(i, 12))
		var y := WATER_Y + 0.5 + 1.3 * _hash(i, 13)
		var r := 0.12 + 0.16 * _hash(i, 14)
		dots.quad(Vector3(x, y, -13.6), Vector2(r, r) * 2.0, Color(1.0, 0.72, 0.42, 0.35 + 0.35 * _hash(i, 15)))
	var dot_tex := _gradient_texture([[0.0, Color(1, 1, 1, 1)], [0.6, Color(1, 1, 1, 0.5)], [1.0, Color(1, 1, 1, 0)]],
			true)
	_add_mesh("Bokeh", dots.commit(), _unshaded_material(Color.WHITE, true, true, dot_tex))


func _build_backdrop() -> void:
	var quad := MeshInstance3D.new()
	quad.name = "Backdrop"
	var mesh := QuadMesh.new()
	mesh.size = Vector2(_half_width * 2.0 + 220.0, 60.0)
	quad.mesh = mesh
	quad.position = Vector3(0.0, WATER_Y + 30.0 - 0.5, -32.0)
	quad.material_override = _unshaded_material(Color.WHITE, false, false, _gradient_texture(SKY_STOPS, false))
	add_child(quad)


# =============================================================================
# Helpers
# =============================================================================

func _add_mesh(node_name: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


static func _wood_material() -> ShaderMaterial:
	if _wood_shader == null:
		_wood_shader = Shader.new()
		_wood_shader.code = WOOD_SHADER_CODE
	var mat := ShaderMaterial.new()
	mat.shader = _wood_shader
	return mat


static func _flat_material(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return mat


## Glowing paper: emissive past the glow threshold, so it blooms like the street's lanterns.
static func _glow_material(color: Color, energy: float) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color.darkened(0.6)
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = energy
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	return mat


static func _unshaded_material(color: Color, transparent: bool, additive: bool,
		texture: Texture2D = null) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.vertex_color_use_as_albedo = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if texture:
		mat.albedo_texture = texture
	if transparent:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	if additive:
		mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	return mat


## A gradient texture from [[offset, Color], ...] (offsets ascending): vertical (offset 0 = bottom)
## or radial (offset 0 = centre).
static func _gradient_texture(stops: Array, radial: bool) -> GradientTexture2D:
	var offsets := PackedFloat32Array()
	var colors := PackedColorArray()
	for stop: Array in stops:
		offsets.append(stop[0])
		colors.append(stop[1])
	var gradient := Gradient.new()
	gradient.offsets = offsets
	gradient.colors = colors
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.width = 64
	tex.height = 64
	if radial:
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
	else:
		tex.fill_from = Vector2(0.0, 1.0)
		tex.fill_to = Vector2(0.0, 0.0)
	return tex


static func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)


## Accumulates simple coloured primitives into one ArrayMesh (one draw call per set piece).
## Colours are given in sRGB and stored linear (the wood shader reads COLOR as linear albedo;
## the unshaded materials take vertex colours the same way).
class MeshBuilder:
	var _verts := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()
	var _indices := PackedInt32Array()

	func box(centre: Vector3, size: Vector3, color: Color) -> void:
		var prim := BoxMesh.new()
		prim.size = size
		_append(prim.get_mesh_arrays(), centre, color)

	func cylinder(centre: Vector3, radius: float, height: float, color: Color) -> void:
		var prim := CylinderMesh.new()
		prim.top_radius = radius
		prim.bottom_radius = radius * 1.08
		prim.height = height
		prim.radial_segments = 8
		prim.rings = 1
		_append(prim.get_mesh_arrays(), centre, color)

	## A vertical quad facing +Z.
	func quad(centre: Vector3, size: Vector2, color: Color) -> void:
		var h := size * 0.5
		_quad_points([centre + Vector3(-h.x, -h.y, 0.0), centre + Vector3(h.x, -h.y, 0.0),
				centre + Vector3(h.x, h.y, 0.0), centre + Vector3(-h.x, h.y, 0.0)], Vector3.BACK, color)

	## A horizontal quad lying flat (facing +Y).
	func quad_flat(centre: Vector3, size: Vector2, color: Color) -> void:
		var h := size * 0.5
		_quad_points([centre + Vector3(-h.x, 0.0, h.y), centre + Vector3(h.x, 0.0, h.y),
				centre + Vector3(h.x, 0.0, -h.y), centre + Vector3(-h.x, 0.0, -h.y)], Vector3.UP, color)

	## A horizontal quad from z = edge.z toward the camera (+Z) by size.y, fading far -> near colour.
	func fade_flat(edge: Vector3, size: Vector2, far_color: Color, near_color: Color) -> void:
		var h := size.x * 0.5
		var near_z := edge.z + size.y
		_quad_points([Vector3(-h + edge.x, edge.y, near_z), Vector3(h + edge.x, edge.y, near_z),
				Vector3(h + edge.x, edge.y, edge.z), Vector3(-h + edge.x, edge.y, edge.z)], Vector3.UP,
				[near_color, near_color, far_color, far_color])

	## A flat hill line from x0 over `span` at depth z: base_y up to base_y + height, rolling.
	func ridge(x0: float, span: float, base_y: float, z: float, height: float, wobble: float, seed_value: int,
			color: Color) -> void:
		var steps := 48
		for i in steps:
			var a := x0 + span * float(i) / steps
			var b := x0 + span * float(i + 1) / steps
			var ha := base_y + height + wobble * _wave(a, seed_value)
			var hb := base_y + height + wobble * _wave(b, seed_value)
			_quad_points([Vector3(a, base_y, z), Vector3(b, base_y, z), Vector3(b, hb, z), Vector3(a, ha, z)],
					Vector3.BACK, color)

	## A low pagoda roof tier: a flat trapezoid with upturned eaves.
	func roof(centre: Vector3, width: float, height: float, color: Color) -> void:
		var w := width * 0.5
		_quad_points([centre + Vector3(-w - 0.12, 0.0, 0.0), centre + Vector3(w + 0.12, 0.0, 0.0),
				centre + Vector3(w * 0.55, height, 0.0), centre + Vector3(-w * 0.55, height, 0.0)], Vector3.BACK, color)

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _verts
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colors
		arrays[Mesh.ARRAY_INDEX] = _indices
		var mesh := ArrayMesh.new()
		if not _verts.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh

	func _append(arrays: Array, centre: Vector3, color: Color) -> void:
		var base := _verts.size()
		var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var lin := color.srgb_to_linear()
		for i in verts.size():
			_verts.append(verts[i] + centre)
			_normals.append(normals[i])
			_colors.append(lin)
		var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for index in indices:
			_indices.append(base + index)

	## pts in order; `color` is one Color for the quad or an Array of one per point.
	func _quad_points(pts: Array, normal: Vector3, color: Variant) -> void:
		var base := _verts.size()
		for i in pts.size():
			var c: Color = color[i] if color is Array else color
			var lin := c.srgb_to_linear()
			lin.a = c.a
			_verts.append(pts[i])
			_normals.append(normal)
			_colors.append(lin)
		for index: int in [0, 2, 1, 0, 3, 2]:
			_indices.append(base + index)

	static func _wave(x: float, seed_value: int) -> float:
		var s := float(seed_value)
		return 0.5 * sin(x * 0.21 + s) + 0.3 * sin(x * 0.53 + s * 2.1) + 0.2 * sin(x * 1.31 + s * 0.7)
