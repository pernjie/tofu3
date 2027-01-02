# test/integration/test_street_stall_lanterns.gd
extends GutTest

## The enhancement lanterns on the 3D street (LanternChain, StreetStall), headless: one chochin per
## side hook for 1-2; for 3-6 chains of up to 3 a side, filling left / right in turn, each new one
## hanging below the last; past that a gold tally bead on each chain's bottom lantern. Each keeps
## its enhancement's emblem, each side casts one light, and on every stall body (and every roof and
## tier above it) the lanterns stay clear of the stall and inside its half of the slot, so they
## never reach a neighbour. A body that keeps something under a hook (the Unagi's fan) hangs fewer
## there. Clearance from the guests in front is in test_street_3d_view.gd.

const LanternChain = preload("res://src/street3d/lantern_chain.gd")
const StreetStall = preload("res://src/street3d/street_stall.gd")
const StreetModels = preload("res://src/street3d/street_models.gd")
const StreetLayout = preload("res://src/street3d/street_layout.gd")
const EdoMaterials = preload("res://src/street3d/edo_materials.gd")

const COUNTS: Array[int] = [0, 1, 2, 3, 6, 9]
## Sampling step over a model's triangles, and the height bands of a lantern's measured profile.
const STEP: float = 0.03
const BAND: float = 0.01
## How far from a hook's axis stall geometry is read (a full-size lantern swinging reaches ~0.3).
const NEAR: float = 0.4

var _mats: EdoMaterials


func before_each():
	_mats = EdoMaterials.new()


func _stall(scene: PackedScene, kind: String, need: String = "") -> StreetStall:
	var parent := Node3D.new()
	add_child_autofree(parent)
	var spec := {"kind": kind}
	if not need.is_empty():
		spec["need"] = need
	return StreetStall.new(scene, parent, _mats, spec, 0, 0, Vector3.ZERO)


## Every stall body: the two baselines and each stall with a model of its own.
func _bodies() -> Array:
	var out: Array = [[StreetModels.PRODUCT_STALL, "tofu"], [StreetModels.SERVICE_STALL, "theatre"]]
	for id: String in StreetModels.STALL_MODELS:
		out.append([StreetModels.STALL_MODELS[id]["scene"], StreetModels.STALL_MODELS[id]["kind"]])
	return out


## Clearance profiles with nothing under either hook, 4 m deep.
func _open() -> Array:
	var out: Array = []
	for side in LanternChain.SIDES:
		var near := PackedFloat32Array()
		near.resize(200)
		near.fill(INF)
		out.append(near)
	return out


func _set_count(stall: StreetStall, count: int) -> void:
	stall.set_state(1, 1.0, Vector3(5, 5, 0), count, false, true)


func _lanterns(stall: StreetStall, side: int) -> Array[Node3D]:
	var out: Array[Node3D] = []
	for child in stall.lantern_chain(side).get_children():
		if String(child.name).begins_with("Lantern_"):
			out.append(child as Node3D)
	return out


func _tally(stall: StreetStall, side: int) -> Node3D:
	return stall.lantern_chain(side).get_node_or_null("Tally") as Node3D


# =============================================================================
# The layout (pure numbers)
# =============================================================================

func test_layout_at_0_1_2_3_6_9():
	var expected := {
		0: [[[], []], 1.0, false],
		1: [[[0], []], 1.0, false],
		2: [[[0], [1]], 1.0, false],
		3: [[[0, 2], [1]], LanternChain.SCALES[1], false],
		6: [[[0, 2, 4], [1, 3, 5]], LanternChain.SCALES[2], false],
		9: [[[0, 2, 4], [1, 3, 5]], LanternChain.SCALES[2], true],
	}
	for count: int in COUNTS:
		var spec := LanternChain.layout(count, _open())
		assert_eq(spec["columns"], expected[count][0], "%d: one per hook, then chains filling left / right" % count)
		assert_almost_eq(float(spec["scale"]), float(expected[count][1]), 0.001, "%d: sized by the longest chain" % count)
		assert_eq(spec["tally"], expected[count][2], "%d: the tally bead only past 6" % count)
	assert_eq(LanternChain.shown(LanternChain.layout(9, _open())), 6, "chains stay at 3 a side")
	assert_true(LanternChain.layout(40, _open())["tally"], "any count past 6 shows the bead")


func test_a_blocked_side_hangs_the_rest_on_the_other_then_shows_the_bead():
	# something stands right under the right hook from 1.1 down (as the Unagi's fan does): only a
	# full-size lantern fits there
	var near := _open()
	var fan: PackedFloat32Array = near[1]
	for i in range(55, 200):
		fan[i] = 0.0
	near[1] = fan
	assert_eq(LanternChain.layout(2, near)["columns"], [[0], [1]], "1-2 as on any stall")
	assert_eq(LanternChain.layout(4, near)["columns"], [[0, 2, 3], [1]], "the 4th hangs on the left")
	var many := LanternChain.layout(5, near)
	assert_true(many["tally"], "past what fits, the bead says more")
	assert_lt(LanternChain.shown(many), 5, "never a count that looks exact")
	var wall := PackedFloat32Array()
	wall.resize(200)
	wall.fill(0.0)
	near = [wall, wall]
	assert_eq(LanternChain.shown(LanternChain.layout(1, near)), 0, "no room at all: no lantern")


func test_a_chain_is_sized_and_spaced_from_its_hook():
	for n in range(1, LanternChain.COLUMN_MAX + 1):
		var scale: float = LanternChain.SCALES[n - 1]
		assert_almost_eq(LanternChain.lantern_drop(0, scale) + LanternChain.CORD_END * scale, LanternChain.CORD_END,
				0.001,
				"every chain's top cap hangs where a full-size lantern's does (clear of the eave beam)")
		for k in range(1, n):
			assert_almost_eq(LanternChain.lantern_drop(k, scale) - LanternChain.lantern_drop(k - 1, scale),
					LanternChain.PITCH * scale, 0.001, "each hangs from the bottom cap of the one above")
	assert_gt(LanternChain.chain_length(3, LanternChain.SCALES[2], true), LanternChain.chain_length(1, 1.0, false),
			"a longer chain reaches lower")
	assert_lt(LanternChain.chain_length(3, LanternChain.SCALES[2], true), 1.6,
			"but stays above a product stall's counter front (0.94 under a 2.56 hook)")


func test_the_chain_numbers_match_the_lantern_model():
	for scene: PackedScene in StreetStall.LANTERN_SCENES:
		var lantern := scene.instantiate() as Node3D
		add_child_autofree(lantern)
		var box := _bounds(lantern)
		var label := scene.resource_path.get_file()
		assert_almost_eq(-box.position.y, LanternChain.LENGTH, 0.01, "%s: hook to tassel end" % label)
		var anchor := lantern.find_child("Anchor_Light") as Node3D
		assert_almost_eq(-anchor.position.y, LanternChain.PAPER_CENTRE, 0.01, "%s: paper centre" % label)
		var profile := _profile(lantern)
		for i in profile.size():
			if profile[i] <= 0.0:
				continue
			var depth := i * BAND
			var r := LanternChain.radius_between(depth, depth + BAND, 1, 1.0, false)
			assert_true(profile[i] <= r + 0.005, "%s: the chain's shape holds the model at depth %.2f (%.3f > %.3f)"
					% [label, depth, profile[i], r])


# =============================================================================
# On a stall
# =============================================================================

func test_lanterns_hang_in_chains_at_0_1_2_3_6_9():
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu")
	var hook_l := stall.root.find_child("LanternHook_L") as Node3D
	for count: int in COUNTS:
		_set_count(stall, count)
		assert_eq(stall.lantern_count(), count, "%d: the count is kept whole" % count)
		var spec := stall.lantern_layout
		var scale: float = spec["scale"]
		var shown := 0
		for side in LanternChain.SIDES:
			var lanterns := _lanterns(stall, side)
			var column: Array = spec["columns"][side]
			assert_eq(lanterns.size(), column.size(), "%d: side %d holds its column" % [count, side])
			shown += lanterns.size()
			for k in lanterns.size():
				var lantern := lanterns[k]
				var index: int = column[k]
				assert_eq(String(lantern.name), "Lantern_%d" % index, "%d: top first, in the order gained" % count)
				assert_not_null(lantern.find_child(["Lantern_Fresh", "Lantern_Exotic"][index % 2], true, false),
						"%d: lantern %d keeps its emblem" % [count, index])
				assert_almost_eq(lantern.scale.x, scale, 0.001, "%d: every lantern the stall's size" % count)
				assert_almost_eq(lantern.position.x, 0.0, 0.001, "%d: straight below the hook" % count)
				assert_almost_eq(lantern.position.z, 0.0, 0.001, "%d: straight below the hook" % count)
				if k > 0:
					assert_almost_eq(lanterns[k - 1].position.y - lantern.position.y,
							LanternChain.PITCH * scale, 0.001, "%d: hanging from the one above" % count)
			var tally := _tally(stall, side)
			assert_eq(tally != null, count > 6 and not column.is_empty(),
					"%d: a tally bead on side %d only past 6" % [count, side])
			if tally:
				assert_lt(tally.position.y, lanterns[-1].position.y, "on the bottom lantern")
		assert_eq(shown, mini(count, 6), "%d: shown lanterns" % count)
		assert_eq(stall.shown_lanterns(), shown)
		var lit: Array = stall.update(1.0, 0.0, 1.0)
		assert_eq(lit.size(), mini(count, 2), "%d: one light and halo per side's chain" % count)
		for side in LanternChain.SIDES:
			var light := stall.lantern_chain(side).get_node("Light") as OmniLight3D
			assert_eq(stall.lantern_chain(side).visible, not (spec["columns"][side] as Array).is_empty(),
					"%d: an empty hook stays bare, its light off" % count)
			assert_true(light.position.y < 0.0 or (spec["columns"][side] as Array).is_empty(),
					"the light hangs among its lanterns")
	assert_true(hook_l.find_child("Lanterns_L", true, false) != null, "the left chain hangs on the left hook")


func test_a_longer_chain_swings_no_further_than_a_lone_lantern():
	var lone := LanternChain.SWAY * LanternChain.LENGTH
	for n in range(1, LanternChain.COLUMN_MAX + 1):
		var scale: float = LanternChain.SCALES[n - 1]
		for tally in [false, true]:
			var swing := LanternChain.sway_angle(n, scale, tally) * LanternChain.chain_length(n, scale, tally)
			assert_lt(swing, lone + 0.001, "%d lanterns: the bottom swings as far at most" % n)


func test_light_stays_within_budget_however_many_lanterns():
	var stall := _stall(StreetModels.PRODUCT_STALL, "tofu")
	_set_count(stall, 9)
	var lights := stall.root.find_children("*", "OmniLight3D", true, false)
	assert_eq(lights.size(), 3, "1 interior + 1 per side's chain, whatever it holds")


func test_every_body_roof_and_tier_keeps_its_lanterns_clear():
	for body: Array in _bodies():
		var stall := _stall(body[0], body[1])
		var label := (body[0] as PackedScene).resource_path.get_file()
		var points := _body_points(stall)
		var half_slot := StreetLayout.DEFAULT_METRICS["slot_w"] * 0.5
		for count: int in [1, 2, 3, 4, 6, 9]:
			_set_count(stall, count)
			assert_gt(stall.shown_lanterns(), 0, "%s, %d: it hangs lanterns" % [label, count])
			for side in LanternChain.SIDES:
				var chain := stall.lantern_chain(side)
				var rest := chain.basis
				var column: Array = stall.lantern_layout["columns"][side]
				var angle := LanternChain.sway_angle(column.size(), stall.lantern_layout["scale"],
						stall.lantern_layout["tally"])
				for sway in [0.0, 1.0, -1.0]:
					chain.basis = rest * Basis(Vector3.BACK, sway * angle) * Basis(Vector3.RIGHT, 0.5 * sway * angle)
					for lantern in _lanterns(stall, side):
						var hit := _first_hit(lantern, stall.root, points[side])
						assert_eq(hit, Vector3.INF, "%s, %d: lantern %s clear of the stall (touches %s)"
								% [label, count, lantern.name, hit])
						var reach := _reach_x(lantern, stall.root)
						assert_lt(reach, half_slot - 0.1, "%s, %d: %s inside its half of the slot (%.2f)"
								% [label, count, lantern.name, reach])
					var tally := _tally(stall, side)
					if tally:
						var at: Vector3 = _to_root(tally, stall.root).origin
						for p: Vector3 in points[side]:
							if p.distance_to(at) < LanternChain.TALLY_RADIUS:
								fail_test("%s, %d: the tally bead touches the stall at %s" % [label, count, p])
								break
				chain.basis = rest
	for need: String in StreetModels.STALL_ROOFS:
		# every roof, at every tier, stays above the hooks' hardware, where no lantern reaches
		var stall := _stall(StreetModels.PRODUCT_STALL, "tofu", need)
		stall.set_tier(3)
		for side in LanternChain.SIDES:
			var hook := (stall.root.find_child(["LanternHook_L", "LanternHook_R"][side]) as Node3D).position
			var roof := stall.root.find_child("Roof", true, false) as Node3D
			var low := INF
			for p in _points_near(roof, stall.root, hook):
				low = minf(low, p.y)
			assert_gt(low, hook.y - LanternChain.CORD_END, "%s roof: above the %d hook's lanterns" % [need, side])


func test_the_unagi_fan_keeps_a_chain_off_its_hook():
	# its fan stands under the right hook: one lantern there, the rest on the left, then the bead
	var stall := _stall(StreetModels.STALL_MODELS["unagi"]["scene"], "tofu")
	_set_count(stall, 4)
	assert_eq(stall.lantern_layout["columns"], [[0, 2, 3], [1]], "the 4th hangs on the left")
	assert_false(stall.lantern_layout["tally"], "4 still shows exactly")
	for count in [5, 9]:
		_set_count(stall, count)
		assert_true(stall.lantern_layout["tally"], "%d: past what fits, the bead" % count)
		assert_eq(stall.shown_lanterns(), 4, "%d: as many as fit" % count)


# =============================================================================
# Geometry helpers (independent of LanternChain's numbers: they read the real meshes and nodes)
# =============================================================================

func _to_root(node: Node3D, root: Node3D) -> Transform3D:
	var xform := Transform3D.IDENTITY
	var n: Node = node
	while n != root and n is Node3D:
		xform = (n as Node3D).transform * xform
		n = n.get_parent()
	return xform


func _bounds(node: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi in node.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = _to_root(mi as Node3D, node) * (mi as MeshInstance3D).get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box


## A lantern model's radius per BAND of depth below its origin, from its own vertices.
func _profile(lantern: Node3D) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(ceili(1.0 / BAND) + 1)
	for mi in lantern.find_children("*", "MeshInstance3D", true, false):
		var xform := _to_root(mi as Node3D, lantern)
		var mesh := (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			for v: Vector3 in mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
				var p := xform * v
				var band := clampi(floori(-p.y / BAND), 0, out.size() - 1)
				out[band] = maxf(out[band], Vector2(p.x, p.z).length())
	return out


## Nodes whose meshes _points_near leaves out (the lantern chains themselves).
var _skip: Array = []


## Points sampled over a node's triangles within NEAR of a hook's axis and below the hook.
func _points_near(node: Node3D, root: Node3D, hook: Vector3) -> Array[Vector3]:
	var out: Array[Vector3] = []
	var meshes := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		meshes.append(node)
	for mi in meshes:
		if _skip.any(func(chain: Node) -> bool: return chain.is_ancestor_of(mi)):
			continue
		var xform := _to_root(mi as Node3D, root)
		var mesh := (mi as MeshInstance3D).mesh
		for s in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(s)
			var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var idx := PackedInt32Array()
			if arrays[Mesh.ARRAY_INDEX] != null:
				idx = arrays[Mesh.ARRAY_INDEX]
			if idx.is_empty():
				idx = PackedInt32Array(range(verts.size()))
			for t in range(0, idx.size() - 2, 3):
				var a := xform * verts[idx[t]]
				var b := xform * verts[idx[t + 1]]
				var c := xform * verts[idx[t + 2]]
				var lo := Vector3(minf(a.x, minf(b.x, c.x)), minf(a.y, minf(b.y, c.y)), minf(a.z, minf(b.z, c.z)))
				var hi := Vector3(maxf(a.x, maxf(b.x, c.x)), maxf(a.y, maxf(b.y, c.y)), maxf(a.z, maxf(b.z, c.z)))
				if lo.y > hook.y + 0.1 or hi.x < hook.x - NEAR or lo.x > hook.x + NEAR \
						or hi.z < hook.z - NEAR or lo.z > hook.z + NEAR:
					continue
				var steps := clampi(ceili(maxf(a.distance_to(b), maxf(b.distance_to(c), c.distance_to(a))) / STEP), 1, 120)
				for i in steps + 1:
					for j in steps + 1 - i:
						var p := a + (b - a) * (float(i) / steps) + (c - a) * (float(j) / steps)
						if p.y <= hook.y + 0.1 and Vector2(p.x - hook.x, p.z - hook.z).length() <= NEAR:
							out.append(p)
	return out


## The stall body's points near each hook (the body's own nodes, not its roof, markers or lanterns),
## leaving out the hook's own hardware: anything within CORD_END under the hook, which only the
## lantern's thin ring and cord pass.
func _body_points(stall: StreetStall) -> Array:
	_skip = [stall.lantern_chain(0), stall.lantern_chain(1)]
	var out: Array = []
	for hook_name in ["LanternHook_L", "LanternHook_R"]:
		var hook := (stall.root.find_child(hook_name) as Node3D).position
		var points: Array[Vector3] = []
		for child in stall.root.get_children():
			if child is Node3D and child.name != "Roof" and child.name != "Markers" and not child is Light3D:
				for p in _points_near(child as Node3D, stall.root, hook):
					if p.y < hook.y - LanternChain.CORD_END:
						points.append(p)
		out.append(points)
	return out


## The first stall point inside a lantern (by the lantern model's own measured profile, in its own
## frame, so its size and sway are the real node's), or INF.
var _profiles: Dictionary = {}


func _first_hit(lantern: Node3D, root: Node3D, points: Array[Vector3]) -> Vector3:
	var key := "fresh" if lantern.find_child("Lantern_Fresh", true, false) else "exotic"
	if not _profiles.has(key):
		_profiles[key] = _profile(lantern)
	var profile: PackedFloat32Array = _profiles[key]
	var to_local := _to_root(lantern, root).affine_inverse()
	for p in points:
		var q := to_local * p
		var band := floori(-q.y / BAND)
		if band < 0 or band >= profile.size():
			continue
		var r := maxf(profile[band], profile[maxi(band - 1, 0)])
		r = maxf(r, profile[mini(band + 1, profile.size() - 1)])
		if Vector2(q.x, q.z).length() < r:
			return p
	return Vector3.INF


## How far from the stall's centre line the lantern reaches sideways.
func _reach_x(lantern: Node3D, root: Node3D) -> float:
	var xform := _to_root(lantern, root)
	var reach := 0.0
	for mi in lantern.find_children("*", "MeshInstance3D", true, false):
		var b: AABB = (xform * _to_root(mi as Node3D, lantern)) * (mi as MeshInstance3D).get_aabb()
		reach = maxf(reach, maxf(absf(b.position.x), absf(b.end.x)))
	return reach
