# test/unit/test_guest_area.gd
extends GutTest

## GuestArea: the one shared rule that fits any number of guests into a service stall's marked
## standing area, in one curved line, everyone a little smaller the more are in (one size curve,
## levelling off at 70%), spread while the line has room, then overlapping, the ones nearer the
## ends stepping in front. Every place stays inside the area.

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


func test_a_few_guests_stand_spread_in_one_line():
	for n in [1, 2, 3]:
		for i in n:
			assert_almost_eq(GuestArea.place(FLAT, i, n)["scale"], GuestArea.size(n), 0.0001,
					"%d guests: the curve's size" % n)
			assert_almost_eq(_pos(FLAT, i, n).z, 0.0, 0.001, "%d guests: all on the one line" % n)
		assert_almost_eq(_pos(FLAT, 0, n).x + _pos(FLAT, n - 1, n).x, 0.0, 0.001, "%d guests: centred" % n)
		if n > 1:
			assert_almost_eq(_pos(FLAT, 1, n).x - _pos(FLAT, 0, n).x, GuestArea.PLACE_W * GuestArea.size(n), 0.001,
					"%d guests: just touching at their size" % n)
	assert_almost_eq(_pos(AREA, 0, 1).x, 0.0, 0.001, "one guest stands in the middle")


func test_more_guests_squeeze_along_the_line_and_never_form_rows():
	for n in [4, 6, 9, 20]:
		var last := -INF
		for i in n:
			var x := _pos(AREA, i, n).x
			assert_gt(x, last, "%d guests: guest %d stands to the right of the one before" % [n, i])
			last = x
	assert_lt(GuestArea.fit(AREA, 6)["step"], GuestArea.fit(AREA, 3)["step"], "6 stand closer than 3")


func test_guests_shrink_on_one_curve_as_more_come_in():
	assert_almost_eq(GuestArea.size(1), 0.9, 0.001, "a lone guest is 90%")
	assert_almost_eq(GuestArea.size(3), 0.803, 0.001, "three are about 80%")
	assert_almost_eq(GuestArea.size(6), 0.737, 0.001, "six are about 74%")
	var last := 1.0
	var last_drop := INF
	for n in range(1, 41):
		var s: float = GuestArea.fit(AREA, n)["scale"]
		assert_lt(s, last, "%d guests: smaller than with fewer" % n)
		assert_gt(s, GuestArea.SIZE_FLOOR, "%d guests: never below the floor" % n)
		assert_lte(last - s, last_drop + 0.0001, "%d guests: it drops less with each guest" % n)
		if n > 1:
			last_drop = last - s
		last = s
	assert_almost_eq(last, GuestArea.SIZE_FLOOR, 0.001, "a big crowd levels off at the floor")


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
