extends RefCounted
## Where a stall's enhancement lanterns hang (docs/art-direction.md, "Enhancements: hanging eave
## lanterns"): which enhancement hangs on which side hook, how far down, at what size, and when
## the gold tally bead shows. Pure numbers, so it is tested without models; StreetStall builds it.
##
##   1-2   one chochin per side hook at full size: the first on the left, the second on the right
##   3-6   they keep filling left / right in turn, each new one hanging below the last on its
##         side, joined by a short cord: a small chain of chochin, at most COLUMN_MAX a side.
##         Every lantern on the stall shrinks a little with its longest chain (SCALES), so the
##         chains stay above the counter and clear of the guests in front
##   7+    both chains stay full, and the bottom lantern of each carries a gold tally bead (the
##         slot markers' gold bead, StallMarkers.gold_bead): "more than shown", never a lower
##         number that looks exact
##
## One layout for every stall, from the shared hooks down. A chain only holds as many lanterns as
## fit clear of whatever stands under its hook (near: how close the stall body comes to the chain's
## axis at each depth below the hook, which StreetStall reads from the body's own meshes), so a
## body that keeps something under a hook (the Unagi's fan) never clips: the rest hang on the other
## side, and past that the bead shows.
##
## Lantern i (in the order the stall gained its enhancements) keeps its emblem wherever it hangs
## (StreetStall.LANTERN_SCENES[i % size]).

const StallMarkers = preload("res://src/street3d/stall_markers.gd")

const SIDES: int = 2
## Lanterns a side's chain holds at most.
const COLUMN_MAX: int = 3
## The size of every lantern on the stall, by its longest chain (1, 2, 3 lanterns).
const SCALES: Array[float] = [1.0, 0.8, 0.6]
## The lantern model at full size (tools/blender/edo_stall_kit.py, LANTERN and tassel()), as depths
## below its hook: the ring and cord down to CORD_END, the capped paper (RADIUS at its widest, the
## raised emblem on its front included) down to PAPER_END, then the tassel (TASSEL_RADIUS) down to
## LENGTH. A chain's top lantern hangs its
## cap at CORD_END whatever its size (its ring still on the hook block), so a smaller lantern never
## rises into the eave beam; what is within CORD_END under a hook is the hook's own hardware.
const CORD_RADIUS: float = 0.04
const CORD_END: float = 0.17
const RADIUS: float = 0.265
const PAPER_END: float = 0.78
const TASSEL_RADIUS: float = 0.06
const LENGTH: float = 0.955
## Paper centre below the hook (the lantern's Anchor_Light, EdoMaterials.LANTERN_DROP).
const PAPER_CENTRE: float = 0.47
## Hook to the next lantern's hook down the chain: the lower one hangs from this one's bottom cap
## (its ring hidden in the cap), so this one's tassel is the short cord between them.
const PITCH: float = 0.75
## The tally bead sits where the bottom lantern's tassel meets its small gold bead, standing in
## for it, as big as a Stock gold bead, on its dark backing disc, just in front of the tassel.
const TALLY_AT: float = 0.811
const TALLY_RADIUS: float = StallMarkers.GOLD_R * StallMarkers.BACKING_SCALE
const TALLY_FORWARD: float = 0.06
## A lone lantern sways SWAY radians either way from its hook; a longer chain sways as one, by less,
## so its bottom swings no further than a lone lantern's (sway_angle). It keeps CLEARANCE from
## anything near it.
const SWAY: float = 0.035
const CLEARANCE: float = 0.03
## Depth bands of a clearance profile (`near`): entry i covers [i, i + 1) x BAND below the hook.
const BAND: float = 0.02


## The layout for `count` enhancements. near: one clearance profile per side (see fits()).
## Returns {columns: [[lantern index, ...] left, [...] right] (top first), scale, tally}.
static func layout(count: int, near: Array) -> Dictionary:
	var caps := _capacities(near, false)
	var tally := count > caps[0] + caps[1]
	if tally:
		caps = _capacities(near, true)
	var columns: Array = [[], []]
	for i in maxi(count, 0):
		var side := i % SIDES
		if (columns[side] as Array).size() >= caps[side]:
			side = 1 - side
			if (columns[side] as Array).size() >= caps[side]:
				break
		(columns[side] as Array).append(i)
	var longest := maxi((columns[0] as Array).size(), (columns[1] as Array).size())
	return {"columns": columns, "scale": SCALES[maxi(longest, 1) - 1], "tally": tally}


## How many lanterns the layout shows (the rest are what the tally bead stands for).
static func shown(spec: Dictionary) -> int:
	return (spec["columns"][0] as Array).size() + (spec["columns"][1] as Array).size()


## Hook to the k-th lantern's origin (its ring; k = 0 hangs on the hook), at `scale`.
static func lantern_drop(k: int, scale: float) -> float:
	return CORD_END * (1.0 - scale) + k * PITCH * scale


## Hook to the centre of the tally bead on a chain of n.
static func tally_drop(n: int, scale: float) -> float:
	return lantern_drop(n - 1, scale) + TALLY_AT * scale


## Hook to the chain's light: the middle of its paper, so one light stands for the whole chain.
static func light_drop(n: int, scale: float) -> float:
	return (lantern_drop(0, scale) + lantern_drop(n - 1, scale)) * 0.5 + PAPER_CENTRE * scale


## Hook to the lowest point of a chain of n at `scale`, its tally bead included.
static func chain_length(n: int, scale: float, tally: bool) -> float:
	if n <= 0:
		return 0.0
	var length := lantern_drop(n - 1, scale) + LENGTH * scale
	if tally:
		length = maxf(length, tally_drop(n, scale) + TALLY_RADIUS)
	return length


## How far a chain of n swings either way from its hook (radians): its bottom moves as far as a
## lone full-size lantern's does.
static func sway_angle(n: int, scale: float, tally: bool) -> float:
	return SWAY * LENGTH / maxf(chain_length(n, scale, tally), LENGTH)


## How far from its axis a chain of n reaches anywhere between depths `top` and `bottom` below
## its hook, at rest; -1 where it hangs nowhere in that span.
static func radius_between(top: float, bottom: float, n: int, scale: float, tally: bool) -> float:
	var r := -1.0
	for k in n:
		var hook := lantern_drop(k, scale)
		for piece: Array in [[0.0, CORD_END, CORD_RADIUS], [CORD_END, PAPER_END, RADIUS],
				[PAPER_END, LENGTH, TASSEL_RADIUS]]:
			if hook + piece[0] * scale < bottom and hook + piece[1] * scale > top:
				r = maxf(r, piece[2] * scale)
	if tally and n > 0:
		var at := tally_drop(n, scale)
		if at - TALLY_RADIUS < bottom and at + TALLY_RADIUS > top:
			r = maxf(r, TALLY_RADIUS)
	return r


## Whether a chain of n at `scale` (with its tally bead or not) hangs clear of everything in
## `near`: entry i is how close anything comes to the chain's axis (horizontally) between depths
## i x BAND and (i + 1) x BAND below the hook, INF where nothing does; past its end, the ground.
## Each band is checked against the chain CLEARANCE above and below it, swung out by its sway.
static func fits(n: int, scale: float, tally: bool, near: PackedFloat32Array) -> bool:
	if chain_length(n, scale, tally) + CLEARANCE > near.size() * BAND:
		return false
	var sway := sway_angle(n, scale, tally)
	for i in near.size():
		if near[i] == INF:
			continue
		var top := i * BAND
		var r := radius_between(top - CLEARANCE, top + BAND + CLEARANCE, n, scale, tally)
		if r >= 0.0 and near[i] < r + sway * (top + BAND) + CLEARANCE:
			return false
	return true


## How far from its axis the widest chain reaches at depth `depth` (lanterns at full size, sway
## and clearance included): StreetStall needs only what stands this close to read a profile.
static func max_reach(depth: float) -> float:
	return maxf(RADIUS, TALLY_RADIUS) + SWAY * depth + CLEARANCE


## The most lanterns each side's chain holds: the longest chain that fits at its own size and at
## every smaller one (the stall's longer chain on the other side may shrink it further).
static func _capacities(near: Array, tally: bool) -> Array[int]:
	var caps: Array[int] = []
	for side in SIDES:
		var n := COLUMN_MAX
		while n > 0 and not _fits_from(n, tally, near[side]):
			n -= 1
		caps.append(n)
	return caps


static func _fits_from(n: int, tally: bool, near: PackedFloat32Array) -> bool:
	for i in range(n - 1, SCALES.size()):
		if not fits(n, SCALES[i], tally, near):
			return false
	return true
