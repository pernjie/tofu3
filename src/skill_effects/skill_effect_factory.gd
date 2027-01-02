# src/skill_effects/skill_effect_factory.gd
class_name SkillEffectFactory
extends RefCounted

## Factory for creating SkillEffect instances from effect data dictionaries.
## Maps effect type strings to their implementing classes.

## Every registered effect type, mapped to the SkillEffect subclass that implements it.
## Add new effect types here; tools/validate_data.py reads these keys to learn the known types.
## Built once when the class loads and never mutated (a `static var`, not a `const`: GDScript does
## not accept global class_name identifiers in a constant expression).
static var _types: Dictionary = {
	"grant_tokens": GrantTokensEffect,
	"modify_stat": ModifyStatEffect,
	"fulfill_need": FulfillNeedEffect,
	"apply_status": ApplyStatusEffect,
	"increment_state": IncrementStateEffect,
	"chance_block_service": ChanceBlockServiceEffect,
	"chance_block_fulfillment": ChanceBlockFulfillmentEffect,
	"chance_reverse_movement": ChanceReverseMovementEffect,
	"restock_stall": RestockStallEffect,
	"reset_service_durations": ResetServiceDurationsEffect,
	"summon_guest": SummonGuestEffect,
	"modify_fulfillment": ModifyFulfillmentEffect,
	"bonus_restock": BonusRestockEffect,
	"steal_money": StealMoneyEffect,
	"remove_status": RemoveStatusEffect,
	"consume_status_stacks": ConsumeStatusStacksEffect,
	"banish": BanishEffect,
	"banish_from_group": BanishFromGroupEffect,
	"force_ascend": ForceAscendEffect,
	"summon_from_queue": SummonFromQueueEffect,
	"add_to_beast_queue": AddToBeastQueueEffect,
	"discover": DiscoverEffect,
	"block_status": BlockStatusEffect,
	"block_banish": BlockBanishEffect,
	"spawn_next_from_queue": SpawnNextFromQueueEffect,
	"block_entry": BlockEntryEffect,
	"transform_need": TransformNeedEffect,
	"set_form": SetFormEffect,
	"change_stall_need_type": ChangeStallNeedTypeEffect,
	"scale_stat_by_beast_count": ScaleStatByBeastCountEffect,
	"scale_fulfillment_by_guest_coins": ScaleFulfillmentByGuestCoinsEffect,
	"average_adjacent_stall_fulfillment": AverageAdjacentStallFulfillmentEffect,
	"state_bonus_stock": StateBonusStockEffect,
	"grant_bonus_play": GrantBonusPlayEffect,
	"draw_cards": DrawCardsEffect,
	"area_range_bonus": AreaRangeBonusEffect,
	"set_state": SetStateEffect,
	"clone_self": CloneSelfEffect,
	"modify_need": ModifyNeedEffect,
	"set_midnight_threshold": SetMidnightThresholdEffect,
	"modify_encounter": ModifyEncounterEffect,
	"give_money": GiveMoneyEffect,
	"modify_reputation": ModifyReputationEffect,
	"restock_all_product_stalls": RestockAllProductStallsEffect,
	"modify_persistent_state": ModifyPersistentStateEffect,
	"apply_persistent_bonus": ApplyPersistentBonusEffect,
	"upgrade_stall": UpgradeStallEffect,
	"summon_beast_choice": SummonBeastChoiceEffect,
	"pay_coins_instead_of_stock": PayCoinsInsteadOfStockEffect,
	"repeat_service": RepeatServiceEffect,
	"multi_hit_serve": MultiHitServeEffect,
	"spread_money": SpreadMoneyEffect,
	"entry_reach": EntryReachEffect,
	"entry_wait": EntryWaitEffect,
	"hold": HoldEffect,
}


static func create(effect_data: Dictionary) -> SkillEffect:
	## Create a SkillEffect from effect data dictionary.
	var effect_type = effect_data.get("type", "")
	var script: GDScript = _types.get(effect_type)
	if script == null:
		push_warning("Unknown effect type: %s" % effect_type)
		return SkillEffect.new(effect_data)
	return script.new(effect_data)


static func create_all(effects_array: Array) -> Array[SkillEffect]:
	## Create SkillEffect instances for all effects in an array.
	var result: Array[SkillEffect] = []
	for effect_data in effects_array:
		result.append(create(effect_data))
	return result
