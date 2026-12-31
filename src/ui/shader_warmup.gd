class_name ShaderWarmup
extends RefCounted

## Warms a hidden 3D scene in a SubViewport before it is first shown, so showing it doesn't
## stall on first-use costs: shader compiles (every distinct shader / material the scene draws,
## on its first draw), generated textures and mesh uploads. Measured on the Hub's Guests lineup
## (GuestLineupStage), these made its first frame several times a normal frame.
##
## It renders the scene offscreen at a small size, one frame at a time, each frame drawing only
## the next part of it (a material compiles on its first draw; drawing what is already warm
## again would only add to every frame), so each frame compiles about one new shader and the
## cost is spread over the frames instead of falling on one:
##   - geometry is taken in tree order; a geometry that brings a material not drawn yet starts
##     a new step, one that only reuses drawn materials joins the current step (up to
##     MAX_PER_STEP geometries a step, so a big scene's draws are spread out as well);
##   - a geometry bringing several new materials at once (a toon material and its outline
##     next pass) first gets one probe step per extra material: a stand-in of its own mesh drawn
##     with just that material (no next pass), freed the next step.
## Geometry not being drawn sits on PENDING_LAYER, which the camera leaves out; the scene's
## visibility, materials and transforms are never touched.
##
##   start()   plans the steps and hides the geometry under `root` (once the scene is built)
##   step()    one frame's work: the next step, rendered once; true (nothing left to do) on the
##             frame after the last step rendered
##   finish()  restores every geometry's layers, the camera's cull mask and the viewport's size, frees the
##             probe (call it as soon as the scene is shown, warm or not: it is then simply drawn)
##
## Materials are told apart by shader for ShaderMaterials (materials of one shader share its
## compiled code) and by resource for every other material (conservative: two equal
## StandardMaterial3Ds cost one extra, cheap frame). The owner drives step() from its _process
## while the scene is hidden and sets the viewport's update mode back after finish(); an owner
## that rebuilds the scene calls finish() first and starts a new ShaderWarmup.

## Render layer 20: the not-yet-revealed geometry (the scene must not use it otherwise).
const PENDING_LAYER: int = 1 << 19
## Most geometries drawn in one step.
const MAX_PER_STEP: int = 8

var _viewport: SubViewport
var _camera: Camera3D
var _root: Node
var _render_size: Vector2i
## The plan (plan()): {"reveal": Array[GeometryInstance3D]} or {"probe": Material, "source":
## MeshInstance3D}.
var _steps: Array[Dictionary] = []
## GeometryInstance3D -> its own layers (while warming, only the current step's are on them).
var _layers: Dictionary = {}
var _shown: Array = []
var _probe: MeshInstance3D
var _next: int = 0
var _started: bool = false
var _finished: bool = false
var _saved_cull_mask: int = 0
var _saved_size: Vector2i = Vector2i.ZERO


func _init(viewport: SubViewport, camera: Camera3D, root: Node, render_size: Vector2i = Vector2i(320, 180)) -> void:
	_viewport = viewport
	_camera = camera
	_root = root
	_render_size = render_size


## Plans the steps and hides the geometry. Returns the number of steps (rendered frames).
func start() -> int:
	if _started:
		return _steps.size()
	_started = true
	_steps = plan(_root)
	_saved_cull_mask = _camera.cull_mask
	_saved_size = _viewport.size
	_camera.cull_mask = _saved_cull_mask & ~PENDING_LAYER
	_viewport.size = _render_size
	for entry in _steps:
		for gi: GeometryInstance3D in entry.get("reveal", []):
			_layers[gi] = gi.layers
			gi.layers = PENDING_LAYER
	return _steps.size()


## One frame's work: the next step (a reveal or a probe), and the viewport renders once (this
## frame). True, with nothing done, once every step has rendered in an earlier frame: the scene
## is warm, call finish().
func step() -> bool:
	if not _started:
		start()
	_free_probe()
	for gi: Variant in _shown:
		if is_instance_valid(gi):
			(gi as GeometryInstance3D).layers = PENDING_LAYER
	_shown.clear()
	if _finished or _next >= _steps.size():
		return true
	var entry := _steps[_next]
	_next += 1
	if entry.has("probe"):
		_show_probe(entry["probe"], entry["source"])
	else:
		for gi: GeometryInstance3D in entry["reveal"]:
			if is_instance_valid(gi):
				gi.layers = _layers[gi]
				_shown.append(gi)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	return false


## Puts everything back (any geometry not revealed yet included). Safe to call more than once
## and after the scene's nodes were freed.
func finish() -> void:
	if _finished:
		return
	_finished = true
	_free_probe()
	if not _started:
		return
	for gi: Variant in _layers:
		if is_instance_valid(gi):
			(gi as GeometryInstance3D).layers = _layers[gi]
	_layers.clear()
	_shown.clear()
	if is_instance_valid(_camera):
		_camera.cull_mask = _saved_cull_mask
	if is_instance_valid(_viewport):
		_viewport.size = _saved_size


func is_started() -> bool:
	return _started


func is_finished() -> bool:
	return _finished


func get_step_count() -> int:
	return _steps.size()


func get_steps_done() -> int:
	return _next


## A stand-in of `source` (same mesh, place and layers) drawn with `material` alone.
func _show_probe(material: Material, source: MeshInstance3D) -> void:
	if not is_instance_valid(source) or not source.is_inside_tree():
		return
	_probe = MeshInstance3D.new()
	_probe.name = "WarmupProbe"
	_probe.mesh = source.mesh
	_probe.material_override = material
	_probe.cast_shadow = source.cast_shadow
	_probe.layers = _layers.get(source, source.layers)
	_root.add_child(_probe)
	_probe.global_transform = source.global_transform


func _free_probe() -> void:
	if is_instance_valid(_probe):
		_probe.get_parent().remove_child(_probe)
		_probe.free()
	_probe = null


## The warm-up plan for the geometry under `root`, in tree order (see the header):
## [{"reveal": [GeometryInstance3D, ...]} | {"probe": Material, "source": MeshInstance3D}, ...].
static func plan(root: Node) -> Array[Dictionary]:
	var steps: Array[Dictionary] = []
	var seen: Dictionary = {}
	for node in root.find_children("*", "GeometryInstance3D", true, false):
		var gi := node as GeometryInstance3D
		var fresh: Array[Material] = []
		for mat in draw_passes(gi):
			var key := material_key(mat)
			if not seen.has(key):
				seen[key] = true
				fresh.append(mat)
		var mi := gi as MeshInstance3D
		if fresh.size() > 1 and mi and mi.mesh:
			for i in fresh.size() - 1:
				steps.append({"probe": _single_pass(fresh[i]), "source": mi})
		if not fresh.is_empty() or steps.is_empty() or not steps.back().has("reveal") \
				or steps.back()["reveal"].size() >= MAX_PER_STEP:
			steps.append({"reveal": [gi]})
		else:
			steps.back()["reveal"].append(gi)
	return steps


## Every material pass a geometry draws with: its materials (override, else each surface's;
## then the overlay), each followed by its next passes. A geometry without one draws the
## default material (null).
static func draw_passes(gi: GeometryInstance3D) -> Array[Material]:
	var materials: Array[Material] = []
	if gi.material_override:
		materials.append(gi.material_override)
	elif gi is MeshInstance3D:
		var mi := gi as MeshInstance3D
		for i in (mi.mesh.get_surface_count() if mi.mesh else 0):
			var mat := mi.get_active_material(i)
			if mat:
				materials.append(mat)
	if gi.material_overlay:
		materials.append(gi.material_overlay)
	var passes: Array[Material] = []
	for mat in materials:
		var pass_mat: Material = mat
		while pass_mat:
			passes.append(pass_mat)
			pass_mat = pass_mat.next_pass
	if passes.is_empty():
		passes.append(null)
	return passes


## What compiles once for a material: its shader (ShaderMaterial), else the material itself.
static func material_key(mat: Material) -> String:
	if mat == null:
		return "default"
	var shader_mat := mat as ShaderMaterial
	if shader_mat and shader_mat.shader:
		return "shader:%d" % shader_mat.shader.get_instance_id()
	return "material:%d" % mat.get_instance_id()


## `mat` without its next passes (a probe draws one pass only).
static func _single_pass(mat: Material) -> Material:
	if mat.next_pass == null:
		return mat
	var single := mat.duplicate() as Material
	single.next_pass = null
	return single
