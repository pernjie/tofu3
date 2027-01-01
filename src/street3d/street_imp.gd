extends Node3D
## A stall's Imp on the 3D street: a small, softly glowing orb spirit with two big eyes. It
## floats beside the right end of the stall's marker bar (the model's Anchor_Markers), just
## past the counter's corner, so it never covers the stall's face. It bobs gently, blinks now
## and then and looks out at the street.
##
## Procedural and self-contained (no model files). Art only: the look comes from STYLES keyed
## by the Imp's id, with DEFAULT_STYLE for any Imp without one (a mod's Imp looks like this
## until it adds a style), the same way street_slot_marks.gd styles its marks. Never logic.
##
## Colours stay off lavender (the guests' colour) and off fire: the Barker is a warm
## honey glow, deepening to amber at the rim.

const STYLES: Dictionary = {
	"barker": {"core": Color(1.0, 0.9, 0.62), "rim": Color(0.98, 0.52, 0.16), "glow": Color(1.0, 0.62, 0.22)},
}
const DEFAULT_STYLE: Dictionary = {
	"core": Color(0.93, 1.0, 0.96), "rim": Color(0.3, 0.8, 0.6), "glow": Color(0.35, 0.85, 0.65),
}
const RADIUS: float = 0.21
## Where the first Imp floats, from the marker bar's front face: past the counter's right
## corner (the counter is 1.6 wide each side of the bar's centre), a little above the bar
## and forward of the face. A second Imp takes the left corner, a third floats above the
## first, and so on.
const PERCH: Vector3 = Vector3(1.96, 0.36, 0.3)
const STACK_STEP: float = 0.42
const BOB_HEIGHT: float = 0.035
const BOB_SPEED: float = 2.2
const BLINK_EVERY: float = 3.7
const BLINK_TIME: float = 0.14
const EYE_GAP: float = 0.078
const EYE_SIZE: Vector3 = Vector3(0.085, 0.11, 0.04)
const ORB_SHADER: String = """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec3 core : source_color;
uniform vec3 rim : source_color;
void fragment() {
	float edge = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.6);
	ALBEDO = mix(core, rim, edge);
}
"""

static var _orb_shader: Shader

var _phase: float = 0.0
var _rest: Vector3
var _body: MeshInstance3D
var _halo: MeshInstance3D
var _eyes: Array[Node3D] = []


func _init(imp_id: String, marker_anchor: Vector3, index: int, phase: float) -> void:
	name = "Imp_%d" % index
	_phase = phase
	var side := 1.0 if index % 2 == 0 else -1.0
	_rest = marker_anchor + Vector3(PERCH.x * side, PERCH.y + STACK_STEP * (index / 2), PERCH.z)
	position = _rest
	var style: Dictionary = STYLES.get(imp_id, DEFAULT_STYLE)
	_halo = _make_halo(style["glow"])
	add_child(_halo)
	_body = MeshInstance3D.new()
	_body.name = "Body"
	_body.mesh = _sphere(RADIUS, 24, 12)
	_body.material_override = _orb_material(style)
	_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_body)
	for eye_side: float in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.name = "Eye"
		eye.position = Vector3(eye_side * EYE_GAP, RADIUS * 0.1, RADIUS * 0.86)
		eye.scale = EYE_SIZE
		_body.add_child(eye)
		eye.add_child(_part(_sphere(0.5, 12, 6), Color(1.0, 1.0, 1.0), Vector3.ZERO, Vector3.ONE))
		eye.add_child(_part(_sphere(0.5, 12, 6), Color(0.13, 0.07, 0.05), Vector3(eye_side * -0.08, -0.06, 0.32),
				Vector3(0.62, 0.66, 0.6)))
		eye.add_child(_part(_sphere(0.5, 8, 4), Color(1.0, 1.0, 1.0), Vector3(eye_side * -0.2, 0.12, 0.6),
				Vector3(0.2, 0.2, 0.2)))
		_eyes.append(eye)


## Per frame: the bob (with a slight squash at the bottom), the blink and a soft glow pulse.
func update(t: float) -> void:
	var s := sin(t * BOB_SPEED + _phase)
	position = _rest + Vector3(0.0, BOB_HEIGHT * s, 0.0)
	var squash := 1.0 - 0.06 * maxf(0.0, -s)
	var widen := 1.0 / sqrt(squash)
	_body.scale = Vector3(widen, squash, widen)
	var blink := fmod(t + _phase * 1.7, BLINK_EVERY) < BLINK_TIME
	for eye in _eyes:
		eye.scale = Vector3(EYE_SIZE.x, EYE_SIZE.y * (0.1 if blink else 1.0), EYE_SIZE.z)
	_halo.transparency = 0.25 + 0.15 * sin(t * 1.3 + _phase)


static func _sphere(radius: float, segments: int, rings: int) -> SphereMesh:
	var sphere := SphereMesh.new()
	sphere.radius = radius
	sphere.height = radius * 2.0
	sphere.radial_segments = segments
	sphere.rings = rings
	return sphere


static func _orb_material(style: Dictionary) -> ShaderMaterial:
	## Self-lit: a bright core fading to a warmer rim, so it reads as glowing under any light.
	if _orb_shader == null:
		_orb_shader = Shader.new()
		_orb_shader.code = ORB_SHADER
	var mat := ShaderMaterial.new()
	mat.shader = _orb_shader
	mat.set_shader_parameter("core", style["core"])
	mat.set_shader_parameter("rim", style["rim"])
	return mat


static func _part(mesh: Mesh, color: Color, offset: Vector3, size: Vector3) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.position = offset
	part.scale = size
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	part.material_override = mat
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return part


static func _make_halo(color: Color) -> MeshInstance3D:
	## A camera-facing soft disc behind the orb: its glow, with no light of its own.
	var halo := MeshInstance3D.new()
	halo.name = "Halo"
	var quad := QuadMesh.new()
	quad.size = Vector2(RADIUS * 5.0, RADIUS * 5.0)
	halo.mesh = quad
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	mat.albedo_color = color
	var gradient := Gradient.new()
	gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.85))
	gradient.set_color(1, Color(1.0, 1.0, 1.0, 0.0))
	var tex := GradientTexture2D.new()
	tex.gradient = gradient
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	mat.albedo_texture = tex
	halo.material_override = mat
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return halo
