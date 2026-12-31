class_name HeroStationSlot
extends Control

## The Dawn Hub's Hero Station alcove: a wooden-framed niche with an empty display stand and a
## muted "Hero Station" label until a hero-specific station is mounted in it.
##
## Stations plug in without touching Hub code: register a scene once per hero
## (`HeroStationSlot.register_station(&"tamer", preload("res://.../tamer_station.tscn"))`),
## and the Hub's mount_station(hero_id) finds it. A scene passed to mount_station() directly
## wins over the registry. The scene's root must extend HeroStationBase; anything else is
## reported and the alcove stays empty. With no station the alcove is just scenery.

signal station_mounted(hero_id: StringName)
signal station_cleared

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const TIMBER: Color = Color("3b2419")
const TIMBER_LIGHT: Color = Color("6a4128")
const TIMBER_DARK: Color = Color("1f120d")
const NICHE_TOP: Color = Color(0.14, 0.1, 0.2, 0.9)
const NICHE_BOTTOM: Color = Color(0.24, 0.17, 0.24, 0.9)
const LABEL_INK: Color = Color(0.93, 0.87, 0.77, 0.55)
## Frame thickness and the arched lintel's rise, in px.
const FRAME: float = 12.0
const ARCH: float = 22.0
const NICHE_BANDS: int = 10

## Hero id (StringName) -> PackedScene of its station.
static var _registry: Dictionary = {}

var empty_label: Label
var _station: HeroStationBase = null
var _interior: Control


## Every later mount_station(hero_id) without a scene uses this one.
static func register_station(hero_id: StringName, station_scene: PackedScene) -> void:
	_registry[hero_id] = station_scene


static func unregister_station(hero_id: StringName) -> void:
	_registry.erase(hero_id)


static func get_registered_station(hero_id: StringName) -> PackedScene:
	return _registry.get(hero_id, null)


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interior = Control.new()
	_interior.name = "Interior"
	_interior.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interior.set_anchors_preset(Control.PRESET_FULL_RECT)
	_interior.offset_left = FRAME + 4.0
	_interior.offset_top = FRAME + ARCH + 4.0
	_interior.offset_right = -FRAME - 4.0
	_interior.offset_bottom = -FRAME - 4.0
	add_child(_interior)
	empty_label = OverlayTheme.make_label(String(TranslationServer.translate("UI_HUB_HERO_STATION")), "caps", 13,
			LABEL_INK)
	empty_label.name = "EmptyLabel"
	empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	empty_label.set_anchors_preset(Control.PRESET_FULL_RECT)
	empty_label.offset_bottom = -40.0
	empty_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_interior.add_child(empty_label)


## Mounts `hero_id`'s station (`station_scene`, else the registered one) and returns it, or
## clears the alcove and returns null when there is none. Replaces any mounted station.
func mount_station(hero_id: StringName, station_scene: PackedScene = null) -> HeroStationBase:
	clear_station()
	var scene := station_scene if station_scene else get_registered_station(hero_id)
	if scene == null:
		return null
	var made := scene.instantiate()
	if not made is HeroStationBase:
		push_error("HeroStationSlot: the station for '%s' must extend HeroStationBase" % hero_id)
		made.free()
		return null
	_station = made as HeroStationBase
	_station.name = "Station"
	_station.set_anchors_preset(Control.PRESET_FULL_RECT)
	_station.mount(hero_id)
	_interior.add_child(_station)
	empty_label.visible = false
	queue_redraw()
	station_mounted.emit(hero_id)
	return _station


## Frees the mounted station (if any) and shows the empty alcove again.
func clear_station() -> void:
	if _station == null:
		return
	var station := _station
	_station = null
	station.unmount()
	_interior.remove_child(station)
	station.queue_free()
	empty_label.visible = true
	queue_redraw()
	station_cleared.emit()


func get_station() -> HeroStationBase:
	return _station


func is_empty() -> bool:
	return _station == null


func _draw() -> void:
	if size.x < FRAME * 4.0 or size.y < FRAME * 4.0 + ARCH:
		return
	var w := size.x
	var h := size.y
	var shadow := _alcove_outline(Rect2(Vector2(4.0, 6.0), size))
	draw_colored_polygon(shadow, Color(0.0, 0.0, 0.0, 0.28))
	draw_colored_polygon(_alcove_outline(Rect2(Vector2.ZERO, size)), TIMBER)
	var niche := Rect2(Vector2(FRAME, FRAME), size - Vector2(FRAME, FRAME) * 2.0)
	var niche_pts := _alcove_outline(niche)
	draw_colored_polygon(niche_pts, NICHE_TOP)
	# Lantern-warmed floor of the niche: bands lighten toward the stand.
	for i in NICHE_BANDS:
		var t := float(i) / NICHE_BANDS
		var y := niche.position.y + ARCH + (niche.size.y - ARCH) * t
		var band := Rect2(niche.position.x, y, niche.size.x, (niche.size.y - ARCH) / NICHE_BANDS + 1.0)
		draw_rect(band, Color(NICHE_TOP.lerp(NICHE_BOTTOM, t), 0.6 * t))
	_outline(niche_pts, TIMBER_DARK, 2.0)
	_outline(_alcove_outline(Rect2(Vector2(1.5, 1.5), size - Vector2(3.0, 3.0))), TIMBER_LIGHT, 1.0)
	# Bronze cap on the lintel's crown.
	var cap := Rect2(w * 0.5 - 14.0, 1.0, 28.0, 7.0)
	Style.draw_cartouche(self, cap, 2.0, Style.CINNABAR, Style.SUMI, Color(Style.BRONZE_GOLD, 0.8), 1.0, 0.7, 1.4)
	if _station == null:
		_draw_empty_stand(w, h)


## The empty display stand: a low lacquered plinth on two feet, softly lit from above.
func _draw_empty_stand(w: float, h: float) -> void:
	var top := h - FRAME - 30.0
	var stand := Rect2(w * 0.24, top, w * 0.52, 9.0)
	var glow_c := Vector2(w * 0.5, top - 10.0)
	for i in 5:
		draw_circle(glow_c, 10.0 + i * 9.0, Color(1.0, 0.78, 0.5, 0.022), true, -1.0, true)
	draw_rect(Rect2(stand.position + Vector2(0.0, 18.0), Vector2(stand.size.x, 3.0)), Color(0.0, 0.0, 0.0, 0.25))
	for side: float in [0.0, 1.0]:
		draw_rect(Rect2(stand.position.x + 6.0 + side * (stand.size.x - 18.0), top + 9.0, 6.0, 11.0), TIMBER_DARK)
	draw_rect(stand, TIMBER_LIGHT)
	draw_line(stand.position, stand.position + Vector2(stand.size.x, 0.0), Color(1.0, 0.8, 0.55, 0.45), 1.0, true)
	draw_rect(stand, TIMBER_DARK, false, 1.0)


## A rect whose top edge rises into a gentle cusped arch (the alcove and its niche).
func _alcove_outline(rect: Rect2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var a := rect.position
	var b := rect.end
	pts.append(Vector2(a.x, b.y))
	pts.append(Vector2(a.x, a.y + ARCH))
	var steps := 18
	for i in steps + 1:
		var t := float(i) / steps
		var k := 2.0 * t - 1.0
		pts.append(Vector2(lerpf(a.x, b.x, t), a.y + ARCH * (1.0 - pow(1.0 - absf(k), 1.6) * 0.92) * 0.9))
	pts.append(Vector2(b.x, a.y + ARCH))
	pts.append(Vector2(b.x, b.y))
	return pts


func _outline(pts: PackedVector2Array, color: Color, width: float) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	draw_polyline(loop, color, width, true)
