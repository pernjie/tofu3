extends Control
## Minimal top-right segmented toggle: "Hand Over Street" | "Card Anatomy Close-Up" (F6).
## Dark lacquer track with a bronze-gold active segment and a small "F6" key cap; emits
## mode_selected(id). The sandbox owns the state and calls set_mode() back.

signal mode_selected(id: String)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const MODES: Array[Array] = [["hand", "Hand Over Street"], ["anatomy", "Card Anatomy Close-Up"]]
const H: float = 30.0
const PAD_X: float = 14.0
const TEXT: int = 13
const KEY_W: float = 30.0
const MARGIN: float = 16.0

var mode: String = "hand"

var _segments: Array[Rect2] = []


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var w := KEY_W + 8.0 + 6.0
	for m: Array in MODES:
		w += Style.text_width("bold", m[1], TEXT) + PAD_X * 2.0
	set_anchors_preset(Control.PRESET_TOP_RIGHT)
	offset_left = -ceilf(w) - MARGIN
	offset_right = -MARGIN
	offset_top = MARGIN
	offset_bottom = MARGIN + H


func set_mode(value: String) -> void:
	mode = value
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		for i in _segments.size():
			if _segments[i].has_point(mb.position):
				mode_selected.emit(MODES[i][0])
				accept_event()
				return


func _draw() -> void:
	_segments.clear()
	var key := Rect2(0.0, 4.0, KEY_W, H - 8.0)
	Style.draw_cartouche(self, key, 3.0, Color(Style.SUMI, 0.85), Color(0.0, 0.0, 0.0, 0.6),
			Color(Style.BRONZE_GOLD, 0.6), 1.0, 0.8, 2.0)
	Style.draw_centered(self, "caps", "F6", key.get_center(), 10, Color(Style.CHAMPAGNE, 0.85))
	var track := Rect2(KEY_W + 8.0, 0.0, size.x - KEY_W - 8.0, H)
	Style.draw_cartouche(self, track, 5.0, Color(Style.TIP_FILL, 0.92), Style.SUMI, Color(Style.ANTIQUE_BRONZE, 0.9),
			1.4, 1.0, 2.4)
	var x := track.position.x + 3.0
	for m: Array in MODES:
		var w := Style.text_width("bold", m[1], TEXT) + PAD_X * 2.0
		var seg := Rect2(x, 3.0, w, H - 6.0)
		_segments.append(seg)
		var on: bool = m[0] == mode
		if on:
			Style.draw_cartouche(self, seg.grow(-1.0), 3.5, Style.BRONZE_GOLD, Color(0.35, 0.22, 0.08), Color(1, 0.95, 0.8, 0.5),
					1.0, 0.8, 2.0)
		Style.draw_centered(self, "bold", m[1], seg.get_center(), TEXT, Style.INK if on else Color(Style.CREAM, 0.8))
		x += w
