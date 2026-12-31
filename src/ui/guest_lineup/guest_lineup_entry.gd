class_name GuestLineupEntry
extends RefCounted

## One spot in a guest lineup (GuestLineupView): a guest type, how many of it are coming, and
## whether it is the boss. Generic on purpose: the Hub shows a Night's whole bag grouped by type
## (GuestLineupData.for_night), and the Night HUD can show the next one or two arrivals with the
## same component.

var guest: GuestDefinition
## How many of this guest the entry stands for (a "×N" badge when more than 1).
var count: int = 1
var is_boss: bool = false


func _init(p_guest: GuestDefinition = null, p_count: int = 1, p_is_boss: bool = false) -> void:
	guest = p_guest
	count = maxi(p_count, 1)
	is_boss = p_is_boss


func get_id() -> String:
	return guest.id if guest else ""


func get_display_name() -> String:
	return guest.get_display_name() if guest else ""


func _to_string() -> String:
	return "%s×%d%s" % [get_id(), count, " (boss)" if is_boss else ""]
