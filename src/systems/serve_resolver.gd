# src/systems/serve_resolver.gd
class_name ServeResolver
extends RefCounted

## How a stall serves a guest, once TurnSystem has decided the serve happens: the
## on_pre_serve step, the serve's Fulfillment (bonuses and multiplier), the need, Fee and
## Stock, and the serve's events (Need fulfilled per hit, Served, Depleted). TurnSystem
## calls it per phase and keeps the timing: Stocked serves in STALL_ENTRY
## (serve_stocked, then emit_serve_events), Service and Crowd serves in
## SERVICE_RESOLUTION (resolve_service_for_guest in Phase 1, emit_serve_events in
## Phase 2). Holds no per-Night state.

var board_system = null  # Set by TurnSystem.set_board_system()
var board_view: BoardView = null  # Set by TurnSystem.set_board_view(); null when headless
var trigger_system = null  # Set by TurnSystem.set_trigger_system()


func _resolve_pre_serve(guest: GuestInstance, stall: StallInstance) -> Dictionary:
	## Fire on_pre_serve triggers and return the full service_result dictionary.
	## Callers check service_result.get("blocked", false) and apply fulfillment modifiers.
	var context = TriggerContext.for_pre_serve(guest, stall)

	if trigger_system:
		trigger_system.trigger_entity_skills(SkillTriggers.ON_PRE_SERVE, context, [guest, stall])

	return context.service_result


func _apply_fulfillment_modifiers(base_value: int, service_result: Dictionary, first_hit: bool) -> int:
	## One hit of this serve: the stall's Fulfillment plus every on_pre_serve fulfillment_bonus
	## (on every hit of a multi-hit course: Zen Garden, Dango) and, on the first hit only,
	## the serve_bonus (once per visit: the Pilgrim's), times the serve's
	## fulfillment_multiplier. The multiplier scales the bonuses too, so a serve that
	## fulfills nothing (Bewitched: multiplier 0) gets no bonus either.
	var total: int = base_value + service_result.get(InterceptResult.FULFILLMENT_BONUS, 0)
	if first_hit:
		total += service_result.get(InterceptResult.SERVE_BONUS, 0)
	return int(total * service_result.get(InterceptResult.FULFILLMENT_MULTIPLIER, 1.0))


func _settle_serve_fulfillment(guest: GuestInstance, stall: StallInstance, service_result: Dictionary) -> Dictionary:
	## An unblocked serve's Fulfillment, decided once: "first_fulfillment" for the first hit,
	## "hit_fulfillment" for each follow-up hit (_serve_follow_up_hits). What the first hit gets
	## over the others is the once-per-serve bonus (after the multiplier, so a
	## Bewitched-zeroed one is 0), shown over the guest (BoardView.queue_serve_bonus).
	## Also uses up the stall's first serve (StallInstance.has_served), for every guest and
	## whatever the serve fulfills, so the next guest's on_pre_serve (the next seat
	## finishing this phase, or the next Stocked entrant) sees it served.
	stall.has_served = true
	var first_fulfillment := _apply_fulfillment_modifiers(stall.get_fulfillment(), service_result, true)
	var hit_fulfillment := _apply_fulfillment_modifiers(stall.get_fulfillment(), service_result, false)
	if board_view and first_fulfillment != hit_fulfillment:
		board_view.queue_serve_bonus(guest, first_fulfillment - hit_fulfillment)
	return {"first_fulfillment": first_fulfillment, "hit_fulfillment": hit_fulfillment}


func resolve_service_for_guest(guest: GuestInstance, stall: StallInstance) -> Dictionary:
	## A Service or Crowd serve (SERVICE_RESOLUTION Phase 1): on_pre_serve, then the need,
	## the course's first hit and the Fee (_settle_serve). Returns the serve event
	## (_blocked_serve_event if a skill blocked it); a settled one adds "repeat_service",
	## the serve's offer of another round, settled in Phase 3 of _execute_service_resolution
	## (a blocked serve never offers one). Its events are emitted by emit_serve_events.
	var service_result := _resolve_pre_serve(guest, stall)
	var need_type := stall.resolve_need_type_for_guest(guest)
	if service_result.get(InterceptResult.BLOCKED, false):
		return _blocked_serve_event(guest, stall, need_type)

	var event := _settle_serve(guest, stall, need_type, service_result)
	event["repeat_service"] = service_result.get(InterceptResult.REPEAT_SERVICE, false)
	return event


func serve_stocked(guest: GuestInstance, stall: StallInstance) -> Dictionary:
	## A Stocked (product) serve (STALL_ENTRY, right after entry): on_pre_serve, then the
	## need, the course's first hit and the Fee (_settle_serve), then the Stock use
	## (_use_stock_for_serve). Blocked (_blocked_serve_event) if a skill blocked it or by the
	## Stock backstop (Pern Jie, 2026-12-31): no Stock left and no Coins paid instead means
	## no serve and no Fee. Legal, not an error. A settled event adds "stall_depleted"
	## (this serve used the last Stock). Either way the guest leaves next
	## SERVICE_RESOLUTION.
	var service_result := _resolve_pre_serve(guest, stall)
	var need_type := stall.resolve_need_type_for_guest(guest)
	var event: Dictionary
	if service_result.get(InterceptResult.BLOCKED, false) or not _has_stock_for_serve(guest, stall, service_result):
		event = _blocked_serve_event(guest, stall, need_type)
	else:
		event = _settle_serve(guest, stall, need_type, service_result)
		event["stall_depleted"] = _use_stock_for_serve(guest, stall, service_result)
	if guest in board_system.active_guests:
		guest.service_turns_remaining = 1
	return event


func _blocked_serve_event(guest: GuestInstance, stall: StallInstance, need_type: String) -> Dictionary:
	## A serve that doesn't happen (blocked on on_pre_serve, or a Stocked stall out of
	## Stock): shows it over the guest and returns its event. Nothing is fulfilled or
	## charged and no serve events are emitted for it.
	if board_view:
		board_view.queue_service_blocked(guest)
	return {
		"guest": guest,
		"stall": stall,
		"need_type": need_type,
		"fulfilled": 0,
		"blocked": true,
	}


func _settle_serve(guest: GuestInstance, stall: StallInstance, need_type: String,
		service_result: Dictionary) -> Dictionary:
	## The part every unblocked serve shares: its Fulfillment (_settle_serve_fulfillment),
	## the course's first hit on the need (board_system.fulfill_guest_need: state and
	## animation), then the Fee, charged once per visit. No on_pre_fee_check here: the Fee
	## was checked on entry / for this round; a Fee the guest can't pay by now is waived
	## (spend_money), so there is nothing to top up. Returns the serve event: {guest, stall,
	## need_type, fulfilled, hits, hit_fulfillment}; the follow-up hits land in
	## emit_serve_events. Emits nothing: the caller controls timing.
	var value := _settle_serve_fulfillment(guest, stall, service_result)
	var cost = stall.get_cost_to_guest()
	var fulfilled = board_system.fulfill_guest_need(guest, need_type, value.first_fulfillment, stall)
	guest.spend_money(cost)
	return {
		"guest": guest,
		"stall": stall,
		"need_type": need_type,
		"fulfilled": fulfilled,
		"hits": service_result.get(InterceptResult.HITS, 1),
		"hit_fulfillment": value.hit_fulfillment,
	}


func emit_serve_events(event: Dictionary) -> int:
	## Emit one settled (not blocked) serve's events, in order: the first hit's Need
	## fulfilled, the follow-up hits of a multi-hit course (_serve_follow_up_hits, each with
	## its own Need fulfilled), then Served once and, on a Stocked serve that used the last
	## Stock, Depleted once. Shared by Stocked serves (STALL_ENTRY) and Service / Crowd
	## serves (SERVICE_RESOLUTION Phase 2), while the guest is still in the stall.
	## Returns what the whole serve fulfilled: the first hit plus every follow-up hit.
	if event.fulfilled > 0:
		EventBus.guest_need_fulfilled.emit(event.guest, event.need_type, event.fulfilled, event.stall)
	var fulfilled: int = event.fulfilled + _serve_follow_up_hits(event)
	EventBus.guest_served.emit(event.guest, event.stall, event.need_type)
	if event.get("stall_depleted", false):
		EventBus.stall_depleted.emit(event.stall)
	return fulfilled


func _serve_follow_up_hits(event: Dictionary) -> int:
	## Land hits 2..N of a multi-hit serve (service_result.hits, multi_hit_serve: Sushi).
	## The first hit resolved with the Fee and the Stock use; each follow-up hit is a separate
	## fulfillment of the serve's Fulfillment (event.hit_fulfillment: the stall's Fulfillment plus its
	## on_pre_serve bonuses, times the serve's multiplier, decided once) for the need type
	## resolved once for the visit, through board_system.fulfill_guest_need (on_pre_fulfill:
	## Refreshed, Numb), and emits its own Need fulfilled right away, so its
	## on_need_fulfilled triggers (Monkey King, Tengu, Tea Master) land before the next hit.
	## The Fee, Stock and Serve: triggers are not repeated. The course is forced: a hit on a
	## full need fulfills nothing and emits nothing. It stops once the guest can't take
	## another hit (_can_take_next_hit). Returns what the follow-up hits fulfilled in total.
	var guest: GuestInstance = event.guest
	var stall: StallInstance = event.stall
	var total: int = 0
	for _hit in range(1, event.get("hits", 1)):
		if not _can_take_next_hit(guest, stall):
			break
		var fulfilled = board_system.fulfill_guest_need(guest, event.need_type, event.hit_fulfillment, stall)
		if fulfilled > 0:
			total += fulfilled
			EventBus.guest_need_fulfilled.emit(guest, event.need_type, fulfilled, stall)
	return total


func _can_take_next_hit(guest: GuestInstance, stall: StallInstance) -> bool:
	## Whether a guest mid-course can take the next hit of a multi-hit serve: still on the
	## street, not Banished, not Ascending (all needs met, or force_ascend: the Tea Master),
	## not exiting, and still in this stall. A full Food need alone does not stop the
	## course while other needs remain (the course is forced).
	if guest not in board_system.active_guests:
		return false
	if guest.is_banished or guest.force_ascend or guest.is_exiting:
		return false
	if guest.are_all_needs_fulfilled():
		return false
	return guest.is_in_stall and guest.current_stall == stall


func _has_stock_for_serve(guest: GuestInstance, stall: StallInstance, service_result: Dictionary) -> bool:
	## Stock left, or the guest will pay Coins instead (an offer the Coins left after the
	## Fee cover, as _pay_coins_instead_of_stock settles it).
	if stall.current_stock > 0:
		return true
	var coins: int = service_result.get(InterceptResult.COINS_INSTEAD_OF_STOCK, 0)
	return coins > 0 and guest.get_money_after_spending(stall.get_cost_to_guest()) >= coins


func _use_stock_for_serve(guest: GuestInstance, stall: StallInstance, service_result: Dictionary) -> bool:
	## A settled Stocked serve's Stock use, once per visit, after the Fee: none if the guest
	## pays Coins instead (_pay_coins_instead_of_stock). Returns true if this used the
	## stall's last Stock (Depleted).
	if _pay_coins_instead_of_stock(guest, service_result):
		return false
	return stall.use_stock()


func _pay_coins_instead_of_stock(guest: GuestInstance, service_result: Dictionary) -> bool:
	## Settle a pay_coins_instead_of_stock offer (service_result["coins_instead_of_stock"])
	## on a Stocked serve, after the Fee is charged: if the guest can still pay the extra
	## Coins they pay them and the stall keeps its Stock. Returns true if Stock is waived.
	## The extra Coins are not a Fee, so no on_pre_fee_check fires: a Money Toad never
	## covers them (Pern Jie, 2026-12-31).
	var coins: int = service_result.get(InterceptResult.COINS_INSTEAD_OF_STOCK, 0)
	if coins <= 0:
		return false
	return guest.spend_money(coins)
