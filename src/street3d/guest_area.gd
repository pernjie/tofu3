extends RefCounted
## Where guests stand inside a service stall that marks a standing area (a "GuestArea" empty in
## its model, with hw / hd / bow in its glTF extras): one shared rule for every stall, for any
## number of guests, so a stall never needs hand-placed spots and a rule-breaking crowd still
## fits.
##
## Guests stand in one line across the area, centred, at the area's centre depth. Inside a stall
## every guest is a little smaller than on the street, and smaller still the more guests are in,
## on one curve for every stall (size()): 90% alone, about 80% for 3, levelling off at 70%. They
## stand at the spacing for that size while the line has room, and past that closer still,
## overlapping their neighbours.
##
## bow curves the line: its ends come forward by `bow` at the area's sides (round a pot, say).
## Where neighbours overlap, each steps forward a little the further it is from the middle (hd is
## the most any guest steps forward), so the ones nearer the ends stand in front: every guest is
## covered on one side at most, the middle one's face shows between its neighbours, and no two
## overlapping guests stand at the same depth, so they never cut into each other.
## A service stall model without an area gets a plain line at its Anchor_Guest (from_anchor).

## Full-size spacing between neighbours; guests just touch at this spacing (times their size).
const PLACE_W: float = 0.66
## The size curve: SIZE_FLOOR + SIZE_SPAN * exp(-(count - 1) / SIZE_FALL). It drops fastest for the
## first few guests and levels off at SIZE_FLOOR, so a big crowd stays readable.
const SIZE_FLOOR: float = 0.7
const SIZE_SPAN: float = 0.2
const SIZE_FALL: float = 3.0
## How far a guest steps forward per place from the middle, for each unit of overlap.
const STEP_PER_OVERLAP: float = 0.8


## Reads a stall model's GuestArea (or {} when it has none): centre (local to the model), half
## width, how far forward crowded guests may step, and bow.
static func from_node(node: Node3D) -> Dictionary:
	if node == null:
		return {}
	var extras: Dictionary = node.get_meta("extras", {})
	return {
		"centre": node.position,
		"hw": float(extras.get("hw", 0.9)),
		"hd": float(extras.get("hd", 0.2)),
		"bow": float(extras.get("bow", 0.0)),
	}


## The line for a service stall model that marks no area: straight, across the stall, at its
## guest anchor.
static func from_anchor(p: Vector3) -> Dictionary:
	return {"centre": Vector3(0.0, p.y, p.z), "hw": 0.95, "hd": 0.16, "bow": 0.0}


## Every guest's size when `count` guests are in a stall (the same in every stall).
static func size(count: int) -> float:
	return SIZE_FLOOR + SIZE_SPAN * exp(-float(maxi(count, 1) - 1) / SIZE_FALL)


## The scale `count` guests get in `area`, and the spacing between neighbours: the spacing for
## their size, or closer when the line has no more room.
static func fit(area: Dictionary, count: int) -> Dictionary:
	var n := maxi(count, 1)
	var s := size(n)
	if n == 1:
		return {"scale": s, "step": 0.0}
	return {"scale": s, "step": minf(PLACE_W * s, 2.0 * float(area["hw"]) / (n - 1))}


## Guest `index` of `count`: its place (local to the model, like the area's centre) and scale.
static func place(area: Dictionary, index: int, count: int) -> Dictionary:
	var n := maxi(count, 1)
	var i := clampi(index, 0, n - 1)
	var f := fit(area, n)
	var s: float = f["scale"]
	var step: float = f["step"]
	var hw := float(area["hw"])
	var centre: Vector3 = area["centre"]
	var mid := (n - 1) * 0.5
	var x := (i - mid) * step
	var z := centre.z
	if hw > 0.0:
		z += float(area["bow"]) * pow(x / hw, 2.0)
	var overlap := PLACE_W * s - step
	if overlap > 0.0 and n > 1:
		# places out from the middle; the left side half a place further, so the middle two of an
		# even crowd never share a depth
		var rank := absf(i - mid) + (0.5 if i < mid else 0.0)
		var top_rank := mid + 0.5
		var per_rank := minf(overlap * STEP_PER_OVERLAP, float(area["hd"]) / top_rank)
		z += rank * per_rank
	return {"pos": Vector3(centre.x + x, centre.y, z), "scale": s}
