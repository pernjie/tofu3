@abstract
class_name ScreenBackdropProvider
extends Control

## Full-screen backdrop behind a menu screen (Title, Hero Select, Hub, Run End).
##
## Screens never build a backdrop directly: they ask ScreenRouter.create_backdrop(mood) and
## only talk to this interface, so the flat PaintedStreetBackdrop can later be swapped for the
## real 3D dawn / dusk street (ScreenRouter.register_backdrop_provider) without touching any
## screen. A provider fills its rect, ignores the mouse and draws nothing interactive.
##
## Moods:
##   MOOD_DUSK          Title / Hero Select: indigo-plum twilight, warm windows, lit lanterns
##   MOOD_DAWN          Between-Night Hub: lavender-to-peach dawn, morning mist, unlit lanterns
##   MOOD_RUN_END_WIN   golden-amber sunrise over indigo hills, festive glow, embers
##   MOOD_RUN_END_LOSS  dim desaturated slate / indigo under a sumi-ink vignette

signal mood_changed(mood: StringName)

const MOOD_DUSK: StringName = &"dusk"
const MOOD_DAWN: StringName = &"dawn"
const MOOD_RUN_END_WIN: StringName = &"run_end_win"
const MOOD_RUN_END_LOSS: StringName = &"run_end_loss"
const MOODS: Array[StringName] = [MOOD_DUSK, MOOD_DAWN, MOOD_RUN_END_WIN, MOOD_RUN_END_LOSS]


func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


static func is_valid_mood(mood: StringName) -> bool:
	return MOODS.has(mood)


## Switch to `mood` (a provider may ease into it); emits mood_changed.
@abstract func set_mood(mood: StringName) -> void


@abstract func get_mood() -> StringName


## Optional: a brief swell of the lantern glow (e.g. on a gong strike), 0..1.
func pulse_lanterns(_intensity: float) -> void:
	pass


## Optional: jump every eased / animated value to a fixed state (deterministic screenshots).
func snap() -> void:
	pass
