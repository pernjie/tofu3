class_name ScreenTransition
extends RefCounted

## Transition kinds between screens, their authored durations and where the screen swaps.
##
## Every transition covers the screen up to SWAP_PROGRESS (the midpoint, when ScreenRouter
## swaps scenes) and uncovers it after. ScreenTransitionOverlay paints each kind in 2D on a
## high CanvasLayer; nothing here touches the 3D street.

enum TransitionKind {
	NONE,
	## Title -> Hero Select: glide through the market archway.
	TITLE_TO_HERO,
	## Hero Select -> the run's first screen: gong ripple, lanterns light one by one.
	HERO_TO_NIGHT,
	## Night -> Hub: Dawn wash rises, lantern glow fades, a noren cloth slides across.
	NIGHT_TO_HUB,
	## Hub -> Night: gong ripple, the sky darkens to night indigo, lanterns relight.
	HUB_TO_NIGHT,
	## -> Run End (loss / abandoned): lanterns gutter out under a sumi ink wash.
	TO_RUN_END_LOSS,
	## -> Run End (win): golden sunrise wash with fireworks.
	TO_RUN_END_WIN,
	## Plain sumi-ink crossfade (back to Title, restarting a run).
	FADE,
}

## Authored seconds at transition speed 1.0 (SettingsStore.transition_speed divides them).
const DURATIONS: Dictionary = {
	TransitionKind.NONE: 0.0,
	TransitionKind.TITLE_TO_HERO: 1.1,
	TransitionKind.HERO_TO_NIGHT: 1.3,
	TransitionKind.NIGHT_TO_HUB: 1.3,
	TransitionKind.HUB_TO_NIGHT: 1.2,
	TransitionKind.TO_RUN_END_LOSS: 1.3,
	TransitionKind.TO_RUN_END_WIN: 1.4,
	TransitionKind.FADE: 0.7,
}

## Progress (0..1) at which the screen is fully covered and the scene swaps.
const SWAP_PROGRESS: float = 0.5


static func duration(kind: int) -> float:
	return float(DURATIONS.get(kind, 0.0))


static func kind_name(kind: int) -> String:
	var key: Variant = TransitionKind.find_key(kind)
	return String(key) if key != null else "UNKNOWN"


static func is_valid(kind: int) -> bool:
	return DURATIONS.has(kind)
