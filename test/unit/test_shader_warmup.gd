# test/unit/test_shader_warmup.gd
extends GutTest

## ShaderWarmup (a hidden 3D scene drawn offscreen a part per frame before its first show) and
## the guest lineup stage's use of it: a hidden stage builds on prewarm() or show, warms up over
## frames, a show mid warm-up puts everything back, and the same entries keep the row as built.

const SHADER_CODE: String = "shader_type spatial;\nvoid fragment() { ALBEDO = vec3(1.0); }\n"
const INK_CODE: String = "shader_type spatial;\nrender_mode cull_front;\nvoid fragment() { ALBEDO = vec3(0.0); }\n"


func _shader(code: String) -> Shader:
	var shader := Shader.new()
	shader.code = code
	return shader


func _shader_material(shader: Shader, next: Material = null) -> ShaderMaterial:
	var mat := ShaderMaterial.new()
	mat.shader = shader
	mat.next_pass = next
	return mat


func _mesh(parent: Node, node_name: String, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = node_name
	mi.mesh = BoxMesh.new()
	mi.material_override = material
	parent.add_child(mi)
	return mi


## A SubViewport scene: {viewport, camera, root} (root holds the geometry).
func _scene() -> Dictionary:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(2, 2)
	viewport.own_world_3d = true
	viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child_autofree(viewport)
	var root := Node3D.new()
	root.name = "Root"
	viewport.add_child(root)
	var camera := Camera3D.new()
	camera.position = Vector3(0.0, 0.0, 6.0)
	viewport.add_child(camera)
	return {"viewport": viewport, "camera": camera, "root": root}


func _lineup_entries(ids: Array) -> Array[GuestLineupEntry]:
	var out: Array[GuestLineupEntry] = []
	for id: String in ids:
		var def: GuestDefinition = ContentRegistry.get_definition("guests", id)
		out.append(GuestLineupEntry.new(def, 1, def.is_boss))
	return out


func _hidden_stage() -> GuestLineupStage:
	var holder := Control.new()
	holder.visible = false
	holder.size = Vector2(960.0, 540.0)
	add_child_autofree(holder)
	var stage := GuestLineupStage.new()
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	holder.add_child(stage)
	return stage


# =============================================================================
# ShaderWarmup
# =============================================================================

func test_plan_starts_a_step_per_new_material_and_groups_reused_ones() -> void:
	var scene := _scene()
	var root: Node3D = scene["root"]
	var toon := _shader(SHADER_CODE)
	var ink := _shader(INK_CODE)
	var standard := StandardMaterial3D.new()
	var a := _mesh(root, "A", standard)
	var b := _mesh(root, "B", standard)  # same material: rides along with A
	var c := _mesh(root, "C", _shader_material(toon))
	var d := _mesh(root, "D", _shader_material(toon))  # another material of a drawn shader
	var e := _mesh(root, "E", _shader_material(toon, _shader_material(ink)))  # only its ink pass is new
	var steps := ShaderWarmup.plan(root)
	assert_eq(steps.size(), 3)
	assert_eq(steps[0]["reveal"], [a, b])
	assert_eq(steps[1]["reveal"], [c, d], "materials of one shader compile once")
	assert_eq(steps[2]["reveal"], [e])
	assert_eq(ShaderWarmup.draw_passes(e).size(), 2, "a material's next pass is drawn too")


func test_plan_probes_each_extra_new_material_of_one_geometry() -> void:
	var scene := _scene()
	var root: Node3D = scene["root"]
	var ink := _shader_material(_shader(INK_CODE))
	var body := _shader_material(_shader(SHADER_CODE), ink)
	var spirit := _mesh(root, "Spirit", body)
	var steps := ShaderWarmup.plan(root)
	assert_eq(steps.size(), 2, "one probe, then the geometry itself")
	assert_eq(steps[0]["source"], spirit)
	var probe_mat: ShaderMaterial = steps[0]["probe"]
	assert_eq(probe_mat.shader, body.shader, "the probe draws the body's shader")
	assert_null(probe_mat.next_pass, "alone, so its ink compiles in the next frame")
	assert_eq(body.next_pass, ink, "the scene's own material is never changed")
	assert_eq(steps[1]["reveal"], [spirit])


func test_plan_caps_the_geometry_drawn_in_one_step() -> void:
	var scene := _scene()
	var root: Node3D = scene["root"]
	var shared := StandardMaterial3D.new()
	for i in ShaderWarmup.MAX_PER_STEP + 3:
		_mesh(root, "M%d" % i, shared)
	var steps := ShaderWarmup.plan(root)
	assert_eq(steps.size(), 2)
	assert_eq(steps[0]["reveal"].size(), ShaderWarmup.MAX_PER_STEP)
	assert_eq(steps[1]["reveal"].size(), 3)


func test_steps_draw_one_part_at_a_time_and_finish_restores_everything() -> void:
	var scene := _scene()
	var root: Node3D = scene["root"]
	var viewport: SubViewport = scene["viewport"]
	var camera: Camera3D = scene["camera"]
	var a := _mesh(root, "A", StandardMaterial3D.new())
	a.layers = 1 | 4
	var b := _mesh(root, "B", StandardMaterial3D.new())
	var warmup := ShaderWarmup.new(viewport, camera, root, Vector2i(64, 36))
	assert_eq(warmup.start(), 2)
	assert_eq(a.layers, ShaderWarmup.PENDING_LAYER, "hidden until its step")
	assert_eq(camera.cull_mask & ShaderWarmup.PENDING_LAYER, 0, "the camera leaves the pending layer out")
	assert_eq(viewport.size, Vector2i(64, 36), "renders small")
	assert_false(warmup.step())
	assert_eq(a.layers, 1 | 4, "step 1 draws A on its own layers")
	assert_eq(b.layers, ShaderWarmup.PENDING_LAYER)
	assert_eq(viewport.render_target_update_mode, SubViewport.UPDATE_ONCE, "one offscreen frame")
	assert_false(warmup.step())
	assert_eq(a.layers, ShaderWarmup.PENDING_LAYER, "A is warm: not drawn again")
	assert_eq(b.layers, 1)
	assert_true(warmup.step(), "done once the last step has rendered")
	warmup.finish()
	assert_eq(a.layers, 1 | 4)
	assert_eq(b.layers, 1)
	assert_ne(camera.cull_mask & ShaderWarmup.PENDING_LAYER, 0, "the camera's mask is back")
	assert_eq(viewport.size, Vector2i(2, 2), "and the viewport's size")
	warmup.finish()  # idempotent


func test_probe_is_a_stand_in_freed_on_the_next_step() -> void:
	var scene := _scene()
	var root: Node3D = scene["root"]
	_mesh(root, "Spirit", _shader_material(_shader(SHADER_CODE), _shader_material(_shader(INK_CODE))))
	var warmup := ShaderWarmup.new(scene["viewport"], scene["camera"], root)
	warmup.start()
	warmup.step()
	var probe := root.get_node_or_null("WarmupProbe") as MeshInstance3D
	assert_not_null(probe, "the probe stands in for the spirit")
	assert_eq(probe.layers, 1)
	warmup.step()
	assert_null(root.get_node_or_null("WarmupProbe"), "freed")
	warmup.finish()


func test_finish_is_safe_after_the_scene_was_freed() -> void:
	var scene := _scene()
	var root: Node3D = scene["root"]
	var a := _mesh(root, "A", StandardMaterial3D.new())
	var warmup := ShaderWarmup.new(scene["viewport"], scene["camera"], root)
	warmup.start()
	warmup.step()
	a.free()
	warmup.finish()
	assert_true(warmup.is_finished())


# =============================================================================
# Guest lineup stage
# =============================================================================

func test_hidden_stage_builds_on_prewarm_and_warms_up_over_frames() -> void:
	var stage := _hidden_stage()
	stage.set_entries(_lineup_entries(["hungry_traveler", "playful_child"]))
	assert_eq(stage.get_actor_count(), 0, "a hidden stage only records the row")
	stage.prewarm()
	assert_true(stage.is_warming_up())
	var waited := 0
	while stage.get_warmup() == null and waited < 30:
		await wait_process_frames(1)
		waited += 1
	assert_eq(stage.get_actor_count(), 2, "built by the warm-up")
	assert_not_null(stage.get_warmup(), "then warms up")
	assert_eq(stage.camera.cull_mask & ShaderWarmup.PENDING_LAYER, 0, "pending geometry is left out")
	var frames := 0
	while stage.is_warming_up() and frames < 300:
		await wait_process_frames(1)
		frames += 1
	assert_true(stage.is_warm(), "warm within %d frames" % frames)
	assert_null(stage.get_warmup())
	assert_ne(stage.camera.cull_mask & ShaderWarmup.PENDING_LAYER, 0, "camera restored")
	assert_eq(stage.viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "hidden: not rendering")
	for gi in stage.viewport.find_children("*", "GeometryInstance3D", true, false):
		assert_ne((gi as GeometryInstance3D).layers, ShaderWarmup.PENDING_LAYER, "%s back on its layers" % gi.name)
	assert_false(stage.get_veil_alpha() > 0.0, "the veil is back to the stage's own state")


func test_showing_the_stage_mid_warmup_ends_it_and_draws_everything() -> void:
	var stage := _hidden_stage()
	stage.set_entries(_lineup_entries(["hungry_traveler", "playful_child", "baku"]))
	stage.prewarm()
	await wait_process_frames(4)
	assert_not_null(stage.get_warmup(), "mid warm-up")
	stage.get_parent().visible = true  # the player opened it early
	assert_false(stage.is_warming_up())
	assert_null(stage.get_warmup())
	assert_eq(stage.viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS)
	assert_ne(stage.camera.cull_mask & ShaderWarmup.PENDING_LAYER, 0)
	for gi in stage.viewport.find_children("*", "GeometryInstance3D", true, false):
		assert_ne((gi as GeometryInstance3D).layers, ShaderWarmup.PENDING_LAYER, "%s drawn" % gi.name)
	assert_null(stage.viewport.find_child("WarmupProbe", true, false))
	assert_eq(stage.get_actor_count(), 3)


func test_showing_an_unbuilt_stage_builds_it() -> void:
	var stage := _hidden_stage()
	stage.set_entries(_lineup_entries(["hungry_traveler"]))
	stage.get_parent().visible = true
	assert_eq(stage.get_actor_count(), 1)
	assert_true(stage.is_warm())


func test_same_entries_keep_the_row_as_built() -> void:
	var stage := _hidden_stage()
	stage.get_parent().visible = true
	stage.set_entries(_lineup_entries(["hungry_traveler", "playful_child"]))
	var guest := stage.get_actor_guest(0)
	stage.focus(1, false)
	stage.set_entries(_lineup_entries(["hungry_traveler", "playful_child"]))
	assert_eq(stage.get_actor_guest(0), guest, "no rebuild")
	assert_false(stage.is_focused(), "back to the whole row")
	stage.set_entries(_lineup_entries(["playful_child"]))
	assert_eq(stage.get_actor_count(), 1, "a different row rebuilds")


func test_a_rebuilt_row_brings_its_own_materials() -> void:
	var stage := _hidden_stage()
	stage.get_parent().visible = true
	stage.set_entries(_lineup_entries(["hungry_traveler", "playful_child"]))
	var first_set: RefCounted = stage._mats
	stage.set_entries(_lineup_entries(["baku"]))
	assert_ne(stage._mats, first_set, "the old row's materials are not kept animating")


func test_same_entries_compares_guests_counts_and_boss_flags() -> void:
	var a := _lineup_entries(["hungry_traveler", "playful_child"])
	assert_true(GuestLineupData.same_entries(a, _lineup_entries(["hungry_traveler", "playful_child"])))
	assert_false(GuestLineupData.same_entries(a, _lineup_entries(["playful_child", "hungry_traveler"])))
	var counted := _lineup_entries(["hungry_traveler", "playful_child"])
	counted[1].count = 3
	assert_false(GuestLineupData.same_entries(a, counted))
	var boss := _lineup_entries(["hungry_traveler", "playful_child"])
	boss[1].is_boss = true
	assert_false(GuestLineupData.same_entries(a, boss))
