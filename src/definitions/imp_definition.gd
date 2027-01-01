class_name ImpDefinition extends CardDefinition

## An Imp card ("card_type": "imp", data/imps/): played onto one of the player's stalls with
## the turn's play and no other cost. It stays on that stall until the Night ends and the
## card comes back next Night. It takes no slot and is neither a stall nor a relic.
##
## What the Imp does is its status ("status"): a stall status whose granted skills carry the
## Imp's rule (the Barker: a passive "entry_reach" skill). ImpSystem is the only way the
## status is put on or taken off a stall, so an Imp's status never appears anywhere else
## (tools/validate_data.py checks it). The card text is the status's text
## (StatusEffectDefinition.get_description), so both read the same.

## The stall status carrying this Imp's rule (status_effects/<status>.json).
var status: String
## Which stalls it may be played on (StallTargetFilter keys); empty = any of your stalls.
var target_filter: Dictionary


func get_status_definition() -> StatusEffectDefinition:
	return ContentRegistry.get_definition("status_effects", status) as StatusEffectDefinition


func get_description() -> String:
	## The card's own text if it sets one, else its status's (the Imp's rule).
	var own := super.get_description()
	if own:
		return own
	var status_def := get_status_definition()
	return status_def.get_description() if status_def else ""


func is_valid_stall_target(stall: StallInstance) -> bool:
	## Whether the stall passes this Imp's target_filter. The Imp limit is not checked here:
	## a stall whose Imps are full still takes one, which replaces its oldest (ImpSystem).
	return StallTargetFilter.matches(target_filter, stall)


static func from_dict(data: Dictionary) -> ImpDefinition:
	var def = ImpDefinition.new()
	def._populate_from_dict(data)
	def._populate_card_fields(data)
	def.status = data.get("status", "")
	def.target_filter = data.get("target_filter", {})
	return def
