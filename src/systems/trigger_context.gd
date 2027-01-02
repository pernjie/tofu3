# src/systems/trigger_context.gd
class_name TriggerContext
extends RefCounted

## Context object passed during skill execution.
## Contains all relevant information about the triggering event.

## A need_type value in skill data that reads the trigger's own need (need_type below:
## the need being fulfilled on on_pre_fulfill / on_need_fulfilled, the served need on
## on_serve). Resolved by resolve_need().
const CONTEXT_NEED: String = "context"

var trigger_type: String = ""
var source: BaseInstance = null  # Entity whose skill triggered
var target: BaseInstance = null  # Primary target of the event
var stall: StallInstance = null  # Stall involved (if any)
var guest: GuestInstance = null  # Guest involved (if any)
var tile: Tile = null            # Tile involved (if any)
var from_tile: Tile = null       # Origin tile for movement
var to_tile: Tile = null         # Destination tile for movement
var amount: int = 0              # Numeric value (damage, tokens, etc.)
var need_type: String = ""       # The trigger's need (see CONTEXT_NEED)
var extra: Dictionary = {}       # Additional context data
var service_result: Dictionary = {}  # Mutable service outcome for on_pre_serve effects
var movement_result: Dictionary = {}  # Mutable movement outcome for on_pre_move effects
var status_result: Dictionary = {}  # Mutable status outcome for on_pre_status effects
var banish_result: Dictionary = {}  # Mutable banish outcome for on_pre_banish effects
var fulfillment_result: Dictionary = {}  # Mutable fulfillment outcome for on_pre_fulfill effects
var entry_result: Dictionary = {}  # Mutable entry outcome for on_pre_enter_stall effects
var encounter_result: Dictionary = {}  # Mutable encounter outcome for on_pre_encounter effects
var guests: Array = []  # Array of GuestInstance, populated for on_bulk_serve


static func create(p_trigger_type: String) -> TriggerContext:
	var ctx = TriggerContext.new()
	ctx.trigger_type = p_trigger_type
	return ctx


static func for_spell_cast(spell_def: SpellDefinition, target_tile: Tile,
		target_entity: Variant) -> TriggerContext:
	## Build the context spell effects execute with. target_tile is null for
	## untargeted spells; any board tile, including (0, 0), is a valid target.
	var ctx = create("spell_cast")
	ctx.with_extra("spell_definition", spell_def)
	if target_tile:
		ctx.with_tile(target_tile)
	if target_entity is StallInstance:
		ctx.with_stall(target_entity)
	elif target_entity is GuestInstance:
		ctx.with_guest(target_entity)
	return ctx


# --- Interception ("pre-hook") contexts ---
# One builder per on_pre_* hook: the fields each hook's effects read, and its
# result dictionary seeded with the defaults (see the with_*_result() seeders).
# Callers still fire the trigger and read the result themselves.


static func for_pre_serve(p_guest: GuestInstance, p_stall: StallInstance) -> TriggerContext:
	## on_pre_serve (ServeResolver._resolve_pre_serve): `guest` is served by `stall`.
	## guest/source/target = the guest, stall = the stall; service_result seeded.
	var ctx = create(SkillTriggers.ON_PRE_SERVE)
	ctx.with_guest(p_guest)
	ctx.with_stall(p_stall)
	ctx.with_source(p_guest)
	ctx.with_target(p_guest)
	ctx.with_service_result()
	return ctx


static func for_pre_move(p_guest: GuestInstance) -> TriggerContext:
	## on_pre_move (TurnSystem._resolve_pre_move): `guest` is about to walk.
	## guest/source/target = the guest; movement_result seeded (direction 1).
	var ctx = create(SkillTriggers.ON_PRE_MOVE)
	ctx.with_guest(p_guest)
	ctx.with_source(p_guest)
	ctx.with_target(p_guest)
	ctx.with_movement_result()
	return ctx


static func for_pre_encounter(p_beast: GuestInstance, p_guest: GuestInstance) -> TriggerContext:
	## on_pre_encounter (TurnSystem._resolve_pre_encounter): `beast` Encounters `guest`.
	## source = the Beast, guest/target = the Encountered guest; encounter_result seeded.
	var ctx = create(SkillTriggers.ON_PRE_ENCOUNTER)
	ctx.with_guest(p_guest)
	ctx.with_source(p_beast)
	ctx.with_target(p_guest)
	ctx.with_encounter_result()
	return ctx


static func for_pre_enter_stall(p_guest: GuestInstance, p_stall: StallInstance) -> TriggerContext:
	## on_pre_enter_stall (TurnSystem._resolve_pre_enter_stall): `guest` is about to
	## enter `stall`. guest/source/target = the guest, stall = the stall; entry_result seeded.
	var ctx = create(SkillTriggers.ON_PRE_ENTER_STALL)
	ctx.with_guest(p_guest)
	ctx.with_stall(p_stall)
	ctx.with_source(p_guest)
	ctx.with_target(p_guest)
	ctx.with_entry_result()
	return ctx


static func for_pre_banish(p_guest: GuestInstance) -> TriggerContext:
	## on_pre_banish (BoardSystem.banish_guest): `guest` is about to be Banished.
	## guest/source = the guest (target stays null); banish_result seeded.
	var ctx = create(SkillTriggers.ON_PRE_BANISH)
	ctx.with_guest(p_guest)
	ctx.with_source(p_guest)
	ctx.with_banish_result()
	return ctx


static func for_pre_fulfill(p_guest: GuestInstance, p_need_type: String, p_amount: int,
		p_source: BaseInstance) -> TriggerContext:
	## on_pre_fulfill (BoardSystem.fulfill_guest_need): `amount` of `guest`'s
	## `need_type` is about to be fulfilled by `source` (null if unknown).
	## guest/target = the guest, source = `source` (stays null when null),
	## need_type and amount set; fulfillment_result seeded.
	var ctx = create(SkillTriggers.ON_PRE_FULFILL)
	ctx.with_guest(p_guest)
	ctx.with_need_type(p_need_type)
	ctx.with_amount(p_amount)
	ctx.with_target(p_guest)
	ctx.with_fulfillment_result()
	if p_source:
		ctx.with_source(p_source)
	return ctx


static func for_pre_status(p_target: BaseInstance,
		p_status_def: StatusEffectDefinition) -> TriggerContext:
	## on_pre_status (BoardSystem.inflict_status): `status_def` is about to be applied
	## to `target`. target = the target, guest = the target only if it is a guest,
	## extra "status_definition" = the status; status_result seeded.
	var ctx = create(SkillTriggers.ON_PRE_STATUS)
	ctx.with_target(p_target)
	if p_target is GuestInstance:
		ctx.with_guest(p_target)
	ctx.with_extra("status_definition", p_status_def)
	ctx.with_status_result()
	return ctx


func with_source(p_source: BaseInstance) -> TriggerContext:
	source = p_source
	return self


func with_target(p_target: BaseInstance) -> TriggerContext:
	target = p_target
	return self


func with_stall(p_stall: StallInstance) -> TriggerContext:
	stall = p_stall
	return self


func with_guest(p_guest: GuestInstance) -> TriggerContext:
	guest = p_guest
	return self


func with_tile(p_tile: Tile) -> TriggerContext:
	tile = p_tile
	return self


func with_movement(p_from: Tile, p_to: Tile) -> TriggerContext:
	from_tile = p_from
	to_tile = p_to
	return self


func with_amount(p_amount: int) -> TriggerContext:
	amount = p_amount
	return self


func with_need_type(p_need_type: String) -> TriggerContext:
	need_type = p_need_type
	return self


func resolve_need(p_need_type: String) -> String:
	## A need_type from skill data: CONTEXT_NEED -> this trigger's need ("" if it has none),
	## any other value as is.
	return need_type if p_need_type == CONTEXT_NEED else p_need_type


func with_extra(key: String, value: Variant) -> TriggerContext:
	extra[key] = value
	return self


func with_service_result() -> TriggerContext:
	## Initialize default service result for on_pre_serve triggers.
	## coins_instead_of_stock: extra Coins the guest pays, if able after the Fee,
	## so a Stocked stall keeps its Stock (pay_coins_instead_of_stock; settled in
	## ServeResolver._use_stock_for_serve). 0 = no offer.
	## repeat_service: the guest starts another round at this Service stall after the
	## serve, if the stall can still serve them (repeat_service; settled in
	## TurnSystem._execute_service_resolution). false = leave as usual.
	## hits: how many times the serve's Fulfillment lands, each hit a separate fulfillment
	## (multi_hit_serve; settled in ServeResolver._serve_follow_up_hits). 1 = a single hit.
	## serve_bonus: added to the serve's first hit only, once per visit (modify_fulfillment
	## "once_per_serve"); fulfillment_bonus lands on every hit.
	service_result = {
		InterceptResult.BLOCKED: false,
		InterceptResult.FULFILLMENT_MULTIPLIER: 1.0,
		InterceptResult.FULFILLMENT_BONUS: 0,
		InterceptResult.SERVE_BONUS: 0,
		InterceptResult.COINS_INSTEAD_OF_STOCK: 0,
		InterceptResult.REPEAT_SERVICE: false,
		InterceptResult.HITS: 1,
	}
	return self


func with_movement_result() -> TriggerContext:
	## Initialize default movement result for on_pre_move triggers.
	movement_result = {
		InterceptResult.DIRECTION: 1,  # 1 = forward, -1 = reverse
	}
	return self


func with_status_result() -> TriggerContext:
	## Initialize default status result for on_pre_status triggers.
	status_result = {
		InterceptResult.BLOCKED: false,
	}
	return self


func with_banish_result() -> TriggerContext:
	## Initialize default banish result for on_pre_banish triggers.
	banish_result = {
		InterceptResult.BLOCKED: false,
	}
	return self


func with_fulfillment_result() -> TriggerContext:
	## Initialize default fulfillment result for on_pre_fulfill triggers.
	fulfillment_result = {
		InterceptResult.BLOCKED: false,
		InterceptResult.FULFILLMENT_BONUS: 0,
		InterceptResult.FULFILLMENT_MULTIPLIER: 1.0,
	}
	return self


func with_guests(p_guests: Array) -> TriggerContext:
	guests = p_guests
	return self


func with_entry_result() -> TriggerContext:
	## Initialize default entry result for on_pre_enter_stall triggers.
	entry_result = {
		InterceptResult.BLOCKED: false,
	}
	return self


func with_encounter_result() -> TriggerContext:
	## Initialize default encounter result for on_pre_encounter triggers.
	encounter_result = {
		InterceptResult.BLOCKED: false,
		InterceptResult.BENEFIT_MULTIPLIER: 1.0,
	}
	return self


func get_extra(key: String, default: Variant = null) -> Variant:
	return extra.get(key, default)


func resolve_target_entity(target_string: String, skill: SkillInstance) -> BaseInstance:
	## Resolve a target string to an actual entity.
	match target_string:
		"self":
			return skill.owner if skill else null
		"source":
			return source
		"target":
			return target
		"guest":
			return guest
		"stall":
			return stall
		"random_guest_on_tile":
			if tile:
				var guests_on_tile = BoardSystem.get_guests_at(tile.position)
				if not guests_on_tile.is_empty():
					return GameRng.pick_random(GameRng.EFFECTS, guests_on_tile)
			return null
		_:
			return null
