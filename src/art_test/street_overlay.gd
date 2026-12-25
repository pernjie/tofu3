extends Control
## Screen-framing guides for the street look-dev: the target-aspect preview mask and the
## HUD safe zones (top status bar, bottom max-width card hand, and the safe board window
## the Fit Safe Board camera frames into).
##
## frames() is the single definition of those rectangles; the sandbox converts its `safe`
## rect to NDC for the camera fit, so what is drawn is exactly what is fitted.

## HUD reference sizes at the 720 px reference height (scaled with the preview height).
const REF_H: float = 720.0
const TOP_BAR: float = 72.0
const HAND_H: float = 176.0
const HAND_MAX_W: float = 1040.0
const SIDE_PAD: float = 18.0
const ASPECTS: Dictionary = {"16:9": 16.0 / 9.0, "16:10": 16.0 / 10.0, "21:9": 21.0 / 9.0}
const MASK: Color = Color(0.027, 0.022, 0.066, 0.86)
const MASK_EDGE: Color = Color(1.0, 0.894, 0.745, 0.16)
const ZONE_FILL: Color = Color(0.99, 0.86, 0.66, 0.1)
const ZONE_EDGE: Color = Color(0.99, 0.86, 0.66, 0.6)
const SAFE_EDGE: Color = Color(0.5, 0.92, 0.8, 0.75)
const LABEL: Color = Color(0.99, 0.92, 0.8, 0.85)

var aspect_key: String = "16:9"
var show_zones: bool = false


## Rects in this control's (canvas) space for a view of `view_size`.
static func frames(view_size: Vector2, key: String) -> Dictionary:
	var ar: float = ASPECTS.get(key, ASPECTS["16:9"])
	var view_ar := view_size.x / maxf(view_size.y, 1.0)
	var preview := Rect2(Vector2.ZERO, view_size)
	if view_ar > ar * 1.004:
		var w := view_size.y * ar
		preview = Rect2(Vector2((view_size.x - w) * 0.5, 0.0), Vector2(w, view_size.y))
	elif view_ar < ar / 1.004:
		var h := view_size.x / ar
		preview = Rect2(Vector2(0.0, (view_size.y - h) * 0.5), Vector2(view_size.x, h))
	var k := preview.size.y / REF_H
	var top := Rect2(preview.position, Vector2(preview.size.x, TOP_BAR * k))
	var hand_w := minf(preview.size.x - 2.0 * SIDE_PAD * k, HAND_MAX_W * k)
	var hand := Rect2(Vector2(preview.position.x + (preview.size.x - hand_w) * 0.5, preview.end.y - HAND_H * k),
			Vector2(hand_w, HAND_H * k))
	var safe := Rect2(Vector2(preview.position.x + SIDE_PAD * k, top.end.y),
			Vector2(preview.size.x - 2.0 * SIDE_PAD * k, hand.position.y - top.end.y))
	return {"preview": preview, "top": top, "hand": hand, "safe": safe, "scale": k}


## The safe board window in NDC (x right, y up) for the camera fit.
static func safe_ndc(view_size: Vector2, key: String) -> Rect2:
	var s: Rect2 = frames(view_size, key)["safe"]
	var x0 := s.position.x / view_size.x * 2.0 - 1.0
	var x1 := s.end.x / view_size.x * 2.0 - 1.0
	var y_top := 1.0 - s.position.y / view_size.y * 2.0
	var y_bot := 1.0 - s.end.y / view_size.y * 2.0
	return Rect2(Vector2(x0, y_bot), Vector2(x1 - x0, y_top - y_bot))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func configure(key: String, zones: bool) -> void:
	aspect_key = key
	show_zones = zones
	queue_redraw()


func _draw() -> void:
	if size.x < 2.0 or size.y < 2.0:
		return
	var f := frames(size, aspect_key)
	var preview: Rect2 = f["preview"]
	if preview.size.x < size.x - 0.5:
		draw_rect(Rect2(Vector2.ZERO, Vector2(preview.position.x, size.y)), MASK)
		draw_rect(Rect2(Vector2(preview.end.x, 0.0), Vector2(size.x - preview.end.x, size.y)), MASK)
	if preview.size.y < size.y - 0.5:
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, preview.position.y)), MASK)
		draw_rect(Rect2(Vector2(0.0, preview.end.y), Vector2(size.x, size.y - preview.end.y)), MASK)
	if preview.size != size:
		draw_rect(preview, MASK_EDGE, false, 1.0)
	if not show_zones:
		return
	var k: float = f["scale"]
	var top: Rect2 = f["top"]
	var hand: Rect2 = f["hand"]
	var safe: Rect2 = f["safe"]
	draw_rect(top, ZONE_FILL)
	_dashed(Vector2(top.position.x, top.end.y), Vector2(top.end.x, top.end.y), ZONE_EDGE, 8.0 * k)
	draw_rect(Rect2(Vector2(preview.position.x, hand.position.y), Vector2(preview.size.x, hand.size.y)),
			Color(ZONE_FILL, 0.05))
	draw_rect(hand, ZONE_FILL)
	_dashed_rect(hand, ZONE_EDGE, 8.0 * k)
	_dashed_rect(safe.grow(-1.0), SAFE_EDGE, 6.0 * k)
	var font := get_theme_default_font()
	var fs := int(round(10.0 * k))
	draw_string(font, Vector2(top.end.x - 200.0 * k, top.end.y - 7.0 * k), "TOP HUD BAR",
			HORIZONTAL_ALIGNMENT_RIGHT, 190.0 * k, fs, LABEL)
	draw_string(font, Vector2(hand.position.x + 10.0 * k, hand.position.y + 15.0 * k),
			"CARD HAND · MAX WIDTH %d" % roundi(hand.size.x / k), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, LABEL)
	draw_string(font, Vector2(safe.position.x + 8.0 * k, safe.position.y + 15.0 * k), "SAFE BOARD",
			HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(SAFE_EDGE, 0.95))


func _dashed_rect(r: Rect2, c: Color, dash: float) -> void:
	_dashed(r.position, Vector2(r.end.x, r.position.y), c, dash)
	_dashed(Vector2(r.end.x, r.position.y), r.end, c, dash)
	_dashed(r.end, Vector2(r.position.x, r.end.y), c, dash)
	_dashed(Vector2(r.position.x, r.end.y), r.position, c, dash)


func _dashed(a: Vector2, b: Vector2, c: Color, dash: float) -> void:
	draw_dashed_line(a, b, c, maxf(1.0, dash * 0.16), dash, true)
