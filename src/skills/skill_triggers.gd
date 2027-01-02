# src/skills/skill_triggers.gd
class_name SkillTriggers
extends RefCounted

## Every valid skill trigger_type, one constant each. The values are the strings the
## engine fires today; ALL is what tools/validate_data.py checks skill JSON against.
##
## How a trigger is dispatched (TriggerSystem):
##   broadcast       trigger_skills(): every registered skill of that type fires.
##   entity-scoped   trigger_entity_skills(): only skills owned by the listed
##                   entities fire, plus skills marked "global" unless
##                   include_global is false.
## on_pre_* triggers are interceptors: their skills write into a result on the
## TriggerContext that the firing code reads back.

# --- Pseudo-triggers: valid trigger_type values that are never fired ---------

## Always on while registered; never fires (TriggerSystem.get_active_skills), e.g.
## an area range bonus (AreaOfEffect.get_range_bonus). The default trigger_type.
const PASSIVE := "passive"
## Proximity status, managed by AuraSystem; TriggerSystem never registers it.
const AURA := "aura"

# --- Turn flow (TriggerSystem handlers of TurnSystem / EventBus signals) ------

## Broadcast on EventBus.turn_started.
const ON_TURN_START := "on_turn_start"
## Broadcast on EventBus.turn_ended.
const ON_TURN_END := "on_turn_end"
## Broadcast at Midnight (snapshot). Entity-scoped catch-up, without global skills,
## for a stall, relic or guest that arrives after Midnight.
const ON_MIDNIGHT := "on_midnight"
## Broadcast on EventBus.level_started. Entity-scoped for a relic placed mid-level
## (GameSession).
const ON_LEVEL_START := "on_level_start"

## Broadcast on EventBus.phase_changed: TriggerSystem fires PHASE_PREFIX + the
## lower-cased TurnSystem.Phase name (one constant per phase below; no content
## uses them yet).
const PHASE_PREFIX := "on_phase_"
const ON_PHASE_IDLE := "on_phase_idle"
const ON_PHASE_TURN_START := "on_phase_turn_start"
const ON_PHASE_SERVICE_RESOLUTION := "on_phase_service_resolution"
const ON_PHASE_BEAST_MOVEMENT := "on_phase_beast_movement"
const ON_PHASE_GUEST_MOVEMENT := "on_phase_guest_movement"
const ON_PHASE_BEAST_INTERACTION := "on_phase_beast_interaction"
const ON_PHASE_STALL_ENTRY := "on_phase_stall_entry"
const ON_PHASE_GUEST_SPAWN := "on_phase_guest_spawn"
const ON_PHASE_PLAYER_ACTION := "on_phase_player_action"
const ON_PHASE_TURN_END := "on_phase_turn_end"

# --- Guests (TriggerSystem handlers of EventBus guest signals) ----------------

## Entity-scoped [guest], on EventBus.guest_spawned.
const ON_SPAWN := "on_spawn"
## Entity-scoped [guest], on EventBus.guest_moved: after GUEST_MOVEMENT / BEAST_MOVEMENT,
## for a guest that changed tile and is still on the street (not for one that walked off
## the end, stood still, sat in a stall or couldn't act). Hopscotch is spent here.
const ON_MOVE := "on_move"
## Entity-scoped [guest, stall], on EventBus.guest_entered_stall.
const ON_ENTER_STALL := "on_enter_stall"
## Entity-scoped [guest, stall], on EventBus.guest_passed_stall: in STALL_ENTRY, a guest
## that could try a stall (TurnSystem._may_enter_a_stall: on a walkway tile, not seated,
## not a Beast, not Encountered this turn, able to act) stands in front of it and does
## not get in, for any reason (already visited this Night, need, Stock, seat, Fee, an entry
## refusal). Fired once per guest per stall it passes, where that guest's entry check
## resolves (a Stocked stall after the guests ahead of it drained it). Tiles a fast guest
## walks over without stopping are not passed: it never stands in front of their stalls.
## Conditions say which passes count (Hungry Traveler: a restocking Food stall,
## stall_restocking).
const ON_PASS_STALL := "on_pass_stall"
## Entity-scoped [guest, stall], on EventBus.guest_served. The context's need_type is the
## need the serve fulfilled (an Any stall's pick for this visit), so "context" needs read it.
const ON_SERVE := "on_serve"
## Entity-scoped [guest, source], on EventBus.guest_need_fulfilled.
const ON_NEED_FULFILLED := "on_need_fulfilled"
## Entity-scoped [guest], on EventBus.guest_ascended.
const ON_ASCEND := "on_ascend"
## Entity-scoped [guest], on EventBus.guest_descended.
const ON_DESCENDED := "on_descended"
## Entity-scoped [guest], on EventBus.guest_banished.
const ON_BANISH := "on_banish"

# --- Stalls and relics (TriggerSystem handlers) -------------------------------

## Entity-scoped [stall] on EventBus.stall_placed, [relic] on EventBus.relic_placed.
const ON_PLACE := "on_place"
## Entity-scoped [stall], on EventBus.stall_upgraded.
const ON_UPGRADE := "on_upgrade"
## Entity-scoped [stall], on EventBus.stall_restocked.
const ON_RESTOCK := "on_restock"
## Entity-scoped [stall], TurnSystem when a bulk stall serves its batch.
const ON_BULK_SERVE := "on_bulk_serve"

# --- Cards (TriggerSystem handlers) --------------------------------------------

## Broadcast on EventBus.card_played.
const ON_PLAY := "on_play"
## Broadcast on EventBus.spell_cast.
const ON_CAST := "on_cast"

# --- Status effects (TriggerSystem handlers) -----------------------------------

## Entity-scoped [target], on EventBus.status_applied.
const ON_STATUS_APPLIED := "on_status_applied"
## Entity-scoped [target], on EventBus.status_removed.
const ON_STATUS_REMOVED := "on_status_removed"

# --- Beasts --------------------------------------------------------------------

## Entity-scoped [beast], TurnSystem when a beast meets a guest.
const ON_ENCOUNTER := "on_encounter"
## Entity-scoped [beast, guest], on EventBus.beast_interacted.
const ON_INTERACT := "on_interact"

# --- Interceptors (on_pre_*) ---------------------------------------------------

## Entity-scoped [guest, stall], TurnSystem before a service resolves.
const ON_PRE_SERVE := "on_pre_serve"
## Entity-scoped [guest], TurnSystem before a guest moves.
const ON_PRE_MOVE := "on_pre_move"
## Entity-scoped [guest], TurnSystem before a beast encounter.
const ON_PRE_ENCOUNTER := "on_pre_encounter"
## Entity-scoped [guest, stall], TurnSystem before a guest enters a stall.
const ON_PRE_ENTER_STALL := "on_pre_enter_stall"
## Entity-scoped [guest], BoardSystem.banish_guest.
const ON_PRE_BANISH := "on_pre_banish"
## Entity-scoped [guest, source], BoardSystem.fulfill_guest_need (always the
## autoload TriggerSystem).
const ON_PRE_FULFILL := "on_pre_fulfill"
## Entity-scoped [target], BoardSystem.inflict_status.
const ON_PRE_STATUS := "on_pre_status"
## Entity-scoped [guest, stall], TurnSystem right before a guest's Coins are checked
## against a stall's Fee (context.amount, always > 0; context.extra["fee_check"] names
## the check): "entry" (the Fee, when the stall could otherwise serve the guest) and
## "another_round" (the Fee for another round, repeat_service: Hotpot). Fees only: other
## charges, such as Oden's extra Coin (pay_coins_instead_of_stock), never fire it. Skills
## may change the guest's Coins (Money Toad); the check reads them afterwards. There is
## no result dictionary.
const ON_PRE_FEE_CHECK := "on_pre_fee_check"

## Every valid trigger_type value (pseudo-triggers included). PHASE_PREFIX is not one.
const ALL: Array[String] = [
	PASSIVE,
	AURA,
	ON_TURN_START,
	ON_TURN_END,
	ON_MIDNIGHT,
	ON_LEVEL_START,
	ON_PHASE_IDLE,
	ON_PHASE_TURN_START,
	ON_PHASE_SERVICE_RESOLUTION,
	ON_PHASE_BEAST_MOVEMENT,
	ON_PHASE_GUEST_MOVEMENT,
	ON_PHASE_BEAST_INTERACTION,
	ON_PHASE_STALL_ENTRY,
	ON_PHASE_GUEST_SPAWN,
	ON_PHASE_PLAYER_ACTION,
	ON_PHASE_TURN_END,
	ON_SPAWN,
	ON_MOVE,
	ON_ENTER_STALL,
	ON_PASS_STALL,
	ON_SERVE,
	ON_NEED_FULFILLED,
	ON_ASCEND,
	ON_DESCENDED,
	ON_BANISH,
	ON_PLACE,
	ON_UPGRADE,
	ON_RESTOCK,
	ON_BULK_SERVE,
	ON_PLAY,
	ON_CAST,
	ON_STATUS_APPLIED,
	ON_STATUS_REMOVED,
	ON_ENCOUNTER,
	ON_INTERACT,
	ON_PRE_SERVE,
	ON_PRE_MOVE,
	ON_PRE_ENCOUNTER,
	ON_PRE_ENTER_STALL,
	ON_PRE_BANISH,
	ON_PRE_FULFILL,
	ON_PRE_STATUS,
	ON_PRE_FEE_CHECK,
]
