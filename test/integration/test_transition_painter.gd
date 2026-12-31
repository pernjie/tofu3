extends GutTest

## TransitionPainter geometry: every polygon a transition draws must triangulate, at every
## progress and screen size (the RenderingServer drops a polygon it can't triangulate with
## "Invalid polygon data, triangulation failed", an engine error GUT counts as a failure).

const K = ScreenTransition.TransitionKind
const SIZES: Array[Vector2] = [Vector2(640, 360), Vector2(1280, 720), Vector2(1920, 1080),
		Vector2(3840, 2160), Vector2(1080, 1920)]
## Progress steps per kind. Fine enough that each transition's first frames (where its
## pieces are smallest: a barely risen wash, a barely open iris) get many samples.
const PROGRESS_STEPS: int = 800

var _canvas: Control
var _kind: int = K.NONE
var _painted: int = 0


func before_each() -> void:
	_painted = 0
	_canvas = Control.new()
	_canvas.size = Vector2(1280, 720)
	_canvas.draw.connect(_paint_sweep)
	add_child_autofree(_canvas)


## Paints `_kind` at every progress step and size into one draw of the canvas.
func _paint_sweep() -> void:
	for size: Vector2 in SIZES:
		for i in PROGRESS_STEPS + 1:
			TransitionPainter.paint(_canvas, _kind, float(i) / float(PROGRESS_STEPS), size)
			_painted += 1


func test_every_kind_paints_valid_polygons_through_its_progress() -> void:
	for kind: int in K.values():
		_kind = kind
		_canvas.queue_redraw()
		await wait_process_frames(2)
	assert_eq(_painted, K.size() * SIZES.size() * (PROGRESS_STEPS + 1), "every kind was painted")
	assert_engine_error_count(0, "no polygon failed to triangulate")


func test_dawn_wash_outline_triangulates_from_a_sliver_to_the_full_screen() -> void:
	for size: Vector2 in SIZES:
		var failed: Array[float] = []
		# Dense near 0, where the wash is thinner than its own wave.
		for i in 2001:
			var amount := pow(float(i) / 2000.0, 2.0)
			if amount <= 0.001:
				continue
			var outline := TransitionPainter.dawn_wash_outline(size, amount)
			if Geometry2D.triangulate_polygon(outline).is_empty():
				failed.append(amount)
		assert_eq(failed, [] as Array[float], "the wash outline at %s triangulates at every amount" % size)


func test_dawn_wash_base_sits_below_every_trough() -> void:
	for size: Vector2 in SIZES:
		var outline := TransitionPainter.dawn_wash_outline(size, 0.002)
		var base_y := outline[outline.size() - 1].y
		assert_gte(base_y, size.y, "the base is at or below the screen's bottom edge")
		for i in outline.size() - 2:
			assert_lt(outline[i].y, base_y, "wave point %d stays above the base" % i)
