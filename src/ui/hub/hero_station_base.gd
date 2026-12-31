class_name HeroStationBase
extends Control

## Base for a hero-specific Hub station (e.g. a future Tamer beast pen or Monk shrine) that
## HeroStationSlot mounts in the Dawn Hub's alcove. A station is a scene whose root extends
## this class; it fills the slot's interior and gets its hero once, before it enters the tree.
##
## Override _on_station_mounted() to read run state (GameManager.current_run) and build the
## station, and _on_station_cleared() to tidy up before it is freed. A station only shows
## and offers hero-specific choices: anything that changes the run goes through the same
## systems the Hub already uses (ShopSystem, RunState), never around them.

## The hero this station belongs to (set by HeroStationSlot.mount_station).
var hero_id: StringName = &""


## Called by HeroStationSlot right after it creates the station.
func mount(p_hero_id: StringName) -> void:
	hero_id = p_hero_id
	_on_station_mounted(p_hero_id)


## Called by HeroStationSlot just before it frees the station.
func unmount() -> void:
	_on_station_cleared()


func _on_station_mounted(_hero_id: StringName) -> void:
	pass


func _on_station_cleared() -> void:
	pass
