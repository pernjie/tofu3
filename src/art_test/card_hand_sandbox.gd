extends Node
## Tall Hanafuda cards & interactive hand look-dev (standalone; not part of the game flow).
##
## Layers the live 8-card fanned hand over the locked 3-lane terraced street
## (street_lanes_sandbox.tscn, embedded unmodified with its debug HUD hidden), with the
## tied-slip Deck on the bottom-left river and the bronze "End" gong (its default calm,
## plays-left look) on the bottom-right.
## A top-right toggle (or F6) switches to the "Card Anatomy Close-Up" studio view.
##
## Layers: street 3D + its guides (5) / drag overlay (15) / hand, deck, gong (20) /
## anatomy close-up (30) / mode toggle (40).
##
## CLI (after --):
##   --mode=hand|anatomy   start view (default hand)
##   --hover=N             pre-hover hand card N (hand) or preview card N (anatomy)
##   --drag=N              pre-drag hand card N onto its Merge target / first empty pad
##   --shot=PATH.png       settle, capture the 1280x720 viewport to PATH and quit
##                         (exit 0 ok, 1 blank / save failure)
##
##   xvfb-run -a -s "-screen 0 1280x720x24" godot --path . --rendering-method forward_plus \
##       --resolution 1280x720 \
##       res://src/art_test/card_hand_sandbox.tscn -- --mode=hand --hover=0 --shot=/tmp/hand.png

const StreetLayout = preload("res://src/street3d/street_layout.gd")
const StreetMarket = preload("res://src/art_test/street_market.gd")
const StreetKit = preload("res://src/street3d/street_kit.gd")
const HanafudaCards = preload("res://src/art_test/hanafuda_cards.gd")
const HanafudaHand = preload("res://src/ui/hanafuda/hanafuda_hand.gd")
const DeckStack = preload("res://src/ui/hanafuda/hanafuda_deck_stack.gd")
const Gong = preload("res://src/ui/hanafuda/hanafuda_gong.gd")
const DragOverlay = preload("res://src/art_test/hanafuda_drag_overlay.gd")
const Anatomy = preload("res://src/art_test/hanafuda_anatomy.gd")
const ModeToggle = preload("res://src/art_test/hanafuda_mode_toggle.gd")
const CAPTURE_SIZE: Vector2i = Vector2i(1280, 720)
const SETTLE_FRAMES: int = 10
const RESIZE_FRAMES: int = 8
## Frozen street clock for captures (matches tools/art_test/capture_street.gd).
const STREET_TIME: float = 6.3
const DRAG_PULSE_TIME: float = 0.37

var mode: String = "hand"

var _hand: HanafudaHand
var _overlay: DragOverlay
var _anatomy: Anatomy
var _toggle: ModeToggle
var _deck: DeckStack
var _gong: Gong
var _hand_layer: CanvasLayer
var _anatomy_layer: CanvasLayer
var _shot_path: String = ""
var _drag_index: int = -1

@onready var _street: Node3D = $Street


func _ready() -> void:
	# Same screen-size target as the street sandbox: crisp canvas items at native resolution,
	# wider screens reveal more street instead of letterboxing.
	var window := get_tree().root
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var street_hud := _street.get_node_or_null("HUD") as CanvasLayer
	if street_hud:
		street_hud.visible = false
	_build_layers()
	_apply_cli(OS.get_cmdline_user_args())
	set_mode(mode)
	if not _shot_path.is_empty():
		_capture.call_deferred()
	elif _drag_index >= 0:
		_start_drag.call_deferred(_drag_index)


func _unhandled_input(event: InputEvent) -> void:
	var key := event as InputEventKey
	if key and key.pressed and not key.echo and key.keycode == KEY_F6:
		set_mode("anatomy" if mode == "hand" else "hand")
		get_viewport().set_input_as_handled()


func _input(event: InputEvent) -> void:
	# a forced --hover lasts until the user moves the mouse (never during a capture)
	if event is InputEventMouseMotion and _shot_path.is_empty() and _hand and _hand.forced_hover != null:
		_hand.forced_hover = null


func set_mode(value: String) -> void:
	if value not in ["hand", "anatomy"]:
		return
	mode = value
	var hand_mode := mode == "hand"
	_anatomy_layer.visible = not hand_mode
	_hand_layer.visible = hand_mode
	_hand.active = hand_mode
	_street.visible = hand_mode
	_street.process_mode = Node.PROCESS_MODE_INHERIT if hand_mode else Node.PROCESS_MODE_DISABLED
	_toggle.set_mode(mode)


# ---------------------------------------------------------------- setup

func _build_layers() -> void:
	var drag_layer := _layer("DragLayer", 15)
	_overlay = DragOverlay.new()
	_overlay.name = "DragOverlay"
	_overlay.camera = _street.get_node("Camera3D") as Camera3D
	_overlay.layout = StreetLayout.new(_street.get("slots_per_lane"), StreetKit.read_metrics())
	_overlay.lanes = _street.get("lanes")
	drag_layer.add_child(_overlay)

	_hand_layer = _layer("HandLayer", 20)
	var root := Control.new()
	root.name = "HandRoot"
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hand_layer.add_child(root)
	_deck = DeckStack.new()
	_deck.name = "Deck"
	root.add_child(_deck)
	_anchor_bottom(_deck, Vector2(124.0, 150.0), 20.0, true)
	_gong = Gong.new()
	_gong.name = "Gong"
	root.add_child(_gong)
	_anchor_bottom(_gong, Vector2(172.0, 176.0), 14.0, false)
	_hand = HanafudaHand.new()
	_hand.name = "Hand"
	root.add_child(_hand)
	var entries: Array = []
	for i in HanafudaCards.HAND.size():
		var spec: Dictionary = HanafudaCards.HAND[i].duplicate()
		spec["tooltip"] = HanafudaCards.tooltip_rows(spec)
		entries.append({"id": i, "spec": spec})
	_hand.set_cards(entries)
	_hand.drag_started.connect(_on_drag_started)
	_hand.drag_moved.connect(_on_drag_moved)
	_hand.drag_released.connect(_on_drag_released)

	_anatomy_layer = _layer("AnatomyLayer", 30)
	_anatomy = Anatomy.new()
	_anatomy.name = "Anatomy"
	_anatomy_layer.add_child(_anatomy)

	var toggle_layer := _layer("ToggleLayer", 40)
	_toggle = ModeToggle.new()
	_toggle.name = "ModeToggle"
	toggle_layer.add_child(_toggle)
	_toggle.mode_selected.connect(set_mode)


func _layer(layer_name: String, index: int) -> CanvasLayer:
	var layer := CanvasLayer.new()
	layer.name = layer_name
	layer.layer = index
	add_child(layer)
	return layer


func _anchor_bottom(control: Control, control_size: Vector2, margin: float, left: bool) -> void:
	control.set_anchors_preset(Control.PRESET_BOTTOM_LEFT if left else Control.PRESET_BOTTOM_RIGHT)
	control.offset_left = margin if left else -margin - control_size.x
	control.offset_right = control.offset_left + control_size.x
	control.offset_bottom = -6.0
	control.offset_top = -6.0 - control_size.y


func _apply_cli(args: PackedStringArray) -> void:
	for arg in args:
		var parts := arg.trim_prefix("--").split("=", true, 1)
		if parts.size() != 2:
			continue
		match parts[0]:
			"mode":
				if parts[1] in ["hand", "anatomy"]:
					mode = parts[1]
			"hover":
				var index := clampi(parts[1].to_int(), 0, HanafudaCards.HAND.size() - 1)
				_hand.forced_hover = index
				_anatomy.select(index)
			"drag":
				_drag_index = clampi(parts[1].to_int(), 0, HanafudaCards.HAND.size() - 1)
			"shot":
				_shot_path = parts[1]


# ---------------------------------------------------------------- drag feedback

func _on_drag_started(index: int) -> void:
	_overlay.hand_zone_top = _hand.size.y - HanafudaHand.HAND_ZONE
	_overlay.begin(HanafudaCards.HAND[index])


func _on_drag_moved(index: int, at: Vector2) -> void:
	var key := _overlay.track(at)
	var card: Dictionary = HanafudaCards.HAND[index]
	if card.get("kind", "") != "spell" and _overlay.is_empty_pad(key):
		_street.call("set_hover", key.x, key.y)
	else:
		_street.call("set_hover", -1, -1)


func _on_drag_released(_index: int, _at: Vector2) -> void:
	_overlay.finish()
	_street.call("set_hover", -1, -1)


## Drags hand card `index` onto its first Merge target (matching stall) or first empty pad.
func _start_drag(index: int) -> void:
	var card: Dictionary = HanafudaCards.HAND[index]
	var layout: StreetLayout = _overlay.layout
	var target := Vector3.ZERO
	var found := false
	for lane in int(_street.get("lanes")):
		for slot in layout.slots_per_lane:
			var spec: Dictionary = StreetMarket.cell(lane, slot)
			var merge: bool = spec["kind"] == card.get("street", "-") and int(spec.get("tier", 1)) < 3
			if not found and (merge or (spec["kind"] == "empty" and not card.has("street"))):
				target = layout.slot_origin(lane, slot) + Vector3(0.0, 0.0, layout.pad_cz)
				found = true
	var at := _overlay.camera.unproject_position(target) + Vector2(0.0, -6.0)
	_hand.simulate_drag(index, at)
	_overlay.set_time(DRAG_PULSE_TIME)


# ---------------------------------------------------------------- capture

func _capture() -> void:
	var window := get_tree().root
	if window.size != CAPTURE_SIZE:
		window.size = CAPTURE_SIZE
		for i in RESIZE_FRAMES:
			await get_tree().process_frame
	await get_tree().process_frame
	if mode == "hand":
		_street.call("render_at", STREET_TIME)
	if _drag_index >= 0:
		_start_drag(_drag_index)
	_hand.snap()
	for i in SETTLE_FRAMES:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := _shot_path
	if path.begins_with("res://") or path.begins_with("user://"):
		path = ProjectSettings.globalize_path(path)
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var ok := image != null and not image.is_empty() and image.get_size() == CAPTURE_SIZE
	if not ok:
		printerr("[card_hand_sandbox] FAIL: captured %s, expected %s" % [image.get_size() if image else Vector2i.ZERO,
				CAPTURE_SIZE])
	elif image.save_png(path) != OK:
		printerr("[card_hand_sandbox] FAIL: cannot save " + path)
		ok = false
	else:
		print("[card_hand_sandbox] wrote %s (%s, %dx%d)" % [path, mode, image.get_width(), image.get_height()])
	get_tree().quit(0 if ok else 1)
