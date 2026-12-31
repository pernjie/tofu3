extends GutTest

## SettingsStore: defaults, persistence, sanitising, change signal and safe engine apply.

const Settings = preload("res://src/systems/settings_store.gd")
const PATH: String = "user://test_settings_store.cfg"


func before_each() -> void:
	_delete(PATH)


func after_each() -> void:
	_delete(PATH)


func _make(path: String = PATH) -> Node:
	var store: Node = Settings.new()
	store.config_path = path
	add_child_autofree(store)
	return store


func _delete(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))


func test_defaults_when_no_file() -> void:
	var store := _make()
	assert_eq(store.master_volume, 1.0)
	assert_eq(store.music_volume, 0.8)
	assert_eq(store.sfx_volume, 1.0)
	assert_false(store.fullscreen)
	assert_false(store.skip_transitions)
	assert_eq(store.transition_speed, 1.0)
	assert_false(FileAccess.file_exists(PATH), "loading never writes the file")


func test_changes_persist_and_reload() -> void:
	var store := _make()
	store.music_volume = 0.25
	store.skip_transitions = true
	store.transition_speed = Settings.SPEED_FAST
	assert_true(FileAccess.file_exists(PATH))
	var again := _make()
	assert_eq(again.music_volume, 0.25)
	assert_true(again.skip_transitions)
	assert_eq(again.transition_speed, Settings.SPEED_FAST)


func test_values_are_sanitised() -> void:
	var store := _make()
	store.master_volume = 3.0
	assert_eq(store.master_volume, 1.0, "volumes clamp to 0..1")
	store.sfx_volume = -1
	assert_eq(store.sfx_volume, 0.0)
	store.transition_speed = 100.0
	assert_eq(store.transition_speed, Settings.MAX_SPEED)
	store.set_value(Settings.MUSIC_VOLUME, "loud")
	assert_eq(store.music_volume, 0.8, "a wrong type falls back to the default")


func test_bad_file_values_fall_back() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value(Settings.SECTION, "master_volume", "nope")
	cfg.set_value(Settings.SECTION, "fullscreen", "yes")
	cfg.set_value(Settings.SECTION, "sfx_volume", 0.5)
	cfg.save(PATH)
	var store := _make()
	assert_eq(store.master_volume, 1.0)
	assert_false(store.fullscreen)
	assert_eq(store.sfx_volume, 0.5)


func test_settings_changed_only_on_real_change() -> void:
	var store := _make()
	watch_signals(store)
	store.sfx_volume = 0.5
	store.sfx_volume = 0.5
	assert_signal_emit_count(store, "settings_changed", 1)
	assert_signal_emitted_with_parameters(store, "settings_changed", [Settings.SFX_VOLUME, 0.5])


func test_autosave_off_never_writes() -> void:
	var store: Node = Settings.new()
	store.config_path = PATH
	store.autosave = false
	add_child_autofree(store)
	store.master_volume = 0.3
	assert_false(FileAccess.file_exists(PATH))


func test_engine_apply_is_safe() -> void:
	assert_true(Settings.apply_bus_volume("Master", AudioServer.get_bus_volume_linear(0)))
	assert_false(Settings.apply_bus_volume("NoSuchBus", 0.5), "a missing bus is skipped")
	if DisplayServer.get_name() == "headless":
		assert_false(Settings.apply_fullscreen(true), "headless never touches the window")


func test_music_and_sfx_buses_exist_and_send_to_master() -> void:
	for bus: String in ["Music", "SFX"]:
		var index := AudioServer.get_bus_index(bus)
		assert_gt(index, 0, "default_bus_layout.tres has a %s bus" % bus)
		assert_eq(AudioServer.get_bus_send(index), &"Master", "%s sends to Master" % bus)


func test_volume_settings_drive_their_buses() -> void:
	var music := AudioServer.get_bus_index("Music")
	var sfx := AudioServer.get_bus_index("SFX")
	var before := [AudioServer.get_bus_volume_db(music), AudioServer.get_bus_volume_db(sfx),
			AudioServer.is_bus_mute(music), AudioServer.is_bus_mute(sfx)]
	var store := _make()
	store.music_volume = 0.5
	assert_almost_eq(AudioServer.get_bus_volume_db(music), linear_to_db(0.5), 0.01, "Music slider -> Music bus")
	store.sfx_volume = 0.25
	assert_almost_eq(AudioServer.get_bus_volume_db(sfx), linear_to_db(0.25), 0.01, "SFX slider -> SFX bus")
	assert_almost_eq(AudioServer.get_bus_volume_db(music), linear_to_db(0.5), 0.01, "each slider its own bus")
	store.sfx_volume = 0.0
	assert_true(AudioServer.is_bus_mute(sfx), "0 mutes the bus")
	assert_false(AudioServer.is_bus_mute(music))
	AudioServer.set_bus_volume_db(music, before[0])
	AudioServer.set_bus_volume_db(sfx, before[1])
	AudioServer.set_bus_mute(music, before[2])
	AudioServer.set_bus_mute(sfx, before[3])


func test_scaled_duration() -> void:
	var store := _make()
	store.transition_speed = 2.0
	assert_almost_eq(store.scaled_duration(1.2), 0.6, 0.0001)
