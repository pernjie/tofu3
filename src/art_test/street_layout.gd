extends RefCounted
## Terraced-street geometry for the 3-lane look-dev (docs/art-direction.md, "Board layout").
##
## Lane metrics come from the street kit's glTF extras (tools/blender/edo_street_kit.py is
## the single source); the constants below are only the fallback. World space: Lane 1
## (index 0) deck at y = 0 with its slot row on z = 0; every further lane steps up by `rise`
## and back by `setback`, so a lane's curb sits on the cap of the wall behind the lane below.

const LANE_COUNT: int = 3
const DEFAULT_METRICS: Dictionary = {
	"slot_w": 4.5, "back": -1.75, "front": 2.85, "walk_z": 1.95, "rise": 5.7, "setback": 4.6,
	"river_y": -1.55, "pad_hx": 1.78, "pad_hz": 1.22, "pad_cz": -0.06,
}
## Gate posts sit this far beyond the outer slot edge.
const GATE_GAP: float = 0.95
## Gameplay volume per slot (lane-local): stall footprint up to a T3 crown + finial.
const STALL_TOP: float = 4.75
const STALL_BACK: float = -1.65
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
var rise: float
var setback: float
var river_y: float
var pad_half: Vector2
var pad_cz: float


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
	rise = m["rise"]
	setback = m["setback"]
	river_y = m["river_y"]
	pad_half = Vector2(m["pad_hx"], m["pad_hz"])
	pad_cz = m["pad_cz"]


func lane_origin(lane: int) -> Vector3:
	return Vector3(0.0, lane * rise, -lane * setback)


func slot_x(slot: int) -> float:
	return (slot - (slots_per_lane - 1) * 0.5) * slot_w


func slot_origin(lane: int, slot: int) -> Vector3:
	return lane_origin(lane) + Vector3(slot_x(slot), 0.0, 0.0)


func board_half_w() -> float:
	return slots_per_lane * slot_w * 0.5


func gate_x(entry: bool) -> float:
	return (board_half_w() + GATE_GAP) * (-1.0 if entry else 1.0)


func market(lane: int, slot: int) -> Dictionary:
	var row: Array = MARKET[lane % MARKET.size()]
	return row[slot % row.size()]


## World z of the wall face behind `lane` (the mist line when lanes above it are locked).
func wall_z(lane: int) -> float:
	return lane_origin(lane).z + back


## Corners of the gameplay volume of the first `active` lanes: every stall up to a T3 crown,
## the walkway with gliding spirits, the curb and both gates. The Fit Safe Board camera
## frames exactly these points.
func fit_points(active: int) -> PackedVector3Array:
	var pts := PackedVector3Array()
	var x0 := gate_x(true) - 0.75
	var x1 := gate_x(false) + 0.75
	for lane in clampi(active, 1, LANE_COUNT):
		var o := lane_origin(lane)
		for x in [x0, x1]:
			pts.append(o + Vector3(x, STALL_TOP, STALL_BACK))
			pts.append(o + Vector3(x, STALL_TOP, front - 1.4))
			pts.append(o + Vector3(x, SPIRIT_TOP + 0.4, front))
			pts.append(o + Vector3(x, -0.05, front + 0.15))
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
