extends Control
## Street feedback while a hand card is dragged (drawn under the hand, over the 3D street).
##
## Stall and Relic cards: every empty pad on the active lanes glows as a valid slot (projected
## through the street camera, so it hugs the terrace in perspective) and the pad under the
## cursor brightens. Stall cards also pulse a "Merge → Tier N" cartouche over each matching
## stall on the street (same 3D kind, below T3); hovering one strengthens its ring.
## Spell cards show a "Release to cast" cartouche once they leave the hand zone.
## Uses only the street's public data: its Camera3D and a StreetLayout built from the same
## street-kit metrics, so the locked street scene stays untouched.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const HanafudaCards = preload("res://src/art_test/hanafuda_cards.gd")
const StreetLayout = preload("res://src/street3d/street_layout.gd")
const StreetMarket = preload("res://src/art_test/street_market.gd")
const VALID: Color = Color(0.99, 0.86, 0.6)
const VALID_HOT: Color = Color(1.0, 0.93, 0.72)
const MERGE: Color = Color(1.0, 0.74, 0.3)
const PAD_Y: float = 0.04
const STALL_LABEL_Y: float = 5.2
const FLASH_TIME: float = 0.7

var camera: Camera3D
var layout: StreetLayout
var lanes: int = 3
var hand_zone_top: float = 530.0

var _card: Dictionary = {}
var _mouse: Vector2 = Vector2.ZERO
var _hover: Vector2i = Vector2i(-1, -1)
var _t: float = 0.0
var _flash_key: Vector2i = Vector2i(-1, -1)
var _flash_t: float = -1.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func begin(card: Dictionary) -> void:
	_card = card
	queue_redraw()


## Updates the cursor; returns the street slot under it (or (-1, -1)).
func track(mouse: Vector2) -> Vector2i:
	_mouse = mouse
	_hover = Vector2i(-1, -1)
	if camera and layout and mouse.y < hand_zone_top:
		_hover = layout.pick_slot(camera.project_ray_origin(mouse), camera.project_ray_normal(mouse), lanes)
	queue_redraw()
	return _hover


## Ends the drag; returns true (and flashes the slot) when it was dropped on a valid target.
func finish() -> bool:
	var ok := _hover.x >= 0 and (_is_valid_pad(_hover) or _is_merge_target(_hover))
	if ok:
		_flash_key = _hover
		_flash_t = 0.0
	_card = {}
	_hover = Vector2i(-1, -1)
	queue_redraw()
	return ok


func is_empty_pad(key: Vector2i) -> bool:
	return key.x >= 0 and layout != null and _is_valid_pad(key)


## Freezes the pulse phase (deterministic captures).
func set_time(time: float) -> void:
	_t = time
	queue_redraw()


func _process(delta: float) -> void:
	if not _card.is_empty() or _flash_t >= 0.0:
		_t += delta
		if _flash_t >= 0.0:
			_flash_t += delta
			if _flash_t > FLASH_TIME:
				_flash_t = -1.0
		queue_redraw()


func _draw() -> void:
	if camera == null or layout == null:
		return
	if _flash_t >= 0.0:
		var k := _flash_t / FLASH_TIME
		_draw_pad(_flash_key, Color(VALID_HOT, (1.0 - k) * 0.5), Color(VALID_HOT, 1.0 - k), 2.5)
	if _card.is_empty():
		return
	var kind: String = _card.get("kind", "")
	if kind == "spell":
		if _mouse.y < hand_zone_top:
			_draw_chip("Release to cast", _mouse + Vector2(0.0, -64.0), 1.0)
		return
	var pulse := 0.5 + 0.5 * sin(_t * 4.2)
	for lane in lanes:
		for slot in layout.slots_per_lane:
			var key := Vector2i(lane, slot)
			if _is_valid_pad(key):
				var hot := key == _hover
				var fill := Color(VALID_HOT if hot else VALID, (0.26 if hot else 0.07 + 0.05 * pulse))
				var edge := Color(VALID_HOT if hot else VALID, 0.95 if hot else 0.55 + 0.2 * pulse)
				_draw_pad(key, fill, edge, 2.2 if hot else 1.4)
			elif _is_merge_target(key):
				_draw_merge(key, pulse, key == _hover)


func _is_valid_pad(key: Vector2i) -> bool:
	if key.x < 0 or key.x >= lanes or key.y < 0 or key.y >= layout.slots_per_lane:
		return false
	return StreetMarket.cell(key.x, key.y)["kind"] == "empty"


func _is_merge_target(key: Vector2i) -> bool:
	if _card.is_empty() or not HanafudaCards.is_stall(_card) or key.x < 0 or key.x >= lanes:
		return false
	var spec: Dictionary = StreetMarket.cell(key.x, key.y)
	return spec["kind"] == _card.get("street", "-") and int(spec.get("tier", 1)) < 3


func _pad_quad(key: Vector2i) -> PackedVector2Array:
	var o := layout.slot_origin(key.x, key.y)
	var cz := o.z + layout.pad_cz
	var hx := layout.pad_half.x
	var hz := layout.pad_half.y
	var pts := PackedVector2Array()
	for corner: Vector2 in [Vector2(-hx, -hz), Vector2(hx, -hz), Vector2(hx, hz), Vector2(-hx, hz)]:
		var world := Vector3(o.x + corner.x, o.y + PAD_Y, cz + corner.y)
		if camera.is_position_behind(world):
			return PackedVector2Array()
		pts.append(camera.unproject_position(world))
	return pts


func _draw_pad(key: Vector2i, fill: Color, edge: Color, width: float) -> void:
	var quad := _pad_quad(key)
	if quad.is_empty():
		return
	draw_colored_polygon(quad, fill)
	var loop := quad.duplicate()
	loop.append(quad[0])
	draw_polyline(loop, edge, width, true)
	# corner brackets: the hanafuda plate language, scaled to the projected pad
	for i in 4:
		var c := quad[i]
		var a := (quad[(i + 1) % 4] - c) * 0.16
		var b := (quad[(i + 3) % 4] - c) * 0.16
		draw_polyline(PackedVector2Array([c + a, c, c + b]), Color(edge, minf(edge.a + 0.2, 1.0)), width + 1.0, true)


func _draw_merge(key: Vector2i, pulse: float, hot: bool) -> void:
	var o := layout.slot_origin(key.x, key.y)
	var base := camera.unproject_position(o + Vector3(0.0, PAD_Y, layout.pad_cz))
	var quad := _pad_quad(key)
	if quad.is_empty():
		return
	var rx := absf(quad[1].x - quad[0].x) * 0.55
	var ry := absf(quad[3].y - quad[0].y) * 0.6
	var strength := (0.8 if hot else 0.45) + 0.35 * pulse
	draw_set_transform(base, 0.0, Vector2(1.0, ry / maxf(rx, 1.0)))
	for i in 3:
		var r := rx * (1.0 + 0.06 * i + 0.08 * pulse)
		draw_circle(Vector2.ZERO, r, Color(MERGE, strength * (0.9 - i * 0.3)), false, 2.4 - i * 0.6, true)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var label := camera.unproject_position(o + Vector3(0.0, STALL_LABEL_Y, 0.0))
	var tier: int = int(StreetMarket.cell(key.x, key.y).get("tier", 1))
	_draw_chip("Merge → Tier %d" % (tier + 1), label, strength if hot else 0.75 + 0.25 * pulse)


func _draw_chip(text: String, center: Vector2, alpha: float) -> void:
	var w := Style.text_width("bold", text, 13) + 24.0
	var r := Rect2(center - Vector2(w * 0.5, 12.0), Vector2(w, 24.0))
	var a := clampf(alpha, 0.0, 1.0)
	draw_colored_polygon(Style.chamfer_points(Rect2(r.position + Vector2(0.0, 2.0), r.size), 4.0), Color(0, 0, 0, 0.3 * a))
	Style.draw_cartouche(self, r, 4.0, Color(Style.TIP_FILL, 0.96 * a), Color(Style.SUMI, a), Color(Style.BRONZE_GOLD, a),
			1.4, 1.0, 2.6)
	Style.draw_centered(self, "bold", text, r.get_center(), 13, Color(Style.CHAMPAGNE, a))
