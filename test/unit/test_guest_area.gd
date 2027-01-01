# test/unit/test_guest_area.gd
extends GutTest

## GuestArea: the one shared rule that fits any number of guests into a service stall's marked
## standing area, in one curved line: spread for a few, then closer and smaller down to
## MIN_SCALE, then overlapping, the ones nearer the ends stepping in front. Every place stays
## inside the area.

const GuestArea = preload("res://src/street3d/guest_area.gd")

const AREA := {"centre": Vector3(0.0, 0.38, 0.0), "hw": 1.0, "hd": 0.2, "bow": 0.3}
const FLAT := {"centre": Vector3.ZERO, "hw": 1.0, "hd": 0.2, "bow": 0.0}


func _pos(area: Dictionary, i: int, n: int) -> Vector3:
	return GuestArea.place(area, i, n)["pos"]


## True if `p` is inside `area`: across its width, at its height, and between its centre line and
## the furthest a guest steps forward (hd, plus bow at the sides).
func _inside(area: Dictionary, p: Vector3) -> bool:
	var c: Vector3 = area["centre"]
	return absf(p.x - c.x) <= float(area["hw"]) + 0.001 and p.z >= c.z - 0.001 \
			and p.z <= c.z + float(area["hd"]) + float(area["bow"]) + 0.001 and is_equal_approx(p.y, c.y)


func test_a_few_guests_stand_spread_in_one_line_at_full_size():
	for n in [1, 2, 3]:
		for i in n:
			assert_eq(GuestArea.place(FLAT, i, n)["scale"], 1.0, "%d guests: full size" % n)
			assert_almost_eq(_pos(FLAT, i, n).z, 0.0, 0.001, "%d guests: all on the one line" % n)
		assert_almost_eq(_pos(FLAT, 0, n).x + _pos(FLAT, n - 1, n).x, 0.0, 0.001, "%d guests: centred" % n)
		if n > 1:
			assert_almost_eq(_pos(FLAT, 1, n).x - _pos(FLAT, 0, n).x, GuestArea.PLACE_W, 0.001,
					"%d guests: at the full spacing" % n)
	assert_almost_eq(_pos(AREA, 0, 1).x, 0.0, 0.001, "one guest stands in the middle")


func test_more_guests_squeeze_along_the_line_and_never_form_rows():
	for n in [4, 6, 9, 20]:
		var last := -INF
		for i in n:
			var x := _pos(AREA, i, n).x
			assert_gt(x, last, "%d guests: guest %d stands to the right of the one before" % [n, i])
			last = x
	assert_lt(GuestArea.fit(AREA, 6)["step"], GuestArea.fit(AREA, 3)["step"], "6 stand closer than 3")


func test_a_crowd_gets_smaller_but_never_below_the_minimum():
	var last := 1.0
	for n in range(1, 41):
		var s: float = GuestArea.fit(AREA, n)["scale"]
		assert_lte(s, last + 0.0001, "%d guests: no bigger than with fewer" % n)
		assert_gte(s, GuestArea.MIN_SCALE - 0.0001, "%d guests: not below the minimum" % n)
		last = s
	assert_almost_eq(last, GuestArea.MIN_SCALE, 0.001, "a big crowd is at the minimum and overlaps")


func test_overlapping_neighbours_never_share_a_depth_and_the_ends_stand_in_front():
	for n in [6, 7, 12, 40]:
		var f := GuestArea.fit(FLAT, n)
		assert_lt(f["step"], GuestArea.PLACE_W * float(f["scale"]), "%d guests overlap" % n)
		for i in n - 1:
			assert_ne(snappedf(_pos(FLAT, i, n).z, 0.0001), snappedf(_pos(FLAT, i + 1, n).z, 0.0001),
					"%d guests: guests %d and %d stand at different depths" % [n, i, i + 1])
		assert_gt(_pos(FLAT, 0, n).z, _pos(FLAT, n / 2, n).z, "%d guests: an end stands in front of the middle" % n)


func test_every_guest_of_any_crowd_stays_inside_the_area():
	for n in [1, 2, 3, 4, 6, 9, 12, 20, 40, 100]:
		for i in n:
			var p := _pos(AREA, i, n)
			assert_true(_inside(AREA, p), "%d guests: guest %d at %s is inside the area" % [n, i, p])


func test_bow_brings_the_line_ends_forward():
	assert_gt(_pos(AREA, 0, 3).z, _pos(AREA, 1, 3).z, "the ends of the line come forward round the middle")


func test_an_index_past_the_count_is_clamped():
	assert_eq(_pos(AREA, 9, 3), _pos(AREA, 2, 3))
	assert_eq(_pos(AREA, -1, 3), _pos(AREA, 0, 3))
