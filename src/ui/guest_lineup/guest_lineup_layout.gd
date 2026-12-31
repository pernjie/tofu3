class_name GuestLineupLayout
extends RefCounted

## Pure geometry of the guest lineup stage (no nodes): where each spirit stands along the dock,
## and where the one lineup camera sits to frame the whole row or one inspected guest.
##
## The camera is the street's "Fit Safe Board" solver (StreetCamera.fit, used read-only): a
## fixed pitch and a narrow lens, only the distance and look target change, so every guest's
## bounds land inside a safe NDC rectangle. The overview keeps the bottom of the view free for
## the 2D strips under the guests; the focus rectangle sits left of centre so the info panel can
## slide in on the right without covering the model.

const StreetCamera = preload("res://src/street3d/street_camera.gd")

## A narrow portrait lens and a slight look down onto the dock planks.
const FOV_DEG: float = 12.0
const PITCH_DEG: float = 9.0
## World gap between neighbours' bounds, and the extra room before a boss.
const GAP: float = 0.55
const BOSS_GAP: float = 0.45
## A boss stands this much larger than its street look (itself 1.3x a guest, StreetModels).
const BOSS_EMPHASIS: float = 1.22
## How far the inspected guest floats toward the camera, and how far the others make room.
const STEP_FORWARD: float = 0.8
const STEP_BACK: float = 0.5
## Hover lift (world units, scaled by the guest's size).
const HOVER_LIFT: float = 0.16
## Safe NDC rectangles (position = left / bottom, end = right / top).
## Overview: the whole row, above the strips and the hint (the bottom ~25% of the view).
const OVERVIEW_SAFE: Rect2 = Rect2(-0.9, -0.5, 1.8, 1.28)
## Focus: one guest, left of centre, clear of the info panel on the right.
const FOCUS_SAFE: Rect2 = Rect2(-0.88, -0.5, 0.86, 1.18)
## 0 = hug the safe rect's top, 1 = sit on its bottom (StreetCamera.fit anchor).
const ANCHOR_Y: float = 0.62
## The overview never frames less than this much dock (world units, centred), so a Night with
## one or two guest types still reads as a lineup on a set, not a close-up.
const OVERVIEW_MIN_SPAN: Vector2 = Vector2(6.4, 2.3)


## Centres of a row of guests with these widths (world units), left to right, centred on x = 0.
## extra_gaps[i] adds room before guest i (a boss); missing entries add nothing.
static func row_positions(widths: PackedFloat32Array, extra_gaps: PackedFloat32Array = PackedFloat32Array()) \
		-> PackedFloat32Array:
	var xs := PackedFloat32Array()
	var x := 0.0
	for i in widths.size():
		if i > 0:
			x += GAP + (extra_gaps[i] if i < extra_gaps.size() else 0.0)
		xs.append(x + widths[i] * 0.5)
		x += widths[i]
	var shift := x * 0.5
	for i in xs.size():
		xs[i] -= shift
	return xs


## The camera that frames every box in `bounds` (world AABBs) inside `safe` (NDC) at this
## aspect: {target: Vector3, dist: float}.
static func frame(bounds: Array[AABB], safe: Rect2, aspect: float) -> Dictionary:
	var points := PackedVector3Array()
	for box in bounds:
		for corner in 8:
			points.append(box.get_endpoint(corner))
	if points.is_empty():
		points.append(Vector3.ZERO)
	return StreetCamera.fit(points, safe, maxf(aspect, 0.1), PITCH_DEG, FOV_DEG, ANCHOR_Y)


## The overview's bounds: every guest's box, plus a centred minimum span of dock.
static func overview_bounds(bounds: Array[AABB]) -> Array[AABB]:
	var out: Array[AABB] = bounds.duplicate()
	out.append(AABB(Vector3(-OVERVIEW_MIN_SPAN.x * 0.5, 0.0, 0.0), Vector3(OVERVIEW_MIN_SPAN.x, OVERVIEW_MIN_SPAN.y, 0.0)))
	return out


## The camera position for a look target and distance (pitched down by PITCH_DEG, looking -Z).
static func eye(target: Vector3, dist: float) -> Vector3:
	var p := deg_to_rad(PITCH_DEG)
	return target + Vector3(0.0, sin(p), cos(p)) * dist


## A guest's resting turn toward a camera `dist` away on the row's axis (a lineup faces the
## viewer, the far ends turned in a touch).
static func rest_yaw(x: float, dist: float) -> float:
	return atan2(-x, maxf(dist, 1.0)) * 0.8
