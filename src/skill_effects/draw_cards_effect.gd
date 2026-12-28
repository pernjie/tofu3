# src/skill_effects/draw_cards_effect.gd
class_name DrawCardsEffect
extends SkillEffect

## Draws cards from the draw pile into the hand, through the same
## DeckSystem.draw_cards path as the turn-start draw (via the BoardSystem
## facade): each card emits card_drawn, the draw stops at MAX_HAND_SIZE, and an
## empty draw pile draws nothing (the deck never reshuffles; see DeckSystem).
## Fails when no card was drawn, so callers can tell a fizzled draw apart.
##
## Effect data:
##   type: "draw_cards"
##   amount: int or "{parameter_name}" (default 1)


func execute(_context: TriggerContext, skill: SkillInstance) -> SkillEffectResult:
	var amount = resolve_int_parameter("amount", skill, 1)

	if amount <= 0:
		return SkillEffectResult.failed("Amount must be positive")

	var old_hand_size = BoardSystem.deck_system.get_hand_size() if BoardSystem.deck_system else 0
	var drawn = BoardSystem.draw_cards(amount)
	if drawn <= 0:
		return SkillEffectResult.failed("No card drawn (draw pile empty or hand full)")

	var result = SkillEffectResult.succeeded()
	result.set_value_changed("hand_size", old_hand_size, old_hand_size + drawn)
	return result
