# test/integration/test_trigger_context_builders.gd
extends "res://test/helpers/test_base.gd"

## Pins the fields each TriggerContext.for_pre_*() interception builder sets, so a
## builder can't drift from what its TurnSystem / BoardSystem call site needs.

var guest: GuestInstance
var other: GuestInstance
var stall: StallInstance


func before_each():
	super.before_each()
	guest = create_guest("cat")
	other = create_guest("akashita")
	stall = create_stall("roasted_chestnuts")


func _assert_unset(ctx: TriggerContext, fields: Array[String]) -> void:
	for field in fields:
		assert_null(ctx.get(field), "%s should stay null" % field)


func test_for_pre_serve():
	var ctx := TriggerContext.for_pre_serve(guest, stall)
	assert_eq(ctx.trigger_type, SkillTriggers.ON_PRE_SERVE)
	assert_eq(ctx.guest, guest)
	assert_eq(ctx.stall, stall)
	assert_eq(ctx.source, guest)
	assert_eq(ctx.target, guest)
	assert_eq(ctx.service_result, {
		InterceptResult.BLOCKED: false,
		InterceptResult.FULFILLMENT_MULTIPLIER: 1.0,
		InterceptResult.FULFILLMENT_BONUS: 0,
		InterceptResult.SERVE_BONUS: 0,
		InterceptResult.COINS_INSTEAD_OF_STOCK: 0,
		InterceptResult.REPEAT_SERVICE: false,
		InterceptResult.HITS: 1,
	})


func test_for_pre_move():
	var ctx := TriggerContext.for_pre_move(guest)
	assert_eq(ctx.trigger_type, SkillTriggers.ON_PRE_MOVE)
	assert_eq(ctx.guest, guest)
	assert_eq(ctx.source, guest)
	assert_eq(ctx.target, guest)
	_assert_unset(ctx, ["stall"])
	assert_eq(ctx.movement_result, {InterceptResult.DIRECTION: 1})


func test_for_pre_encounter():
	var ctx := TriggerContext.for_pre_encounter(other, guest)
	assert_eq(ctx.trigger_type, SkillTriggers.ON_PRE_ENCOUNTER)
	assert_eq(ctx.source, other, "source is the Beast")
	assert_eq(ctx.guest, guest)
	assert_eq(ctx.target, guest)
	_assert_unset(ctx, ["stall"])
	assert_eq(ctx.encounter_result,
		{InterceptResult.BLOCKED: false, InterceptResult.BENEFIT_MULTIPLIER: 1.0})


func test_for_pre_enter_stall():
	var ctx := TriggerContext.for_pre_enter_stall(guest, stall)
	assert_eq(ctx.trigger_type, SkillTriggers.ON_PRE_ENTER_STALL)
	assert_eq(ctx.guest, guest)
	assert_eq(ctx.stall, stall)
	assert_eq(ctx.source, guest)
	assert_eq(ctx.target, guest)
	assert_eq(ctx.entry_result, {InterceptResult.BLOCKED: false})


func test_for_pre_banish():
	var ctx := TriggerContext.for_pre_banish(guest)
	assert_eq(ctx.trigger_type, SkillTriggers.ON_PRE_BANISH)
	assert_eq(ctx.guest, guest)
	assert_eq(ctx.source, guest)
	_assert_unset(ctx, ["target", "stall"])
	assert_eq(ctx.banish_result, {InterceptResult.BLOCKED: false})


func test_for_pre_fulfill_with_source():
	var ctx := TriggerContext.for_pre_fulfill(guest, "food", 3, stall)
	assert_eq(ctx.trigger_type, SkillTriggers.ON_PRE_FULFILL)
	assert_eq(ctx.guest, guest)
	assert_eq(ctx.target, guest)
	assert_eq(ctx.source, stall)
	assert_eq(ctx.need_type, "food")
	assert_eq(ctx.amount, 3)
	_assert_unset(ctx, ["stall"])
	assert_eq(ctx.fulfillment_result, {
		InterceptResult.BLOCKED: false,
		InterceptResult.FULFILLMENT_BONUS: 0,
		InterceptResult.FULFILLMENT_MULTIPLIER: 1.0,
	})


func test_for_pre_fulfill_without_source():
	var ctx := TriggerContext.for_pre_fulfill(guest, "joy", 1, null)
	_assert_unset(ctx, ["source"])


func test_for_pre_status_on_guest():
	var status_def := ContentRegistry.get_definition("status_effects", "bewitched") as StatusEffectDefinition
	var ctx := TriggerContext.for_pre_status(guest, status_def)
	assert_eq(ctx.trigger_type, SkillTriggers.ON_PRE_STATUS)
	assert_eq(ctx.target, guest)
	assert_eq(ctx.guest, guest)
	assert_eq(ctx.get_extra("status_definition"), status_def)
	_assert_unset(ctx, ["source", "stall"])
	assert_eq(ctx.status_result, {InterceptResult.BLOCKED: false})


func test_for_pre_status_on_stall_leaves_guest_unset():
	var status_def := ContentRegistry.get_definition("status_effects", "closed") as StatusEffectDefinition
	var ctx := TriggerContext.for_pre_status(stall, status_def)
	assert_eq(ctx.target, stall)
	_assert_unset(ctx, ["guest", "source"])
