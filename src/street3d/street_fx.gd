extends Node3D
## Look-dev FX: additive sparkles / motes / embers / halos and the tofu wok steam wisps.
##
## Port of StallStudy._particles + the steam pass (tofu-stall-study/src/07_scene_anim.js).
## Everything is a pure function of the animation clock, so frozen captures are
## deterministic. Sparkles and motes are pushed out of the spirits' screen-space silhouettes
## (art direction: motes never overlap a spirit's face or crown).

const SPARKLE_SHADER: Shader = preload("res://assets/shaders/sparkle.gdshader")
const STEAM_SHADER: Shader = preload("res://assets/shaders/steam.gdshader")
const MAX_PARTICLES: int = 220
const SPIRIT_SCALE: float = 0.66
## v3 silhouette clear zones in body units: x, y, z, radius.
const SILHOUETTE: Array[Vector4] = [
	Vector4(0.0, 0.02, 0.0, 0.74), Vector4(0.0, -0.32, 0.0, 0.7), Vector4(0.0, -0.7, 0.0, 0.74),
	Vector4(0.0, -1.05, 0.0, 0.82), Vector4(0.62, -1.2, 0.0, 0.38), Vector4(-0.62, -1.2, 0.0, 0.38),
	Vector4(0.72, -0.45, 0.05, 0.24), Vector4(-0.72, -0.45, 0.05, 0.24),
]
const SPARK_COLORS: Array[Color] = [
	Color(0.78, 0.95, 1.0), Color(0.85, 0.8, 1.0), Color(1.0, 0.92, 0.75), Color(0.75, 0.85, 1.0),
]
const STEAM_SEEDS: Array[float] = [0.2, 1.57, 2.94]

var _sparkles: MultiMesh
var _steam: MultiMesh
var _steam_instance: MultiMeshInstance3D
var _steam_material: ShaderMaterial
var _count: int = 0
var _eye: Vector3
var _fwd: Vector3
var _right: Vector3
var _up: Vector3
var _sil: Array[Vector3] = []


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	_sparkles = MultiMesh.new()
	_sparkles.transform_format = MultiMesh.TRANSFORM_3D
	_sparkles.use_colors = true
	_sparkles.use_custom_data = true
	_sparkles.mesh = quad
	_sparkles.instance_count = MAX_PARTICLES
	_sparkles.visible_instance_count = 0
	var sparkle_instance := MultiMeshInstance3D.new()
	sparkle_instance.name = "Sparkles"
	sparkle_instance.multimesh = _sparkles
	sparkle_instance.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	var sparkle_material := ShaderMaterial.new()
	sparkle_material.shader = SPARKLE_SHADER
	sparkle_instance.material_override = sparkle_material
	sparkle_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sparkle_instance)

	_steam = MultiMesh.new()
	_steam.transform_format = MultiMesh.TRANSFORM_3D
	_steam.use_custom_data = true
	_steam.mesh = quad
	_steam.instance_count = STEAM_SEEDS.size()
	for i in STEAM_SEEDS.size():
		_steam.set_instance_custom_data(i, Color(STEAM_SEEDS[i], 0.0, 0.0, 0.0))
	_steam_instance = MultiMeshInstance3D.new()
	_steam_instance.name = "Steam"
	_steam_instance.multimesh = _steam
	_steam_instance.custom_aabb = AABB(Vector3(-60, -60, -60), Vector3(120, 120, 120))
	_steam_material = ShaderMaterial.new()
	_steam_material.shader = STEAM_SHADER
	_steam_instance.material_override = _steam_material
	_steam_instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_steam_instance)


## Steam wisps on the wok (3 at full stock, 2 at half, none when empty or hidden).
## The steam's look for a stall (StreetModels.STALL_MODELS "steam"): "puffs", the rising cloud
## puffs over the tofu wok (the default), or "wisp", one soft curling ribbon, as from a kettle's
## spout (the Barley Tea).
func set_steam_style(style: String) -> void:
	var wisp := style == "wisp"
	_steam_material.set_shader_parameter("wisp", wisp)
	_steam_material.set_shader_parameter("size", Vector2(0.42, 0.62) if wisp else Vector2(0.62, 1.25))


func update_steam(t: float, anchors: Array[Vector3], level: float, shown: bool) -> void:
	_steam_instance.visible = shown and level > 0.01
	if not _steam_instance.visible:
		return
	for i in anchors.size():
		_steam.set_instance_transform(i, Transform3D(Basis.IDENTITY, anchors[i]))
	_steam.visible_instance_count = mini(3 if level > 0.75 else 2, anchors.size())
	_steam_material.set_shader_parameter("anim_time", t)
	_steam_material.set_shader_parameter("strength", minf(1.0, level * 1.1))


## ctx: t, midnight, camera, lanterns [[pos, color]...], tofu_shown, tofu_x, tofu_hot, spirits [LookdevSpirit]
func update_particles(ctx: Dictionary) -> void:
	var t: float = ctx["t"]
	var m: float = ctx["midnight"]
	var spirits: Array = ctx["spirits"]
	_begin(ctx["camera"], spirits)
	var flick := 1.0 + 0.05 * sin(t * 7.3) + 0.03 * sin(t * 13.1)
	# chochin halos
	for lantern in ctx["lanterns"]:
		_push(lantern[0], 0.62, 2, (0.4 + 0.12 * m) * flick, 0.0, lantern[1])
	# griddle embers + warm halo
	if ctx["tofu_shown"]:
		var hot: float = ctx["tofu_hot"]
		var g := Vector3(ctx["tofu_x"], 1.42, 0.2)
		_push(g + Vector3(0.0, 0.1, 0.1), 1.1, 2, 0.2 * hot * flick, 0.0, Color(1.0, 0.5, 0.2))
		for i in roundi(10.0 * hot):
			var h := _hash1(i * 4.7 + 1.3)
			var h2 := _hash1(i * 2.9 + 7.1)
			var life := fmod(t * (0.45 + 0.25 * h) + h2, 1.0)
			var p := g + Vector3((h - 0.5) * 0.9 + 0.12 * sin(t * 2.0 + i) * life, 0.05 + life * 1.1, (h2 - 0.5) * 0.4)
			_push(p, 0.022 + 0.012 * (1.0 - life), 1, sin(PI * life) * 0.85, 0.0, Color(1.0, 0.62 + 0.2 * h, 0.25))
	# spirit sparkles + hem motes (scaled v3 behaviour)
	for si in spirits.size():
		var sp = spirits[si]
		if sp == null:
			continue
		var s := SPIRIT_SCALE
		var root: Vector3 = sp.root_world
		var centre: Vector3 = sp.body_to_world(Vector3(0.0, -0.3, 0.0))
		var to_cam := (_eye - centre).normalized()
		_push(centre - to_cam * 0.6, 1.5, 2, 0.12 + 0.08 * m, 0.0, Color(0.55, 0.62, 1.0))
		for i in 6:
			var a := t * (0.42 + 0.05 * i) + i * 0.9 + si * 2.0
			var r := (1.08 + 0.2 * sin(i * 1.7 + t * 0.6)) * s
			var y := (-0.1 + 0.85 * sin(i * 2.3) + 0.12 * sin(t * 1.1 + i)) * s
			var tw := 0.55 + 0.45 * sin(t * (2.2 + i * 0.37) + i * 1.3)
			_push(root + Vector3(cos(a) * r, y - 0.2 * s, sin(a) * r * 0.8), (0.05 + 0.025 * tw) * 0.85, 0,
				0.5 + 0.5 * tw, sin(t * 0.5 + i) * 0.3, SPARK_COLORS[i % 4])
		for i in 4:
			var life := fposmod(t * 0.32 + i / 4.0, 1.0)
			var tip: Vector3 = sp.hem_tip_world(i * 2)
			var drift := Vector3(sin(i * 4.1 + t) * 0.08 * life, life * 0.32, cos(i * 2.7) * 0.07 * life)
			_push(tip + drift, (0.028 + 0.02 * (1.0 - life)) * 0.8, 0 if i % 3 == 0 else 1, sin(PI * life) * 0.7,
				t + i, Color(0.8, 0.85, 1.0) if i % 2 else Color(0.9, 0.8, 1.0))
		if sp.state == "happy":
			for i in 8:
				var a := t * 1.6 + float(i) / 8.0 * TAU
				var r := (1.08 + 0.1 * sin(t * 3.0 + i)) * s
				var y := (0.25 + 0.35 * sin(t * 2.0 + i * 1.3)) * s
				var tw := 0.5 + 0.5 * sin(t * 6.0 + i * 2.1)
				_push(root + Vector3(cos(a) * r, y, sin(a) * r), (0.045 + 0.035 * tw) * 0.75, 0, 0.55 + 0.45 * tw,
					t * 0.8 + i, SPARK_COLORS[(i + 1) % 4])
	# drifting night motes over the street (spirit motes at midnight)
	for i in roundi(8.0 + 18.0 * m):
		var h := _hash1(i * 3.3 + 0.7)
		var h2 := _hash1(i * 5.1 + 2.2)
		var f := fmod(t * (0.02 + 0.02 * h) + h2, 1.0)
		var p := Vector3(-6.0 + 12.0 * fmod(h * 7.1 + t * 0.03 * (h2 - 0.5), 1.0), 0.4 + 4.0 * f, -2.0 + 4.6 * h2)
		var alpha := sin(PI * f) * (0.3 if i < 8 else 0.6 * m)
		_push(p, 0.024 + 0.016 * h, 1, alpha, 0.0, Color(0.75, 0.9, 1.0) if h > 0.5 else Color(1.0, 0.85, 0.6))
	_sparkles.visible_instance_count = _count


func _begin(camera: Camera3D, spirits: Array) -> void:
	_count = 0
	_eye = camera.global_position
	_fwd = -camera.global_basis.z
	_right = _fwd.cross(Vector3.UP).normalized()
	_up = _right.cross(_fwd)
	_sil.clear()
	for sp in spirits:
		if sp == null:
			continue
		for c in SILHOUETTE:
			var wp: Vector3 = sp.body_to_world(Vector3(c.x, c.y, c.z))
			var v := wp - _eye
			var d := maxf(v.dot(_fwd), 0.1)
			_sil.append(Vector3(v.dot(_right) / d, v.dot(_up) / d, c.w * SPIRIT_SCALE / d))


## Push a sprite out of every spirit silhouette (smooth radial falloff, as the study).
func _clear(p: Vector3, size: float) -> Vector3:
	var v := p - _eye
	var dp := v.dot(_fwd)
	if dp < 0.05:
		return p
	var x := v.dot(_right) / dp
	var y := v.dot(_up) / dp
	var mm := (size * 1.15 + 0.02) / dp
	var e1 := 1.3
	var gexp := e1 / (e1 - 1.0)
	var moved := false
	for _it in 2:
		for c in _sil:
			var big_r := c.z * 1.06 + mm
			var ox := x - c.x
			var oy := y - c.y
			var d := sqrt(ox * ox + oy * oy)
			var e := d / big_r
			if e >= e1:
				continue
			var e2 := 1.0 + (e1 - 1.0) * pow(e / e1, gexp)
			if d > 1e-6:
				var k := e2 * big_r / d
				x = c.x + ox * k
				y = c.y + oy * k
			else:
				x = c.x + e2 * big_r
				y = c.y
			moved = true
	if not moved:
		return p
	return _eye + (_fwd + _right * x + _up * y) * dp


func _push(p: Vector3, size: float, kind: int, alpha: float, roll: float, tint: Color) -> void:
	if kind < 2 and not _sil.is_empty():
		p = _clear(p, size)
	if _count >= MAX_PARTICLES or alpha <= 0.002:
		return
	_sparkles.set_instance_transform(_count, Transform3D(Basis.IDENTITY, p))
	_sparkles.set_instance_color(_count, tint)
	_sparkles.set_instance_custom_data(_count, Color(size, float(kind), alpha, roll))
	_count += 1


static func _hash1(n: float) -> float:
	var s := sin(n * 127.1 + 311.7) * 43758.5453123
	return s - floorf(s)
