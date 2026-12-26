extends RefCounted
## "Fit Safe Board" camera for the terraced street (docs/art-direction.md, "Screen sizes
## and aspect ratios" + "Reframe on lane unlock").
##
## The camera keeps the ~20 deg game pitch and a narrow vertical FOV; only its distance and
## look target change. fit() solves, in closed form, the smallest distance at which every
## gameplay point of the active lanes lands inside a safe NDC rectangle (the playable window
## between the floating Top HUD and the bottom card hand), i.e. max(dist_for_width,
## dist_for_height), then slides the target in the camera plane to sit the board in that
## window. Lane switches ease the camera smoothly; drag-orbit / scroll-zoom ride on top as
## offsets that Reset clears.

const PITCH_DEG: float = 20.0
const FOV_DEG: float = 20.0
## 0 = board hugs the Top HUD, 1 = board sits right on the card hand (Lane 1 lowest).
const ANCHOR_Y: float = 0.85
const MIN_DIST: float = 12.0
const EASE: float = 3.2

var goal_target: Vector3 = Vector3.ZERO
var goal_dist: float = 40.0
var target: Vector3 = Vector3.ZERO
var dist: float = 40.0
var azim: float = 0.0
var elev: float = 0.0
var zoom: float = 1.0
var goal_azim: float = 0.0
var goal_elev: float = 0.0
var goal_zoom: float = 1.0


## points: world points that must stay visible. safe: NDC rect (position = left/bottom,
## end = right/top). aspect = viewport width / height. Returns {target, dist}.
static func fit(points: PackedVector3Array, safe: Rect2, aspect: float, pitch_deg: float = PITCH_DEG,
		fov_deg: float = FOV_DEG, anchor_y: float = ANCHOR_Y) -> Dictionary:
	var p := deg_to_rad(pitch_deg)
	var r := Vector3.RIGHT
	var u := Vector3(0.0, cos(p), -sin(p))
	var f := Vector3(0.0, -sin(p), -cos(p))
	var centre := Vector3.ZERO
	for pt in points:
		centre += pt
	centre /= maxf(points.size(), 1)
	var ty := tan(deg_to_rad(fov_deg) * 0.5)
	var tx := ty * aspect
	var xl := safe.position.x
	var xr := safe.end.x
	var yb := safe.position.y
	var yt := safe.end.y
	# Per point (q = P - centre): view x = q.r - sx, y = q.u - sy, depth = q.f + d.
	# Fitting y into [yb, yt]*ty*depth needs max(y - yt*ty*a) - min(y - yb*ty*a) <= (yt - yb)*ty*d.
	var hy_max := -INF
	var hy_min := INF
	var wx_max := -INF
	var wx_min := INF
	var a_min := INF
	for pt in points:
		var q := pt - centre
		var a := q.dot(f)
		hy_max = maxf(hy_max, q.dot(u) - yt * ty * a)
		hy_min = minf(hy_min, q.dot(u) - yb * ty * a)
		wx_max = maxf(wx_max, q.dot(r) - xr * tx * a)
		wx_min = minf(wx_min, q.dot(r) - xl * tx * a)
		a_min = minf(a_min, a)
	var dist_h := (hy_max - hy_min) / ((yt - yb) * ty)
	var dist_w := (wx_max - wx_min) / ((xr - xl) * tx)
	var d := maxf(maxf(dist_h, dist_w), maxf(MIN_DIST, 1.0 - a_min))
	# Feasible target slides at that distance: centre horizontally, anchor vertically.
	var sy := lerpf(hy_max - yt * ty * d, hy_min - yb * ty * d, anchor_y)
	var sx := 0.5 * ((wx_max - xr * tx * d) + (wx_min - xl * tx * d))
	return {"target": centre + r * sx + u * sy, "dist": d, "dist_w": dist_w, "dist_h": dist_h}


func set_goal(fit_result: Dictionary) -> void:
	goal_target = fit_result["target"]
	goal_dist = fit_result["dist"]


func snap() -> void:
	target = goal_target
	dist = goal_dist
	azim = goal_azim
	elev = goal_elev
	zoom = goal_zoom


func reset_view() -> void:
	goal_azim = 0.0
	goal_elev = 0.0
	goal_zoom = 1.0


func orbit(dx: float, dy: float) -> void:
	goal_azim = clampf(goal_azim - dx * 0.005, -0.8, 0.8)
	goal_elev = clampf(goal_elev + dy * 0.004, deg_to_rad(-12.0), deg_to_rad(35.0))


func zoom_by(notch: float) -> void:
	goal_zoom = clampf(goal_zoom * exp(notch * 0.1), 0.35, 1.8)


func advance(dt: float) -> void:
	var k := 1.0 - exp(-dt * EASE)
	target = target.lerp(goal_target, k)
	dist = lerpf(dist, goal_dist, k)
	var ko := 1.0 - exp(-dt * 6.0)
	azim = lerpf(azim, goal_azim, ko)
	elev = lerpf(elev, goal_elev, ko)
	zoom = lerpf(zoom, goal_zoom, ko)


func apply(camera: Camera3D) -> void:
	var el := deg_to_rad(PITCH_DEG) + elev
	var eye := target + Vector3(sin(azim) * cos(el), sin(el), cos(azim) * cos(el)) * dist * zoom
	camera.fov = FOV_DEG
	# Nothing comes closer than ~4 units, even at zoom 0.35 with full orbit on a 32:9 1-lane
	# frame (sandbox); the live game stays >= ~11. near 2.0 gives 4x the depth precision of 0.5.
	camera.near = 2.0
	camera.far = 400.0
	camera.look_at_from_position(eye, target, Vector3.UP)
