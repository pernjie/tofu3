extends Node

## Player settings (autoload `SettingsStore`): volumes, fullscreen and screen transitions.
##
## Persists to `config_path` (user://settings.cfg) through ConfigFile, applies itself to the
## engine (audio bus volumes, window mode) and emits settings_changed(key, value) whenever a
## value changes. Presentation only: nothing here touches gameplay or a GameRng stream.
##
## Tests make their own store with a temporary path instead of the autoload:
##   var store := preload("res://src/systems/settings_store.gd").new()
##   store.config_path = "user://test_settings.cfg"
##   add_child(store)   # loads (defaults if the file is missing) and applies
##
## Volumes drive the audio buses in res://default_bus_layout.tres: Master, and Music and SFX
## (both sending to Master), so music and sound effects play on their own bus. Applying is
## safe everywhere: a bus that doesn't exist is skipped, and the window mode is left alone
## under the headless display.

signal settings_changed(key: StringName, value: Variant)

const DEFAULT_PATH: String = "user://settings.cfg"
const SECTION: String = "settings"

const MASTER_VOLUME: StringName = &"master_volume"
const MUSIC_VOLUME: StringName = &"music_volume"
const SFX_VOLUME: StringName = &"sfx_volume"
const FULLSCREEN: StringName = &"fullscreen"
const SKIP_TRANSITIONS: StringName = &"skip_transitions"
const TRANSITION_SPEED: StringName = &"transition_speed"

const SPEED_NORMAL: float = 1.0
const SPEED_FAST: float = 1.5
const MIN_SPEED: float = 0.25
const MAX_SPEED: float = 4.0

## Key -> default value; the type of each default is the setting's type.
const DEFAULTS: Dictionary = {
	MASTER_VOLUME: 1.0,
	MUSIC_VOLUME: 0.8,
	SFX_VOLUME: 1.0,
	FULLSCREEN: false,
	SKIP_TRANSITIONS: false,
	TRANSITION_SPEED: SPEED_NORMAL,
}

## Volume key -> audio bus name.
const VOLUME_BUSES: Dictionary = {
	MASTER_VOLUME: "Master",
	MUSIC_VOLUME: "Music",
	SFX_VOLUME: "SFX",
}

## Where settings live; set before the node enters the tree (or call load_settings()).
var config_path: String = DEFAULT_PATH
## false: set() changes and applies values but never writes the file (tools, previews).
var autosave: bool = true

var master_volume: float:
	get:
		return get_value(MASTER_VOLUME)
	set(value):
		set_value(MASTER_VOLUME, value)
var music_volume: float:
	get:
		return get_value(MUSIC_VOLUME)
	set(value):
		set_value(MUSIC_VOLUME, value)
var sfx_volume: float:
	get:
		return get_value(SFX_VOLUME)
	set(value):
		set_value(SFX_VOLUME, value)
var fullscreen: bool:
	get:
		return get_value(FULLSCREEN)
	set(value):
		set_value(FULLSCREEN, value)
var skip_transitions: bool:
	get:
		return get_value(SKIP_TRANSITIONS)
	set(value):
		set_value(SKIP_TRANSITIONS, value)
var transition_speed: float:
	get:
		return get_value(TRANSITION_SPEED)
	set(value):
		set_value(TRANSITION_SPEED, value)

var _values: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	load_settings()


## Reads config_path (missing or unreadable file = defaults) and applies every value.
func load_settings() -> void:
	_values = DEFAULTS.duplicate()
	var cfg := ConfigFile.new()
	if FileAccess.file_exists(config_path):
		var err := cfg.load(config_path)
		if err != OK:
			push_warning("SettingsStore: could not read %s (%s); using defaults" % [config_path, error_string(err)])
		else:
			for key: StringName in DEFAULTS:
				if cfg.has_section_key(SECTION, String(key)):
					_values[key] = _sanitize(key, cfg.get_value(SECTION, String(key)))
	apply_all()


func save_settings() -> bool:
	var cfg := ConfigFile.new()
	for key: StringName in DEFAULTS:
		cfg.set_value(SECTION, String(key), _values[key])
	var err := cfg.save(config_path)
	if err != OK:
		push_warning("SettingsStore: could not write %s (%s)" % [config_path, error_string(err)])
	return err == OK


func get_value(key: StringName) -> Variant:
	return _values.get(key, DEFAULTS.get(key))


## Sets, applies and (with autosave) persists one setting; emits settings_changed when the
## value actually changes. Unknown keys are rejected with an error.
func set_value(key: StringName, value: Variant) -> void:
	if not DEFAULTS.has(key):
		push_error("SettingsStore: unknown setting '%s'" % key)
		return
	var clean: Variant = _sanitize(key, value)
	if _values[key] == clean:
		return
	_values[key] = clean
	_apply(key)
	if autosave:
		save_settings()
	settings_changed.emit(key, clean)


func reset_to_defaults() -> void:
	for key: StringName in DEFAULTS:
		set_value(key, DEFAULTS[key])


## Seconds a transition authored at `base_seconds` takes at the current speed.
func scaled_duration(base_seconds: float) -> float:
	return base_seconds / transition_speed


func apply_all() -> void:
	for key: StringName in DEFAULTS:
		_apply(key)


func _apply(key: StringName) -> void:
	if VOLUME_BUSES.has(key):
		apply_bus_volume(VOLUME_BUSES[key], _values[key])
	elif key == FULLSCREEN:
		apply_fullscreen(_values[key])


## Linear 0..1 volume on a bus by name; false (and nothing changed) if the bus is missing.
static func apply_bus_volume(bus_name: String, linear: float) -> bool:
	var index := AudioServer.get_bus_index(bus_name)
	if index < 0:
		return false
	AudioServer.set_bus_mute(index, linear <= 0.0)
	AudioServer.set_bus_volume_db(index, linear_to_db(maxf(linear, 0.0001)))
	return true


## false (and nothing changed) under the headless display server or without a window.
static func apply_fullscreen(on: bool) -> bool:
	if DisplayServer.get_name() == "headless":
		return false
	var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if on else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() != mode:
		DisplayServer.window_set_mode(mode)
	return true


static func _sanitize(key: StringName, value: Variant) -> Variant:
	var fallback: Variant = DEFAULTS[key]
	match typeof(fallback):
		TYPE_BOOL:
			return bool(value) if value is bool or value is int else fallback
		TYPE_FLOAT:
			if not (value is float or value is int):
				return fallback
			if key == TRANSITION_SPEED:
				return clampf(float(value), MIN_SPEED, MAX_SPEED)
			return clampf(float(value), 0.0, 1.0)
	return fallback
