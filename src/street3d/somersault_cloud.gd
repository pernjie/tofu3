extends Node3D
## The golden cloud the Monkey King arrives on (StreetGuest.entry_animation, "cloud"): his
## somersault cloud from the story, which carries him across the sky in one flip. Soft golden
## puffs swirl in to the spot where he will stand and gather into a cushion under his feet; he
## lands on it, and it melts away. set_progress() drives it from 0 (nothing) to 1 (gone), so it
## follows the entry animation's own clock and skip.

const PUFFS: int = 16
## Cushion radius and puff size (world units, before the guest's scale).
const RADIUS: float = 0.5
const SIZE: Vector2 = Vector2(0.32, 0.6)
## Unshaded warm gold, so it reads the same at Dusk and Midnight.
const GOLD: Color = Color(1.0, 0.86, 0.56)
const FormPuff = preload("res://src/street3d/form_puff.gd")

var _puffs: Array[MeshInstance3D] = []
var _materials: Array[StandardMaterial3D] = []


func _init() -> void:
	name = "SomersaultCloud"
	for i in PUFFS:
		var quad := QuadMesh.new()
		quad.size = Vector2.ONE
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		mat.billboard_keep_scale = true
		mat.albedo_texture = FormPuff.cloud_texture()
		mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
		var puff := MeshInstance3D.new()
		puff.mesh = quad
		puff.material_override = mat
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(puff)
		_puffs.append(puff)
		_materials.append(mat)
	set_progress(0.0)


## k 0..1: the puffs spiral in from wide and high over the first third and settle into a cushion,
## which holds while he lands, then swells out and melts over the last quarter.
func set_progress(k: float, scale_k: float = 1.0) -> void:
	var gather := smoothstep(0.0, 0.38, k)
	var melt := smoothstep(0.74, 1.0, k)
	var alpha := smoothstep(0.0, 0.12, k) * (1.0 - melt)
	visible = alpha > 0.005
	for i in PUFFS:
		var fi := float(i)
		var ring := 0.55 + 0.45 * (0.5 + 0.5 * sin(fi * 2.7))
		var a := TAU * fi / PUFFS + (1.0 - gather) * 3.2 + k * 1.2
		var r := RADIUS * ring * lerpf(2.6, 1.0, gather) * (1.0 + 0.5 * melt)
		var y := 0.06 * sin(fi * 1.9) + (1.0 - gather) * (0.9 + 0.3 * sin(fi)) - 0.05 * melt
		_puffs[i].position = Vector3(sin(a) * r, y, cos(a) * r * 0.55) * scale_k
		var size := lerpf(SIZE.x, SIZE.y, gather) * (0.75 + 0.25 * cos(fi * 2.3)) * (1.0 + 0.4 * melt)
		_puffs[i].scale = Vector3.ONE * size * scale_k
		_materials[i].albedo_color = Color(GOLD, alpha * (0.8 + 0.2 * sin(fi * 1.3)))
