class_name GameRng
extends RefCounted

## Seeded, per-domain random number streams for all gameplay randomness.
##
## Every gameplay RNG call goes through a named domain stream instead of the
## global randi()/randf()/Array.shuffle()/Array.pick_random(). Each domain has
## its own RandomNumberGenerator seeded from (run seed, domain name), so
## consuming randomness in one domain (e.g. extra shop rerolls) never shifts
## the sequence of another (e.g. deck shuffles or chance effects). Same run
## seed + same player choices => same run.
##
## seed_run() is called once per run (RunProgression.start_run). It also
## resets IdGenerator so instance ids are reproducible. If gameplay asks for
## a stream before any seed was set (e.g. the game scene launched directly),
## the streams are seeded from entropy and the chosen seed is logged.
##
## Usage:
##   GameRng.seed_run(1234)
##   GameRng.shuffle(GameRng.DECK, draw_pile)
##   var roll := GameRng.randf(GameRng.EFFECTS)
##   var key = GameRng.pick_weighted(GameRng.LEVEL, {"a": 3, "b": 1})

const RUN: String = "run"  ## Run-start rolls: each act's boss (RunProgression.roll_act_bosses)
const LEVEL: String = "level"  ## Guest group selection, spawn order (a boss only if no act boss was pre-rolled)
const DECK: String = "deck"  ## Draw pile shuffles
const SHOP: String = "shop"  ## Offerings, price offsets, pre-enhancement rolls
const EFFECTS: String = "effects"  ## Skill/spell effects: chance rolls, random targets/needs, discover options
const DOMAINS: Array[String] = [RUN, LEVEL, DECK, SHOP, EFFECTS]

static var _run_seed: int = 0
static var _seeded: bool = false
static var _streams: Dictionary = {}  # domain -> RandomNumberGenerator


static func seed_run(run_seed: int) -> void:
	## Reset every domain stream from run_seed and restart instance ids.
	_run_seed = run_seed
	_seeded = true
	_streams.clear()
	for domain in DOMAINS:
		_streams[domain] = _make_stream(domain)
	IdGenerator.reset()


static func seed_from_entropy() -> int:
	## Seed from a non-deterministic source (interactive play). Returns the seed.
	var entropy := RandomNumberGenerator.new()
	entropy.randomize()
	var run_seed := entropy.randi()
	seed_run(run_seed)
	print("GameRng: seeded run from entropy (seed %d)" % run_seed)
	return run_seed


static func get_run_seed() -> int:
	return _run_seed


static func is_seeded() -> bool:
	return _seeded


static func stream(domain: String) -> RandomNumberGenerator:
	## The RandomNumberGenerator for a domain. Unknown domains get their own
	## stream derived from the run seed (so ad-hoc domains stay deterministic).
	if not _seeded:
		seed_from_entropy()
	if not _streams.has(domain):
		_streams[domain] = _make_stream(domain)
	return _streams[domain]


static func get_state() -> Dictionary:
	## Snapshot of every stream's state (domain -> int), for hashing/debugging.
	var state: Dictionary = {}
	for domain in _sorted_domains():
		state[domain] = (_streams[domain] as RandomNumberGenerator).state
	return state


# =============================================================================
# Draws
# =============================================================================

static func randi_range(domain: String, from: int, to: int) -> int:
	## Uniform int in [from, to] (inclusive).
	return stream(domain).randi_range(from, to)


static func randf(domain: String) -> float:
	## Uniform float in [0, 1].
	return stream(domain).randf()


static func chance(domain: String, probability: float) -> bool:
	## True with the given probability (0..1).
	return stream(domain).randf() < probability


static func pick_index(domain: String, size: int) -> int:
	## Uniform index in [0, size), or -1 if size <= 0.
	if size <= 0:
		return -1
	return stream(domain).randi_range(0, size - 1)


static func pick_random(domain: String, items: Array) -> Variant:
	## Uniform element of items, or null if empty.
	if items.is_empty():
		return null
	return items[pick_index(domain, items.size())]


static func shuffle(domain: String, items: Array) -> void:
	## In-place Fisher-Yates shuffle.
	var rng := stream(domain)
	for i in range(items.size() - 1, 0, -1):
		var j := rng.randi_range(0, i)
		if j != i:
			var tmp = items[i]
			items[i] = items[j]
			items[j] = tmp


static func pick_weighted(domain: String, weights: Dictionary) -> Variant:
	## Pick a key with probability proportional to its weight. Keys are walked
	## in dictionary (insertion) order. Non-positive totals return the first key.
	if weights.is_empty():
		return null
	var total := 0.0
	for weight in weights.values():
		total += maxf(float(weight), 0.0)
	if total <= 0.0:
		return weights.keys()[0]
	var roll := stream(domain).randf() * total
	var cumulative := 0.0
	for key in weights:
		cumulative += maxf(float(weights[key]), 0.0)
		if roll <= cumulative:
			return key
	return weights.keys()[-1]


# =============================================================================
# Internals
# =============================================================================

static func _make_stream(domain: String) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	# String.hash() is stable across processes and platforms.
	rng.seed = ("%d/%s" % [_run_seed, domain]).hash()
	return rng


static func _sorted_domains() -> Array:
	var domains := _streams.keys()
	domains.sort()
	return domains
