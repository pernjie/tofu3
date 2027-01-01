extends RefCounted
## Where guests stand inside a service stall that marks a standing area (a "GuestArea" empty in
## its model, with hw / hd / bow in its glTF extras): one shared rule for every stall, for any
## number of guests, so a stall never needs hand-placed spots and a rule-breaking crowd still
## fits.
##
## Guests stand in one line across the area, centred, at the area's centre depth:
##   a few guests  spread at the full spacing
##   more          closer together, then a little smaller, down to MIN_SCALE
##   past that     closer still, overlapping their neighbours
##
## bow curves the line: its ends come forward by `bow` at the area's sides (round a pot, say).
## Where neighbours overlap, each steps forward a little the further it is from the middle (hd is
## the most any guest steps forward), so the ones nearer the ends stand in front: every guest is
## covered on one side at most, the middle one's face shows between its neighbours, and no two
## overlapping guests stand at the same depth, so they never cut into each other.
## Stalls without an area keep the single centred row (Street3DView._stall_slot_world).

## Full-size spacing between neighbours (the centred row's); guests just touch at this spacing.
const PLACE_W: float = 0.66
## Smallest a crowded guest gets before the rule lets guests overlap instead.
const MIN_SCALE: float = 0.75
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


## The scale `count` guests get in `area`, and the spacing between neighbours.
static func fit(area: Dictionary, count: int) -> Dictionary:
	var n := maxi(count, 1)
	if n == 1:
		return {"scale": 1.0, "step": 0.0}
	var room := 2.0 * float(area["hw"]) / (n - 1)
	var s := clampf(room / PLACE_W, MIN_SCALE, 1.0)
	return {"scale": s, "step": minf(PLACE_W * s, room)}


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
