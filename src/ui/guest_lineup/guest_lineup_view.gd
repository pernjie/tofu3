class_name GuestLineupView
extends Control

## A reusable 3D guest lineup: the guests of a list of GuestLineupEntry as their real spirits on a
## misty river dock (GuestLineupStage, one SubViewport, one camera), with a 2D strip under each
## (GuestLineupStrip: need pips, Coins, "×N", Boss seal), a name tag over the hovered guest, and a
## sliding GuestInfoPanel. The Hub's Guests view shows a Night's bag with it; the Night HUD can
## reuse it for the next arrivals at the dock.
##
## Interaction
##   hover            the guest lifts a little and its name shows over its head
##   click a guest    the camera zooms in on it (left of centre) and the info panel slides in on
##                    the right; the guest turns to the camera and hops
##   while zoomed in  Left / Right (or A / D) and clicking another guest slide along the row
##                    (wrapping at the ends, GuestLineupData.step_index); Esc, the panel's × or
##                    a click on empty space zooms back out
## Esc is left to the host (HubGuestView backs out of a zoom first via zoom_out(), then closes),
## so this view never opens the pause menu.

signal selection_changed(index: int)

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const PANEL_MARGIN: float = 14.0
const PANEL_SLIDE: float = 40.0
const PANEL_TIME: float = 0.3
## Strips shrink (Control.scale) when the row is too tight for them, down to this.
const MIN_STRIP_SCALE: float = 0.62
## Gap between a guest's deck point and its strip, and between its head and its name tag.
const STRIP_DROP: float = 6.0
const NAME_RISE: float = 4.0
## Strips of the guests not being inspected fade to this.
const DIM_ALPHA: float = 0.3

## Selection wraps around the row ends (false: it stops at them).
var wrap_navigation: bool = true
var stage: GuestLineupStage
var info_panel: GuestInfoPanel
var hint_label: Label
var _overlay: Control
var _name_tag: GuestLineupNameTag
var _strips: Array[GuestLineupStrip] = []
var _entries: Array[GuestLineupEntry] = []
var _boss_night: int = 0
var _hovered: int = -1
var _selected: int = -1
var _panel_tween: Tween


func _init() -> void:
	name = "GuestLineupView"
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE
	stage = GuestLineupStage.new()
	stage.name = "Stage"
	stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(stage)
	_overlay = Control.new()
	_overlay.name = "Overlay"
	_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_overlay)
	_name_tag = GuestLineupNameTag.new()
	_name_tag.name = "NameTag"
	add_child(_name_tag)
	hint_label = OverlayTheme.make_label("", "bold", 15, Color(Style.CREAM, 0.82), true)
	hint_label.name = "Hint"
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_label.offset_bottom = -8.0
	hint_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(hint_label)
	info_panel = GuestInfoPanel.new()
	info_panel.visible = false
	info_panel.close_requested.connect(zoom_out)
	# wrapped text settles its height after a layout pass: keep the panel hugging its content
	info_panel.minimum_size_changed.connect(_fit_panel_height)
	add_child(info_panel)
	resized.connect(_place_panel)


func _ready() -> void:
	_update_hint()


# =============================================================================
# API
# =============================================================================

## Shows these entries (in order). `boss_night` (> 0) words a boss's info panel line. The same
## entries as on show only reset the view to the whole row (the stage and strips are kept).
func set_entries(entries: Array[GuestLineupEntry], boss_night: int = 0) -> void:
	var same := GuestLineupData.same_entries(entries, _entries) and _strips.size() == _entries.size()
	_boss_night = boss_night
	_selected = -1
	_hovered = -1
	info_panel.visible = false
	if same:
		stage.set_entries(_entries)
		_name_tag.visible = false
		_update_hint()
		return
	_entries = entries.duplicate()
	for strip in _strips:
		strip.get_parent().remove_child(strip)
		strip.free()
	_strips.clear()
	for entry in _entries:
		var strip := GuestLineupStrip.new()
		strip.name = "Strip_" + entry.get_id()
		strip.setup(entry)
		_overlay.add_child(strip)
		_strips.append(strip)
	stage.set_entries(_entries)
	_name_tag.visible = false
	_update_hint()


func get_entries() -> Array[GuestLineupEntry]:
	return _entries


## Builds and warms the 3D stage offscreen while this view is hidden (GuestLineupStage.prewarm),
## so its first show is quick.
func prewarm() -> void:
	stage.prewarm()


func get_strip(index: int) -> GuestLineupStrip:
	return _strips[index] if index >= 0 and index < _strips.size() else null


func get_name_tag() -> GuestLineupNameTag:
	return _name_tag


## Zooms in on guest `index` (or slides there if already zoomed in).
func select(index: int) -> void:
	if index < 0 or index >= _entries.size() or index == _selected:
		return
	_selected = index
	stage.focus(index)
	info_panel.show_entry(_entries[index], _boss_night)
	_slide_panel(true)
	_update_hint()
	selection_changed.emit(index)


## Moves the selection `delta` guests along the row (zoomed in only).
func step_selection(delta: int) -> void:
	if _selected < 0:
		return
	select(GuestLineupData.step_index(_selected, delta, _entries.size(), wrap_navigation))


## Back out to the whole row; the info panel slides away.
func zoom_out() -> void:
	if _selected < 0:
		return
	_selected = -1
	stage.unfocus()
	_slide_panel(false)
	_update_hint()
	selection_changed.emit(-1)


func is_zoomed() -> bool:
	return _selected >= 0


func get_selected() -> int:
	return _selected


func get_hovered() -> int:
	return _hovered


## Settles every camera move and eased pose now (captures and tests).
func settle() -> void:
	stage.settle()
	if _panel_tween and _panel_tween.is_valid():
		_panel_tween.custom_step(10.0)
		_panel_tween.kill()
	_update_overlay()


## Screen rect (global) of guest `index` (UI smoke clicks, tests).
func get_guest_global_rect(index: int) -> Rect2:
	var rect := stage.get_actor_screen_rect(index)
	rect.position += stage.get_global_rect().position
	return rect


# =============================================================================
# Input
# =============================================================================

func _gui_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion:
		_set_hovered(stage.pick(motion.position))
		return
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		var picked := stage.pick(mb.position)
		if picked >= 0:
			select(picked)
		else:
			zoom_out()


func _input(event: InputEvent) -> void:
	# Left / Right before GUI focus navigation sees them, while this view is zoomed in.
	if _selected < 0 or not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var delta := 0
	if event.is_action_pressed("ui_left") or _is_key(event, KEY_A):
		delta = -1
	elif event.is_action_pressed("ui_right") or _is_key(event, KEY_D):
		delta = 1
	if delta != 0:
		get_viewport().set_input_as_handled()
		step_selection(delta)


func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		_set_hovered(-1)


static func _is_key(event: InputEvent, keycode: Key) -> bool:
	var key := event as InputEventKey
	return key != null and key.keycode == keycode


func _set_hovered(index: int) -> void:
	if index == _hovered:
		return
	_hovered = index
	stage.set_hovered(index)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if index >= 0 else Control.CURSOR_ARROW


# =============================================================================
# Overlay
# =============================================================================

func _process(_delta: float) -> void:
	if is_visible_in_tree() and not _entries.is_empty():
		_update_overlay()


func _update_overlay() -> void:
	var crowd := _strip_scale()
	for i in _strips.size():
		var strip := _strips[i]
		strip.scale = Vector2(crowd, crowd)
		strip.place_at(stage.get_actor_foot(i) + Vector2(0.0, STRIP_DROP))
		strip.set_highlight(1.0 if i == _hovered or i == _selected else 0.0)
		var dim := 1.0 if _selected < 0 or i == _selected else lerpf(1.0, DIM_ALPHA, stage.focus_blend)
		strip.modulate.a = dim
	var named := _hovered if _hovered >= 0 else _selected
	if named >= 0:
		var entry := _entries[named]
		_name_tag.show_name(entry.get_display_name(), stage.get_actor_head(named) - Vector2(0.0, NAME_RISE),
				entry.is_boss)
	else:
		_name_tag.visible = false


## Scale for every strip: 1, or less when two neighbours' strips (each centred under its guest)
## would overlap.
func _strip_scale() -> float:
	if _strips.size() < 2 or stage.is_focused():
		return 1.0
	var scale_value := 1.0
	for i in range(1, _strips.size()):
		var spacing := stage.get_actor_foot(i).x - stage.get_actor_foot(i - 1).x
		var need := (_strips[i - 1].get_plaque_width() + _strips[i].get_plaque_width()) * 0.5 \
				+ GuestLineupStrip.BADGE_R + 6.0
		if need > 0.0:
			scale_value = minf(scale_value, spacing / need)
	return clampf(scale_value, MIN_STRIP_SCALE, 1.0)


func _update_hint() -> void:
	if hint_label == null:
		return
	hint_label.text = tr("UI_LINEUP_HINT_ZOOMED" if _selected >= 0 else "UI_LINEUP_HINT") \
			if not _entries.is_empty() else ""


# =============================================================================
# Info panel
# =============================================================================

func _panel_rest_x() -> float:
	return size.x - info_panel.size.x - PANEL_MARGIN


func _place_panel() -> void:
	_fit_panel_height()
	info_panel.position = Vector2(_panel_rest_x(), PANEL_MARGIN)


## The panel at its fixed width and its content's height (never taller than the view).
func _fit_panel_height() -> void:
	info_panel.size = Vector2(GuestInfoPanel.WIDTH, 0.0)
	info_panel.reset_size()
	info_panel.size.y = minf(info_panel.size.y, size.y - PANEL_MARGIN * 2.0)


func _slide_panel(show_panel: bool) -> void:
	if _panel_tween and _panel_tween.is_valid():
		_panel_tween.kill()
	if show_panel:
		_place_panel()
		if not info_panel.visible:
			info_panel.visible = true
			info_panel.modulate.a = 0.0
			info_panel.position.x = _panel_rest_x() + PANEL_SLIDE
	if not is_inside_tree():
		info_panel.visible = show_panel
		return
	_panel_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	var x := _panel_rest_x() if show_panel else _panel_rest_x() + PANEL_SLIDE
	_panel_tween.tween_property(info_panel, "position:x", x, PANEL_TIME)
	_panel_tween.tween_property(info_panel, "modulate:a", 1.0 if show_panel else 0.0, PANEL_TIME)
	if not show_panel:
		_panel_tween.chain().tween_callback(func() -> void: info_panel.visible = _selected >= 0)
