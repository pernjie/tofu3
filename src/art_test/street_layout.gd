extends RefCounted
## Terraced-street geometry for the 3-lane look-dev (docs/art-direction.md, "Board layout").
##
## Lane metrics come from the street kit's glTF extras (tools/blender/edo_street_kit.py is
## the single source); the constants below are only the fallback. World space: Lane 1
## (index 0) terrace strip at y = 0 with its slot row on z = 0; every further lane steps up by
## `rise` and back by `setback`, so its curb lip overhangs the wall behind the lane below.
##
## Two-zone terrace per lane (lane-local z, back to front): retaining wall at `back` | raised
## terrace strip (stalls / pads) | step down at `walk_back` | walkway (y = `walk_y`, spirits on
## `walk_z`) | curb up to `front`.
##
## Guest route: one bottom-up ascending snake. Spirits land at the river dock under the entry
## archway (Lane 1, left), walk Lane 1 left -> right, climb the right stair to Lane 2, walk it
## right -> left, climb the left stair to Lane 3 and walk it left -> right. The moon-gate exit
## sits at the far end of the highest active lane.

const LANE_COUNT: int = 3
const DEFAULT_METRICS: Dictionary = {
	"slot_w": 4.3, "back": -2.3, "front": 2.6, "walk_z": 2.0, "walk_back": 1.4, "walk_y": -0.07, "curb_z": 2.44,
	"rise": 4.4, "setback": 4.65, "overhang": 0.25, "river_y": -1.55, "pad_hx": 1.74, "pad_hz": 1.22,
	"pad_cz": -0.06, "stair_w": 1.4, "stair_foot_z": 2.3, "route_gap": 1.25, "gate_z": 0.55,
}
## Half-width of the widest route piece (entry archway eaves / stair cheeks / moon gate).
const ROUTE_HALF_W: float = 1.2
## Fit Safe Board margin beyond the route pieces (was 0.75 beyond the old per-lane gates).
const FIT_PAD: float = 0.1
## Gameplay volume per slot (lane-local): the tallest T3 finial (tofu, 4.564 at z -0.22) and
## the eave corners, so the frame never moves when stalls change tier.
const STALL_TOP: float = 4.6
const STALL_TOP_Z: float = -0.22
const EAVE_Y: float = 3.6
const STALL_BACK: float = -1.75
const STALL_FRONT: float = 1.62
## Spirit glide height above the deck (top of a floating guest).
const SPIRIT_TOP: float = 1.6
## Market mix per lane (first slots_per_lane entries are used, wrapping past 8).
## kind: tofu / theatre / empty; tier 1..3; lanterns 0..2; stock full / half / empty.
const MARKET: Array = [
	[
		{"kind": "tofu", "tier": 1, "lanterns": 1, "stock": "full"},
		{"kind": "empty"},
		{"kind": "theatre", "tier": 2, "lanterns": 2, "stock": "full"},
		{"kind": "tofu", "tier": 2, "lanterns": 0, "stock": "half"},
		{"kind": "empty"},
		{"kind": "theatre", "tier": 1, "lanterns": 1, "stock": "empty"},
		{"kind": "tofu", "tier": 3, "lanterns": 2, "stock": "full"},
		{"kind": "empty"},
	],
	[
		{"kind": "theatre", "tier": 3, "lanterns": 1, "stock": "half"},
		{"kind": "tofu", "tier": 1, "lanterns": 0, "stock": "empty"},
		{"kind": "empty"},
		{"kind": "tofu", "tier": 2, "lanterns": 2, "stock": "full"},
		{"kind": "theatre", "tier": 1, "lanterns": 0, "stock": "full"},
		{"kind": "empty"},
		{"kind": "tofu", "tier": 1, "lanterns": 1, "stock": "half"},
		{"kind": "theatre", "tier": 2, "lanterns": 1, "stock": "full"},
	],
	[
		{"kind": "empty"},
		{"kind": "tofu", "tier": 2, "lanterns": 1, "stock": "full"},
		{"kind": "theatre", "tier": 2, "lanterns": 2, "stock": "half"},
		{"kind": "tofu", "tier": 3, "lanterns": 0, "stock": "half"},
		{"kind": "empty"},
		{"kind": "theatre", "tier": 3, "lanterns": 2, "stock": "full"},
		{"kind": "tofu", "tier": 1, "lanterns": 1, "stock": "full"},
		{"kind": "empty"},
	],
]

var slots_per_lane: int = 6
var slot_w: float
var back: float
var front: float
var walk_z: float
var walk_back: float
var walk_y: float
var curb_z: float
var rise: float
var setback: float
var overhang: float
var river_y: float
var pad_half: Vector2
var pad_cz: float
var stair_w: float
var stair_foot_z: float
var route_gap: float
var gate_z: float


func _init(slots: int, metrics: Dictionary) -> void:
	slots_per_lane = maxi(slots, 1)
	var m := DEFAULT_METRICS.duplicate()
	for key in metrics:
		if m.has(key):
			m[key] = float(metrics[key])
	slot_w = m["slot_w"]
	back = m["back"]
	front = m["front"]
	walk_z = m["walk_z"]
	walk_back = m["walk_back"]
	walk_y = m["walk_y"]
	curb_z = m["curb_z"]
	rise = m["rise"]
	setback = m["setback"]
	overhang = m["overhang"]
	river_y = m["river_y"]
	pad_half = Vector2(m["pad_hx"], m["pad_hz"])
	pad_cz = m["pad_cz"]
	stair_w = m["stair_w"]
	stair_foot_z = m["stair_foot_z"]
	route_gap = m["route_gap"]
	gate_z = m["gate_z"]


func lane_origin(lane: int) -> Vector3:
	return Vector3(0.0, lane * rise, -lane * setback)


func slot_x(slot: int) -> float:
	return (slot - (slots_per_lane - 1) * 0.5) * slot_w


func slot_origin(lane: int, slot: int) -> Vector3:
	return lane_origin(lane) + Vector3(slot_x(slot), 0.0, 0.0)


func board_half_w() -> float:
	return slots_per_lane * slot_w * 0.5


func market(lane: int, slot: int) -> Dictionary:
	var row: Array = MARKET[lane % MARKET.size()]
	return row[slot % row.size()]


## World z of the wall face behind `lane` (the mist line when lanes above it are locked).
func wall_z(lane: int) -> float:
	return lane_origin(lane).z + back


# ---------------------------------------------------------------- snake route

## Walking direction along `lane`: +1 = left -> right (Lanes 1 and 3), -1 = right -> left.
static func lane_dir(lane: int) -> int:
	return 1 if lane % 2 == 0 else -1


## Centre x of the route piece at one end of the board (side -1 = left, +1 = right).
func route_x(side: int) -> float:
	return side * (board_half_w() + route_gap)


## Entry archway origin (Lane 1, left end, on the lane's slot line; the dock runs toward +z).
func entry_origin() -> Vector3:
	return lane_origin(0) + Vector3(route_x(-1), 0.0, 0.0)


## Stair flight from `lower` up to `lower + 1`, at the far end of the lower lane's walk.
func stair_side(lower: int) -> int:
	return lane_dir(lower)


func stair_origin(lower: int) -> Vector3:
	return lane_origin(lower) + Vector3(route_x(stair_side(lower)), 0.0, 0.0)


## World height of the stair treads' nosing line at lane-local z of the lower lane.
func stair_y(lower: int, local_z: float) -> float:
	var top_z := front - setback
	var k := clampf((stair_foot_z - local_z) / (stair_foot_z - top_z), 0.0, 1.0)
	return lane_origin(lower).y + walk_y + (rise - walk_y) * k


## Moon-gate exit: far end of the highest active lane.
func exit_lane(active: int) -> int:
	return clampi(active, 1, LANE_COUNT) - 1


func exit_side(active: int) -> int:
	return lane_dir(exit_lane(active))


func exit_origin(active: int) -> Vector3:
	return lane_origin(exit_lane(active)) + Vector3(route_x(exit_side(active)), 0.0, gate_z)


## Corners of the gameplay volume of the first `active` lanes: every stall up to a T3 finial,
## the walkway with gliding spirits and the curb, between the route pieces at both ends
## (entry archway / stairs / moon gate). The Fit Safe Board camera frames exactly these points.
func fit_points(active: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var x1 := route_x(1) + ROUTE_HALF_W + FIT_PAD
	var x0 := -x1
	for lane in clampi(active, 1, LANE_COUNT):
		var o := lane_origin(lane)
		for x in [x0, x1]:
			pts.append(o + Vector3(x, STALL_TOP, STALL_TOP_Z))
			pts.append(o + Vector3(x, EAVE_Y, STALL_BACK))
			pts.append(o + Vector3(x, EAVE_Y, STALL_FRONT))
			pts.append(o + Vector3(x, SPIRIT_TOP + 0.4, front))
			pts.append(o + Vector3(x, -0.13, front + 0.04))
			pts.append(o + Vector3(x, -0.05, STALL_BACK))
	return pts


## Slot under a world ray: Vector2i(lane, slot), or (-1, -1). Lanes are tested top-down
## (the ray reaches the highest deck plane first); a hit only counts inside that lane's deck.
func pick_slot(origin: Vector3, dir: Vector3, active: int) -> Vector2i:
	if absf(dir.y) < 1e-5:
		return Vector2i(-1, -1)
	for lane in range(clampi(active, 1, LANE_COUNT) - 1, -1, -1):
		var o := lane_origin(lane)
		var k := (o.y - origin.y) / dir.y
		if k <= 0.0:
			continue
		var hit := origin + dir * k
		var lz := hit.z - o.z
		if lz < back or lz > front:
			continue
		if absf(lz - pad_cz) > pad_half.y:
			return Vector2i(-1, -1)
		var fs := hit.x / slot_w + (slots_per_lane - 1) * 0.5
		var slot := roundi(fs)
		if slot < 0 or slot >= slots_per_lane or absf(hit.x - slot_x(slot)) > pad_half.x:
			return Vector2i(-1, -1)
		return Vector2i(lane, slot)
	return Vector2i(-1, -1)
