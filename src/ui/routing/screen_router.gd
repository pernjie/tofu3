extends Node

## Every screen change goes through here (autoload `ScreenRouter`).
##
## go_to(screen, kind, swap) plays a ScreenTransition on ScreenTransitionOverlay: it covers
## the screen, calls `swap` (the actual scene change, owned by LevelFlowManager) at the
## midpoint, then uncovers the new screen. Hooks for other presenters (the 3D street) are the
## four signals; nothing here touches the 3D scene. Transitions are driven by progress, not
## tweens, so skipping (a click, ui_accept / ui_cancel, Space, Enter) jumps straight to the
## end: the swap still runs exactly once and nothing is left dangling.
##
## SettingsStore.skip_transitions makes every transition instant (signals still fire, in
## order, in the same call); SettingsStore.transition_speed divides the authored durations.
## `force_instant` does the same for tools (UI smoke) without touching the saved settings.
##
## Also owns the backdrop registry (create_backdrop / register_backdrop_provider) and the
## PauseGate (Esc pause menu on the Night and the Hub).
##
## Tests make their own router (preload this script, .new(), set `settings`, add_child) and
## drive it with advance(seconds); the autoload is never needed.

signal transition_started(kind: int, from_screen: StringName, to_screen: StringName)
signal transition_midpoint(kind: int, to_screen: StringName)
signal transition_finished(kind: int, to_screen: StringName)
signal screen_changed(screen_id: StringName)

const K = ScreenTransition.TransitionKind

const SCREEN_TITLE: StringName = &"title"
const SCREEN_HERO_SELECT: StringName = &"hero_select"
const SCREEN_HUB: StringName = &"hub"
const SCREEN_NIGHT: StringName = &"night"
const SCREEN_RUN_END: StringName = &"run_end"

## Settings source (SettingsStore or anything with skip_transitions / transition_speed);
## defaults to the SettingsStore autoload when left null.
var settings: Object = null
## Instant transitions regardless of settings (never saved). UI smoke / tests.
var force_instant: bool = false
## false: no PauseGate child (bare routers in tests).
var enable_pause_gate: bool = true

var current_screen: StringName = &""
var overlay: ScreenTransitionOverlay
var pause_gate: PauseGate = null
var backdrops: BackdropRegistry = BackdropRegistry.new()

var _active: bool = false
var _kind: int = K.NONE
var _from: StringName = &""
var _to: StringName = &""
var _swap: Callable = Callable()
var _swapped: bool = false
var _elapsed: float = 0.0
var _duration: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if settings == null:
		settings = get_node_or_null("/root/SettingsStore")
	overlay = ScreenTransitionOverlay.new()
	add_child(overlay)
	if enable_pause_gate:
		pause_gate = PauseGate.new()
		pause_gate.router = self
		add_child(pause_gate)
	set_process(false)


## Go to `to_screen` with a transition; `swap` changes the scene at the midpoint. A
## transition still running is finished first (its swap runs), so calls never overlap.
func go_to(to_screen: StringName, kind: int, swap: Callable = Callable()) -> void:
	if not ScreenTransition.is_valid(kind):
		push_error("ScreenRouter: unknown transition kind %d" % kind)
		kind = K.FADE
	if _active:
		skip()
	_active = true
	_kind = kind
	_from = current_screen
	_to = to_screen
	_swap = swap
	_swapped = false
	_elapsed = 0.0
	_duration = effective_duration(kind)
	transition_started.emit(_kind, _from, _to)
	if _duration <= 0.0:
		_complete()
		return
	overlay.begin(kind)
	set_process(true)


## Seconds `kind` takes right now (0 when transitions are skipped or forced instant).
func effective_duration(kind: int) -> float:
	if force_instant or kind == K.NONE:
		return 0.0
	if settings != null and bool(settings.get("skip_transitions")):
		return 0.0
	var speed := 1.0
	if settings != null and settings.get("transition_speed") != null:
		speed = maxf(float(settings.get("transition_speed")), 0.01)
	return ScreenTransition.duration(kind) / speed


func is_transitioning() -> bool:
	return _active


## Transition progress 0..1 (0 when idle).
func get_progress() -> float:
	return clampf(_elapsed / _duration, 0.0, 1.0) if _active and _duration > 0.0 else 0.0


func get_transition_kind() -> int:
	return _kind if _active else K.NONE


## Finish the running transition now: swap (if not yet) and uncover. No-op when idle.
func skip() -> void:
	if _active:
		_complete()


## Record the screen shown without a transition (the launch scene); emits screen_changed.
func set_current_screen(screen_id: StringName) -> void:
	if screen_id != current_screen:
		current_screen = screen_id
		screen_changed.emit(screen_id)


## Advance the running transition by `seconds` (the router's _process; tests call it directly).
func advance(seconds: float) -> void:
	if not _active:
		return
	_elapsed += seconds
	var p := get_progress()
	overlay.set_progress(p)
	if not _swapped and p >= ScreenTransition.SWAP_PROGRESS:
		_do_swap()
	if p >= 1.0:
		_finish()


func _process(delta: float) -> void:
	advance(delta)


func _input(event: InputEvent) -> void:
	if _active and is_skip_event(event):
		skip()
		get_viewport().set_input_as_handled()


static func is_skip_event(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return (event as InputEventMouseButton).pressed
	var key := event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return false
	if key.keycode in [KEY_SPACE, KEY_ENTER, KEY_KP_ENTER]:
		return true
	return event.is_action_pressed("ui_accept") or event.is_action_pressed("ui_cancel")


## Opens the pause menu (the corner gear, SystemMenuButton) when Esc could: true if it opened.
func open_pause_menu() -> bool:
	if pause_gate == null or not pause_gate.can_open():
		return false
	pause_gate.open()
	return true


# =============================================================================
# Backdrops
# =============================================================================

## factory: () -> ScreenBackdropProvider; every later create_backdrop() uses it.
func register_backdrop_provider(factory: Callable) -> void:
	backdrops.register_backdrop_provider(factory)


func clear_backdrop_provider() -> void:
	backdrops.clear_backdrop_provider()


## A new backdrop for a screen (PaintedStreetBackdrop unless a provider is registered).
func create_backdrop(mood: StringName, options: Dictionary = {}) -> ScreenBackdropProvider:
	return backdrops.create_backdrop(mood, options)


# =============================================================================
# Internals
# =============================================================================

func _complete() -> void:
	if not _swapped:
		_do_swap()
	_finish()


func _do_swap() -> void:
	_swapped = true
	var swap := _swap
	_swap = Callable()
	if swap.is_valid():
		swap.call()
	set_current_screen(_to)
	transition_midpoint.emit(_kind, _to)


func _finish() -> void:
	var kind := _kind
	var to := _to
	_active = false
	_elapsed = 0.0
	_duration = 0.0
	set_process(false)
	overlay.end()
	transition_finished.emit(kind, to)
