# test/integration/test_game_rng.gd
extends "res://test/helpers/test_base.gd"

## GameRng streams, deterministic instance ids and deterministic content order.


class TestGameRngStreams:
	extends "res://test/helpers/test_base.gd"

	func _sample(domain: String, n: int = 8) -> Array:
		var out: Array = []
		for i in n:
			out.append(GameRng.randi_range(domain, 0, 1_000_000))
		return out

	func test_same_seed_reproduces_every_domain():
		GameRng.seed_run(42)
		var first := {}
		for domain in GameRng.DOMAINS:
			first[domain] = _sample(domain)
		GameRng.seed_run(42)
		for domain in GameRng.DOMAINS:
			assert_eq(_sample(domain), first[domain], "%s stream repeats for the same seed" % domain)

	func test_different_seeds_differ():
		GameRng.seed_run(1)
		var a := _sample(GameRng.EFFECTS)
		GameRng.seed_run(2)
		assert_ne(_sample(GameRng.EFFECTS), a)

	func test_domains_are_independent():
		GameRng.seed_run(7)
		var deck_only := _sample(GameRng.DECK)
		GameRng.seed_run(7)
		_sample(GameRng.SHOP, 50)  # e.g. extra shop rerolls
		GameRng.chance(GameRng.EFFECTS, 0.5)
		assert_eq(_sample(GameRng.DECK), deck_only, "other domains do not shift the deck stream")

	func test_domains_have_distinct_sequences():
		GameRng.seed_run(9)
		assert_ne(_sample(GameRng.DECK), _sample(GameRng.SHOP))

	func test_shuffle_is_a_deterministic_permutation():
		var items: Array = range(20)
		GameRng.seed_run(3)
		var a := items.duplicate()
		GameRng.shuffle(GameRng.DECK, a)
		GameRng.seed_run(3)
		var b := items.duplicate()
		GameRng.shuffle(GameRng.DECK, b)
		assert_eq(a, b, "same seed, same order")
		assert_ne(a, items, "order changed")
		var sorted := a.duplicate()
		sorted.sort()
		assert_eq(sorted, items, "shuffle keeps every element")

	func test_shuffle_works_on_typed_arrays_in_place():
		GameRng.seed_run(3)
		var typed: Array[int] = [1, 2, 3, 4, 5, 6, 7, 8]
		GameRng.shuffle(GameRng.DECK, typed)
		assert_eq(typed.size(), 8)
		assert_ne(typed, [1, 2, 3, 4, 5, 6, 7, 8] as Array[int])

	func test_pick_random_and_index_edge_cases():
		GameRng.seed_run(5)
		assert_null(GameRng.pick_random(GameRng.EFFECTS, []))
		assert_eq(GameRng.pick_index(GameRng.EFFECTS, 0), -1)
		assert_eq(GameRng.pick_random(GameRng.EFFECTS, ["only"]), "only")
		for i in 50:
			var idx := GameRng.pick_index(GameRng.EFFECTS, 3)
			assert_between(idx, 0, 2)

	func test_pick_weighted_never_picks_zero_weight():
		GameRng.seed_run(11)
		var counts := {"a": 0, "b": 0, "c": 0}
		for i in 400:
			counts[GameRng.pick_weighted(GameRng.LEVEL, {"a": 3, "b": 0, "c": 1})] += 1
		assert_eq(counts.b, 0, "zero weight never chosen")
		assert_gt(counts.a, counts.c, "heavier weight chosen more often")
		assert_eq(GameRng.pick_weighted(GameRng.LEVEL, {"x": 0, "y": 0}), "x", "all-zero falls back to first key")
		assert_null(GameRng.pick_weighted(GameRng.LEVEL, {}))

	func test_chance_extremes():
		GameRng.seed_run(13)
		for i in 50:
			assert_false(GameRng.chance(GameRng.EFFECTS, 0.0))
			assert_true(GameRng.chance(GameRng.EFFECTS, 1.01))

	func test_weighted_random_uses_the_given_domain():
		GameRng.seed_run(17)
		var expected = GameRng.pick_weighted(GameRng.SHOP, {"common": 60, "rare": 30, "epic": 8, "legendary": 2})
		GameRng.seed_run(17)
		var deck_before := GameRng.stream(GameRng.DECK).state
		assert_eq(WeightedRandom.select({"common": 60, "rare": 30, "epic": 8, "legendary": 2}, GameRng.SHOP), expected)
		assert_eq(GameRng.stream(GameRng.DECK).state, deck_before, "other streams untouched")

	func test_state_snapshot_tracks_consumption():
		GameRng.seed_run(19)
		var before := GameRng.get_state()
		GameRng.randf(GameRng.EFFECTS)
		var after := GameRng.get_state()
		assert_ne(after[GameRng.EFFECTS], before[GameRng.EFFECTS])
		assert_eq(after[GameRng.DECK], before[GameRng.DECK])


class TestDeterministicIds:
	extends "res://test/helpers/test_base.gd"

	func test_ids_are_counter_based_and_reset_on_seed():
		GameRng.seed_run(1)
		var card := CardInstance.new(ContentRegistry.get_card_definition("warm_water"))
		var guest := create_guest("hungry_ghost")
		assert_eq(card.instance_id, "card_1")
		assert_eq(guest.instance_id, "guest_2", "one shared counter across types")
		GameRng.seed_run(99)
		assert_eq(CardInstance.new(ContentRegistry.get_card_definition("warm_water")).instance_id, "card_1",
			"seed_run restarts the counter")

	func test_ids_are_unique_across_types():
		GameRng.seed_run(1)
		var seen := {}
		for i in 20:
			for inst in [create_guest("hungry_ghost"), create_stall("warm_water"), create_relic("gourd")]:
				assert_false(seen.has(inst.instance_id), "unique id %s" % inst.instance_id)
				seen[inst.instance_id] = true

	func test_same_seed_same_ids_for_a_started_run():
		RunProgression.start_run("angry_bull", "standard_run", 1234)
		var first: Array = GameManager.current_run.deck.map(func(c): return c.instance_id)
		RunProgression.start_run("angry_bull", "standard_run", 1234)
		var second: Array = GameManager.current_run.deck.map(func(c): return c.instance_id)
		assert_eq(second, first)
		GameManager.current_run = null


class TestContentOrder:
	extends "res://test/helpers/test_base.gd"

	func test_flat_directories_load_in_sorted_order():
		for type in ["guests", "skills", "levels", "relics", "status_effects"]:
			var ids: Array = ContentRegistry.get_all_of_type(type).map(func(d): return d.id)
			var sorted := ids.duplicate()
			sorted.sort()
			assert_eq(ids, sorted, "%s load in filename order" % type)

	func test_nested_stall_directories_load_depth_first_sorted():
		# data/stalls/<hero>/<rarity>/<id>.json: files, then subdirectories, by name.
		var expected: Array[String] = []
		_walk("res://data/stalls/", expected)
		var ids: Array = ContentRegistry.get_all_of_type("stalls").map(func(d): return d.id)
		assert_gt(expected.size(), 0)
		assert_eq(ids, expected)

	func _walk(dir_path: String, out: Array[String]) -> void:
		var dir := DirAccess.open(dir_path)
		var files := Array(dir.get_files())
		files.sort()
		for f in files:
			if f.ends_with(".json") and not f.begins_with("_"):
				out.append(f.get_basename())
		var dirs := Array(dir.get_directories())
		dirs.sort()
		for d in dirs:
			_walk(dir_path + d + "/", out)
