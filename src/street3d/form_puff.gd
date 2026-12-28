extends Node3D
## The soft puff of mist that hides a guest's change of form (the Spider Lady at Midnight): a
## ring of round billboard clouds that swells out from the body, then thins away. set_progress()
## drives it from 0 (nothing) to 1 (gone), so it follows the form animation's own clock and skip.
## The "feathers" style (the Tengu turning into its crow form and back) is a burst of black
## feathers in a dark puff: they fly out, then tumble down and fade. The "hairs" style is the
## Monkey King's clone trick: a few plucked golden hairs blown into a puff that becomes a copy.

const PUFFS: int = 12
## Ring radius and cloud size at the start and end (world units, before the guest's scale).
const RADIUS: Vector2 = Vector2(0.15, 0.6)
const SIZE: Vector2 = Vector2(0.45, 0.85)
## Lavender mist: unshaded, so it reads the same at Dusk and Midnight.
const MIST: Color = Color(0.94, 0.9, 1.0)
## The feather burst: a dusky indigo puff and dark feathers with a pale edge.
const DUSK_MIST: Color = Color(0.58, 0.53, 0.74)
const FEATHERS: int = 18
const FEATHER_COLOR: Color = Color(0.34, 0.33, 0.5)
const FEATHER_SIZE: Vector2 = Vector2(0.12, 0.34)
## The clone puff: a warm golden mist and thin golden hairs.
const GOLD_MIST: Color = Color(1.0, 0.86, 0.55)
const HAIR_COLOR: Color = Color(1.0, 0.78, 0.36)
const HAIR_SIZE: Vector2 = Vector2(0.035, 0.32)

static var _texture: GradientTexture2D
static var _feather_tex: ImageTexture

var _clouds: Array[MeshInstance3D] = []
var _materials: Array[StandardMaterial3D] = []
var _feathers: Array[MeshInstance3D] = []
var _feather_materials: Array[StandardMaterial3D] = []
var _mist: Color = MIST
var _feather_color: Color = FEATHER_COLOR


## style: "mist" (the default), "feathers" or "hairs".
func _init(style: String = "mist") -> void:
	name = "FormPuff"
	if style == "feathers":
		_mist = DUSK_MIST
		_add_feathers(FEATHER_SIZE)
	elif style == "hairs":
		_mist = GOLD_MIST
		_feather_color = HAIR_COLOR
		_add_feathers(HAIR_SIZE)
	for i in PUFFS:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_texture = cloud_texture()
		mat.albedo_color = MIST
		mat.no_depth_test = false
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var cloud := MeshInstance3D.new()
		cloud.mesh = quad
		cloud.material_override = mat
		cloud.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(cloud)
		_clouds.append(cloud)
		_materials.append(mat)
	set_progress(0.0)


## k 0..1: the clouds swell out over the first half and thin away over the second; scale is the
## guest's own size.
func set_progress(k: float, scale_k: float = 1.0) -> void:
	var grow := smoothstep(0.0, 0.55, k)
	var alpha := smoothstep(0.0, 0.1, k) * (1.0 - smoothstep(0.5, 1.0, k))
	visible = alpha > 0.005
	for i in PUFFS:
		var a := TAU * float(i) / PUFFS + 0.35 * sin(float(i) * 2.3)
		var lift := 0.32 * sin(float(i) * 1.7) - 0.02
		var r := lerpf(RADIUS.x, RADIUS.y, grow) * (0.85 + 0.15 * sin(float(i) * 3.1)) * scale_k
		_clouds[i].position = Vector3(sin(a) * r, (lift + 0.12 * grow) * scale_k, cos(a) * r * 0.7)
		var size := lerpf(SIZE.x, SIZE.y, grow) * (0.8 + 0.2 * cos(float(i) * 2.9)) * scale_k
		_clouds[i].scale = Vector3.ONE * size
		_materials[i].albedo_color = Color(_mist, alpha * (0.85 + 0.15 * sin(float(i) * 1.3)))
	_place_feathers(k, scale_k)


func _add_feathers(size: Vector2) -> void:
	for i in FEATHERS:
		var quad := QuadMesh.new()
		quad.size = size
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = feather_texture()
		mat.albedo_color = _feather_color
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var feather := MeshInstance3D.new()
		feather.mesh = quad
		feather.material_override = mat
		feather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(feather)
		_feathers.append(feather)
		_feather_materials.append(mat)


## The feathers burst out with the puff, then tumble down, turning, and fade.
func _place_feathers(k: float, scale_k: float) -> void:
	for i in _feathers.size():
		var fi := float(i)
		var a := TAU * fi / FEATHERS + 0.5 * sin(fi * 1.9)
		var out := (1.0 - pow(1.0 - smoothstep(0.0, 0.6, k), 2.0)) * (0.55 + 0.35 * (0.5 + 0.5 * sin(fi * 2.7)))
		var y := 0.55 * sin(PI * minf(k / 0.6, 1.0) * 0.5) * (0.6 + 0.4 * cos(fi * 1.3)) - 0.5 * k * k
		var f := _feathers[i]
		f.position = Vector3(sin(a) * out, 0.2 + y, cos(a) * out * 0.6) * scale_k
		f.rotation = Vector3(0.3 * sin(fi), 0.0, fi * 1.7 + k * (3.0 + fi * 0.3) * (1.0 if i % 2 == 0 else -1.0))
		f.scale = Vector3.ONE * scale_k * (0.8 + 0.3 * sin(fi * 3.3))
		var alpha := smoothstep(0.02, 0.12, k) * (1.0 - smoothstep(0.62, 1.0, k))
		_feather_materials[i].albedo_color = Color(_feather_color, alpha * 0.95)


## A feather: a pointed vane, crisp at the edge, dark with a paler quill and a faint pale rim
## (albedo_color tints it).
static func feather_texture() -> ImageTexture:
	if _feather_tex:
		return _feather_tex
	var w := 32
	var h := 96
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	for y in h:
		var v := (float(y) + 0.5) / h
		var half := 0.92 * pow(sin(PI * v), 0.55) * (1.0 - 0.25 * v)
		for x in w:
			var u := absf((float(x) + 0.5) / w * 2.0 - 1.0)
			var a := clampf((half - u) / 0.12, 0.0, 1.0)
			var quill := 1.0 - smoothstep(0.0, 0.08, u)
			var rim := smoothstep(half - 0.22, half - 0.05, u)
			var c := 0.38 + 0.62 * maxf(quill * (1.0 - v * 0.6), rim * 0.55)
			img.set_pixel(x, y, Color(c, c, c, a))
	_feather_tex = ImageTexture.create_from_image(img)
	return _feather_tex


static func cloud_texture() -> GradientTexture2D:
	if _texture:
		return _texture
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.8), Color(1, 1, 1, 0)])
	_texture = GradientTexture2D.new()
	_texture.gradient = g
	_texture.fill = GradientTexture2D.FILL_RADIAL
	_texture.fill_from = Vector2(0.5, 0.5)
	_texture.fill_to = Vector2(1.0, 0.5)
	_texture.width = 64
	_texture.height = 64
	return _texture
