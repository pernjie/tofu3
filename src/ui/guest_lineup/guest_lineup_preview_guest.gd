class_name GuestLineupPreviewGuest
extends GuestInstance

## A display-only guest for the lineup stage. StreetGuest (src/street3d/, read-only here) builds a
## spirit from a GuestInstance, but a real GuestInstance takes ids from IdGenerator (and makes
## SkillInstances that take more), and the run's instance ids must not depend on whether the
## player opened the Guests view. This one carries only the definition and its starting form:
## no skills, no needs state, and a fixed "lineup_<id>" instance id that never touches IdGenerator.


func _init(def: GuestDefinition) -> void:
	super._init(null)
	definition = def
	instance_id = "lineup_%s" % (def.id if def else "guest")


func _generate_instance_id() -> String:
	return "lineup"
