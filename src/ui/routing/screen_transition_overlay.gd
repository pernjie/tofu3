class_name ScreenTransitionOverlay
extends CanvasLayer

## Full-screen 2D layer that paints screen transitions above everything (layer 100), so a
## transition never touches the 3D street or the screens under it. ScreenRouter drives it
## with begin() / set_progress() / end(); TransitionPainter paints each frame from
## (kind, progress) alone.
##
## While a transition shows, the canvas swallows mouse input so nothing underneath is clicked
## (ScreenRouter turns a click into a skip). set_preview_progress() shows any kind at any
## progress with no router involved, for deterministic mid-transition screenshots; call
## clear_preview() afterwards.

const LAYER: int = 100

var kind: int = ScreenTransition.TransitionKind.NONE
var progress: float = 0.0

var _canvas: Control
var _showing: bool = false


func _init() -> void:
	layer = LAYER
	name = "ScreenTransitionOverlay"
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Control.new()
	_canvas.name = "Canvas"
	_canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_canvas.draw.connect(_on_canvas_draw)
	add_child(_canvas)
	visible = false


func begin(transition_kind: int) -> void:
	kind = transition_kind
	progress = 0.0
	_show(true)


func set_progress(value: float) -> void:
	progress = clampf(value, 0.0, 1.0)
	_canvas.queue_redraw()


func end() -> void:
	kind = ScreenTransition.TransitionKind.NONE
	progress = 0.0
	_show(false)


## Shows `transition_kind` frozen at `value` (0..1) until clear_preview() or the next begin().
func set_preview_progress(transition_kind: int, value: float) -> void:
	kind = transition_kind
	progress = clampf(value, 0.0, 1.0)
	_show(transition_kind != ScreenTransition.TransitionKind.NONE)
	_canvas.queue_redraw()


func clear_preview() -> void:
	end()


func is_showing() -> bool:
	return _showing


## The control that receives the drawing (tests read its size / mouse filter).
func get_draw_canvas() -> Control:
	return _canvas


func _show(on: bool) -> void:
	_showing = on
	visible = on
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_canvas.queue_redraw()


func _on_canvas_draw() -> void:
	if _showing:
		TransitionPainter.paint(_canvas, kind, progress, _canvas.size)
