extends Node

# Game flow
signal turn_started(turn_number: int)
signal turn_ended(turn_number: int)
signal phase_changed(phase: String)

# Guest events
signal guest_spawned(guest)
signal guest_moved(guest, from_tile, to_tile)
signal guest_entered_stall(guest, stall)
# A guest able to act stood in front of a stall in STALL_ENTRY and did not get in
# (TurnSystem._execute_stall_entry; any reason: already visited, need, Stock, seat, Fee,
# a refusal).
signal guest_passed_stall(guest, stall)
signal guest_exited_stall(guest, stall)
# A stall finished serving a guest (ServeResolver.emit_serve_events): need_type is the need
# the serve fulfilled, resolved once per visit ("" if an Any stall found none).
signal guest_served(guest, stall, need_type)
signal guest_need_fulfilled(guest, need_type, amount, source)
signal guest_ascended(guest)
signal guest_descended(guest)
signal guest_banished(guest)
signal service_tick(guest, stall, turns_remaining)

# Beast events
signal beast_interacted(beast, guest)

# Midnight
signal midnight_reached

# Dawn: the Night ends early (TurnSystem.DawnReason); every guest still on the street
# drifts back, then the Night resolves as usual (level_won / level_lost).
signal dawn_reached(reason: int)

# Stall events
signal stall_placed(stall, tile)
signal stall_upgraded(stall, new_tier)
signal stall_restocked(stall)
signal stall_depleted(stall)

# Relic events
signal relic_placed(relic, tile)

# Imp events (ImpSystem)
# An Imp left its stall during the Night: cause says why (ImpSystem.CAUSE_REPLACED: another
# Imp replaced it). The Night ending never emits it.
signal imp_removed(imp_card: CardInstance, stall: StallInstance, cause: String)

# Skill events
# A "passive" skill (always on while registered, e.g. a range bonus) was
# registered or unregistered, so street-wide values derived from passive skills
# (AreaOfEffect.get_range_bonus) may have changed.
signal passive_skills_changed

# Card events
signal card_drawn(card)
signal card_played(card)
# target_pos is the targeted tile's Vector2i, or null for untargeted spells.
signal spell_cast(spell_definition: SpellDefinition, target_pos: Variant, target_entity: Variant)

# Status events
signal status_applied(target, status)
signal status_removed(target, status)
signal status_stack_changed(status, old_stacks, new_stacks)

# Economy
signal tokens_changed(old_value: int, new_value: int)
signal reputation_changed(old_value: int, new_value: int)

# Shop
signal card_purchased(card: CardInstance)

# Run deck
# The run's persistent deck gained or lost cards (RunState.add_card / add_cards / remove_card,
# its only mutators): every view of the deck (the Hub's deck icon) follows this signal.
signal deck_changed(deck: Array[CardInstance])

# Level flow
signal level_started
signal level_won
signal level_lost
signal run_won
signal run_lost

# Debug
signal debug_show_guest(guest: GuestInstance)
signal debug_show_stall(stall: StallInstance)
signal debug_show_relic(relic: RelicInstance)

# Preview overlays
signal tier_preview_requested(stall_def: StallDefinition, current_tier: int)
signal card_preview_requested(card: CardInstance)
signal unit_preview_requested(guest_def: GuestDefinition)
