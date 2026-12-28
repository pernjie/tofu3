extends Node3D
## The whirlwind a Tengu arrives in (StreetGuest.entry_animation): a column of pale wind streaks
## that spins up out of nothing where it will stand, with dark feathers caught in it; the Tengu
## spins down inside it, then the column flares out and blows away. set_progress() drives it from 0
## (nothing) to 1 (gone), so it follows the entry animation's own clock and skip.

## Wind streaks: partial rings stacked up the column, wider toward the top like a small tornado.
const STREAKS: int = 12
const HEIGHT: float = 1.9
const RADIUS: Vector2 = Vector2(0.22, 0.62)
const STREAK_WIDTH: float = 0.055
const STREAK_ARC: float = 2.4
## Unshaded, so the wind reads the same at Dusk and Midnight.
const WIND: Color = Color(0.86, 0.84, 1.0)
const FEATHERS: int = 14
const FEATHER_COLOR: Color = Color(0.34, 0.33, 0.5)
const FEATHER_SIZE: Vector2 = Vector2(0.1, 0.28)
const FormPuff = preload("res://src/street3d/form_puff.gd")

static var _streak_mesh: ArrayMesh

var _streaks: Array[MeshInstance3D] = []
var _streak_materials: Array[StandardMaterial3D] = []
var _feathers: Array[MeshInstance3D] = []
var _feather_materials: Array[StandardMaterial3D] = []


func _init() -> void:
	name = "Whirlwind"
	for i in STREAKS:
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.vertex_color_use_as_albedo = true
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var streak := MeshInstance3D.new()
		streak.mesh = _streak()
		streak.material_override = mat
		streak.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(streak)
		_streaks.append(streak)
		_streak_materials.append(mat)
	for i in FEATHERS:
		var quad := QuadMesh.new()
		quad.size = FEATHER_SIZE
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.albedo_texture = FormPuff.feather_texture()
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var feather := MeshInstance3D.new()
		feather.mesh = quad
		feather.material_override = mat
		feather.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(feather)
		_feathers.append(feather)
		_feather_materials.append(mat)
	set_progress(0.0)


## k 0..1: the column spins up over the first quarter, holds while the Tengu spins down inside
## it, then flares out and fades over the last quarter; scale is the guest's own size.
func set_progress(k: float, scale_k: float = 1.0) -> void:
	var grow := smoothstep(0.0, 0.28, k)
	var flare := smoothstep(0.72, 1.0, k)
	var alpha := grow * (1.0 - flare)
	visible = alpha > 0.005
	for i in STREAKS:
		var fi := float(i)
		var h := (fi + 0.5) / STREAKS
		var r := lerpf(RADIUS.x, RADIUS.y, h) * (0.8 + 0.4 * (0.5 + 0.5 * sin(fi * 2.9))) \
				* (1.0 + 0.9 * flare) * (0.7 + 0.3 * grow)
		var s := _streaks[i]
		# the column leans and wavers a little, so it reads as wind, not a stack of rings
		var sway := Vector3(0.08 * sin(k * 9.0 + h * 4.0), 0.0, 0.05 * cos(k * 7.0 + h * 3.0)) * h
		s.position = (Vector3(0.0, h * HEIGHT * (0.35 + 0.65 * grow), 0.0) + sway) * scale_k
		s.rotation = Vector3(0.32 * sin(fi * 1.7), fi * 2.3 + k * (14.0 + 6.0 * h), 0.26 * cos(fi * 2.3))
		s.scale = Vector3(r, 1.0, r) * scale_k
		_streak_materials[i].albedo_color = Color(WIND, alpha * (0.4 + 0.35 * sin(fi * 2.1 + 1.0) ** 2))
	for i in FEATHERS:
		var fi := float(i)
		var h := fmod(fi * 0.37 + k * 0.9, 1.0)
		var a := fi * 2.4 + k * (11.0 + fi * 0.4)
		var r := lerpf(RADIUS.x, RADIUS.y, h) * 1.05 * (1.0 + 1.6 * flare)
		var f := _feathers[i]
		f.position = Vector3(sin(a) * r, h * HEIGHT * (0.35 + 0.65 * grow) - 0.3 * flare * flare, cos(a) * r) * scale_k
		f.rotation = Vector3(0.4 * sin(fi), -a, fi * 1.3 + k * 9.0)
		f.scale = Vector3.ONE * scale_k * (0.8 + 0.3 * sin(fi * 3.3))
		_feather_materials[i].albedo_color = Color(FEATHER_COLOR, alpha * 0.95)


## One streak: a thin ribbon round a unit circle (scaled per streak), fading in and out along
## its arc so it reads as a gust, not a hoop.
static func _streak() -> ArrayMesh:
	if _streak_mesh:
		return _streak_mesh
	var verts := PackedVector3Array()
	var colors := PackedColorArray()
	var idx := PackedInt32Array()
	var n := 32
	for j in n + 1:
		var t := float(j) / n
		var a := t * STREAK_ARC
		var p := Vector3(sin(a), 0.0, cos(a))
		var w := STREAK_WIDTH * sin(PI * t) * 0.5
		var c := Color(1, 1, 1, pow(sin(PI * t), 1.5) * (0.4 + 0.6 * t))
		verts.append(p + Vector3(0.0, w, 0.0))
		verts.append(p - Vector3(0.0, w, 0.0))
		colors.append(c)
		colors.append(c)
		if j < n:
			var b := j * 2
			idx.append_array([b, b + 1, b + 2, b + 1, b + 3, b + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = idx
	_streak_mesh = ArrayMesh.new()
	_streak_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return _streak_mesh
