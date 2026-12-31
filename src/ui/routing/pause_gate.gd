class_name PauseGate
extends Node

## Opens the PauseOverlay on Esc (ui_cancel) during a Night or in the Hub, and pauses the
## tree while it is open. A child of ScreenRouter (it reads the router's current screen).
##
## Esc only pauses when nothing else wanted it: the gate listens in _unhandled_input, which
## the current scene sees first (a selected card, a preview overlay and the like consume it),
## and it also stays shut while any visible node in MODAL_GROUP is up (choice overlays,
## popups that don't handle Esc themselves), during a transition, or on Title, Hero Select
## and Run End. Abandon Run and Quit are requests: LevelFlowManager acts on them.

signal abandon_requested
signal quit_requested
signal pause_opened
signal pause_closed

## Add a modal overlay to this group and Esc won't open the pause menu over it.
const MODAL_GROUP: StringName = &"modal_overlay"
const PAUSABLE_SCREENS: Array[StringName] = [&"night", &"hub"]
const LAYER: int = 90

var router: Node = null
## false: open() doesn't pause the SceneTree (tests that keep GUT running).
var pause_tree: bool = true
var pause_overlay: PauseOverlay = null

var _layer: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_layer = CanvasLayer.new()
	_layer.name = "PauseLayer"
	_layer.layer = LAYER
	_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_layer)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") and not event.is_echo() and can_open():
		open()
		get_viewport().set_input_as_handled()


func is_open() -> bool:
	return pause_overlay != null


func can_open() -> bool:
	if is_open() or router == null:
		return false
	if router.is_transitioning():
		return false
	if not PAUSABLE_SCREENS.has(router.current_screen):
		return false
	return not is_modal_open()


func is_modal_open() -> bool:
	for node in get_tree().get_nodes_in_group(MODAL_GROUP):
		if node is CanvasItem and (node as CanvasItem).is_visible_in_tree():
			return true
	return false


func open() -> void:
	if is_open():
		return
	pause_overlay = PauseOverlay.new()
	pause_overlay.settings_store = router.settings as Node if router else null
	pause_overlay.resume_pressed.connect(close)
	pause_overlay.abandon_pressed.connect(_on_abandon)
	pause_overlay.quit_pressed.connect(_on_quit)
	_layer.add_child(pause_overlay)
	if pause_tree:
		get_tree().paused = true
	pause_opened.emit()


func close() -> void:
	if not is_open():
		return
	var overlay := pause_overlay
	pause_overlay = null
	overlay.queue_free()
	_layer.remove_child(overlay)
	if pause_tree:
		get_tree().paused = false
	pause_closed.emit()


func _on_abandon() -> void:
	close()
	abandon_requested.emit()


func _on_quit() -> void:
	close()
	quit_requested.emit()


func _exit_tree() -> void:
	if is_open() and pause_tree:
		get_tree().paused = false
