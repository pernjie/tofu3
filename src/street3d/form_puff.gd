extends Node3D
## The soft puff of mist that hides a guest's change of form (the Spider Lady at Midnight): a
## ring of round billboard clouds that swells out from the body, then thins away. set_progress()
## drives it from 0 (nothing) to 1 (gone), so it follows the form animation's own clock and skip.

const PUFFS: int = 12
## Ring radius and cloud size at the start and end (world units, before the guest's scale).
const RADIUS: Vector2 = Vector2(0.15, 0.6)
const SIZE: Vector2 = Vector2(0.45, 0.85)
## Lavender mist: unshaded, so it reads the same at Dusk and Midnight.
const MIST: Color = Color(0.94, 0.9, 1.0)

static var _texture: GradientTexture2D

var _clouds: Array[MeshInstance3D] = []
var _materials: Array[StandardMaterial3D] = []


func _init() -> void:
	name = "FormPuff"
	for i in PUFFS:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_texture = _cloud_texture()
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
		_materials[i].albedo_color = Color(MIST, alpha * (0.85 + 0.15 * sin(float(i) * 1.3)))


static func _cloud_texture() -> GradientTexture2D:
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
