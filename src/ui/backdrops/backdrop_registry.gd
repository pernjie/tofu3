class_name BackdropRegistry
extends RefCounted

## Makes the backdrop every menu screen sits on (ScreenRouter.create_backdrop delegates here).
##
## Defaults to PaintedStreetBackdrop. A future 3D street backdrop registers a factory once
## (`ScreenRouter.register_backdrop_provider(func() -> ScreenBackdropProvider: return ...)`)
## and every screen picks it up with no screen code changing. A factory that returns
## something other than a ScreenBackdropProvider is reported and the painted one is used.

var _factory: Callable = Callable()


## factory: () -> ScreenBackdropProvider. Replaces any earlier factory.
func register_backdrop_provider(factory: Callable) -> void:
	_factory = factory


func clear_backdrop_provider() -> void:
	_factory = Callable()


func has_custom_provider() -> bool:
	return _factory.is_valid()


## A new, un-parented backdrop already in `mood` (snapped, no ease-in). `options` sets any
## matching provider properties (e.g. {"show_archway": true, "archway_title": "Tofu"});
## keys the provider doesn't have are ignored, so screens can pass painted-only options.
func create_backdrop(mood: StringName, options: Dictionary = {}) -> ScreenBackdropProvider:
	var backdrop: ScreenBackdropProvider = null
	if _factory.is_valid():
		var made: Variant = _factory.call()
		if made is ScreenBackdropProvider:
			backdrop = made
		else:
			push_error("BackdropRegistry: provider factory returned %s, using the painted backdrop" % [made])
			if made is Node:
				(made as Node).free()
	if backdrop == null:
		backdrop = PaintedStreetBackdrop.new()
	for key: String in options:
		if key in backdrop:
			backdrop.set(key, options[key])
	backdrop.set_mood(mood if ScreenBackdropProvider.is_valid_mood(mood) else ScreenBackdropProvider.MOOD_DUSK)
	backdrop.snap()
	return backdrop
