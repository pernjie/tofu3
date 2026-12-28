extends RefCounted

## Command-line driver for tools/sim/run_sim.gd: parses options, runs the
## seed range for each policy, aggregates stats and writes JSON.
##
## Options (after `--`):
##   --seeds=A..B | --seeds=A,B,C   seeds to run (default 1..10)
##   --policy=greedy|random_legal|all   bot policy (default greedy)
##   --hero=ID  --run=ID          hero and run definition (tamer, standard_run)
##   --max-turns=N                per-level turn cap before a "hang" violation (60)
##   --determinism                run every seed twice; fail if run hashes differ
##   --out=FILE                   write the JSON report to FILE (else stdout)
##   --trace-dir=DIR              write each run's trace (hash input) to DIR
##   --verbose                    keep the game's print() output
##
## Exit code: 0 when every run is clean (no errors, invariant violations,
## hangs; deterministic if checked), 1 otherwise, 2 on bad arguments.

const SimRunner = preload("res://tools/sim/sim_runner.gd")
const BotPolicy = preload("res://tools/sim/bot_policy.gd")
const MAX_REPORTED_ISSUES: int = 5

var seeds: Array[int] = []
var policies: Array[String] = ["greedy"]
var hero_id: String = "tamer"
var run_id: String = "standard_run"
var max_turns: int = 60
var check_determinism: bool = false
var out_path: String = ""
var trace_dir: String = ""
var verbose: bool = false


func main(host: Node, args: PackedStringArray) -> int:
	var parse_error := parse_args(args)
	if not parse_error.is_empty():
		printerr("run_sim: " + parse_error)
		printerr("usage: godot --headless --path . -s tools/sim/run_sim.gd -- [--seeds=1..10] " +
			"[--policy=greedy|random_legal|all] [--determinism] [--out=FILE]")
		return 2
	var report := await run_all(host)
	var json := JSON.stringify(report, "  ", false)
	if out_path.is_empty():
		print(json)
	else:
		var file := FileAccess.open(out_path, FileAccess.WRITE)
		if file == null:
			printerr("run_sim: cannot write " + out_path)
			return 2
		file.store_string(json + "\n")
		file.close()
	print(summary_line(report))
	return 0 if report.ok else 1


func parse_args(args: PackedStringArray) -> String:
	var seed_spec := "1..10"
	for arg in args:
		var key := arg
		var value := ""
		var eq := arg.find("=")
		if eq >= 0:
			key = arg.substr(0, eq)
			value = arg.substr(eq + 1)
		match key:
			"--seeds":
				seed_spec = value
			"--policy":
				policies.clear()
				if value == "all":
					policies.assign(BotPolicy.POLICIES)
				elif value in BotPolicy.POLICIES:
					policies.append(value)
				else:
					return "unknown policy '%s' (greedy, random_legal, all)" % value
			"--hero":
				hero_id = value
			"--run":
				run_id = value
			"--max-turns":
				max_turns = int(value)
			"--determinism":
				check_determinism = true
			"--out":
				out_path = value
			"--trace-dir":
				trace_dir = value
			"--verbose":
				verbose = true
			"--help", "-h":
				return "help"
			_:
				return "unknown option '%s'" % arg
	seeds = parse_seeds(seed_spec)
	if seeds.is_empty():
		return "bad --seeds '%s' (use A..B or A,B,C)" % seed_spec
	return ""


static func parse_seeds(spec: String) -> Array[int]:
	var result: Array[int] = []
	if spec.contains(".."):
		var bounds := spec.split("..")
		if bounds.size() != 2 or not bounds[0].is_valid_int() or not bounds[1].is_valid_int():
			return result
		for s in range(int(bounds[0]), int(bounds[1]) + 1):
			result.append(s)
		return result
	for part in spec.split(","):
		if not part.strip_edges().is_valid_int():
			return [] as Array[int]
		result.append(int(part))
	return result


func run_all(host: Node) -> Dictionary:
	var started := Time.get_ticks_usec()
	var runner = SimRunner.new(host)
	runner.hero_id = hero_id
	runner.run_id = run_id
	runner.max_turns_per_level = max_turns
	runner.keep_trace = not trace_dir.is_empty()
	if runner.keep_trace:
		DirAccess.make_dir_recursive_absolute(trace_dir)

	var report := {
		"ok": true, "hero": hero_id, "run": run_id, "seeds": seeds.size(),
		"seed_min": seeds.min(), "seed_max": seeds.max(), "determinism_checked": check_determinism,
		"policies": {}, "elapsed_sec": 0.0,
	}
	for policy in policies:
		var runs: Array[Dictionary] = []
		var nondeterministic: Array[int] = []
		for s in seeds:
			Engine.print_to_stdout = verbose
			var result: Dictionary = await runner.run(s, policy)
			if check_determinism:
				var again: Dictionary = await runner.run(s, policy)
				result["hash_repeat"] = again.hash
				if again.hash != result.hash:
					nondeterministic.append(s)
					if runner.keep_trace:
						_write_trace("%s/%s_%d_repeat.txt" % [trace_dir, policy, s], again.trace)
			Engine.print_to_stdout = true
			if runner.keep_trace:
				_write_trace("%s/%s_%d.txt" % [trace_dir, policy, s], result.trace)
				result.erase("trace")
			runs.append(result)
			print("[sim] %s seed=%d %s levels_won=%d turns=%d errors=%d violations=%d hash=%s (%.2fs)" % [
				policy, s, result.outcome, result.levels_won, result.turns, result.errors,
				result.invariant_violations, result.hash.substr(0, 12), result.elapsed_sec])
		var stats := aggregate(runs, nondeterministic)
		report.policies[policy] = stats
		if not stats.ok:
			report.ok = false
	report.elapsed_sec = (Time.get_ticks_usec() - started) / 1000000.0
	return report


static func aggregate(runs: Array[Dictionary], nondeterministic: Array[int]) -> Dictionary:
	var n := runs.size()
	var levels: Dictionary = {}  # level_id -> {played, won, turns, groups: {group_id -> {played, won}}}
	var totals := {
		"victories": 0, "defeats": 0, "run_errors": 0, "turns": 0, "levels_won": 0, "cards_played": 0,
		"final_tokens": 0, "final_reputation": 0, "errors": 0, "warnings": 0, "invariant_violations": 0,
		"hangs": 0, "elapsed_sec": 0.0,
	}
	var failed: Array[Dictionary] = []
	var per_seed: Array[Dictionary] = []
	for r in runs:
		match r.outcome:
			"victory":
				totals.victories += 1
			"defeat":
				totals.defeats += 1
			_:
				totals.run_errors += 1
		for key in ["turns", "levels_won", "cards_played", "final_tokens", "final_reputation", "errors",
				"warnings", "invariant_violations", "hangs", "elapsed_sec"]:
			totals[key] += r[key]
		var level_turns: Array[int] = []
		for level in r.levels:
			if not levels.has(level.level_id):
				levels[level.level_id] = {"played": 0, "won": 0, "turns": 0, "groups": {}}
			var group_id: String = level.get("group_id", "")
			if not levels[level.level_id].groups.has(group_id):
				levels[level.level_id].groups[group_id] = {"played": 0, "won": 0}
			levels[level.level_id].played += 1
			levels[level.level_id].groups[group_id].played += 1
			levels[level.level_id].turns += level.turns
			level_turns.append(level.turns)
			if level.result == "won":
				levels[level.level_id].won += 1
				levels[level.level_id].groups[group_id].won += 1
		var entry := {
			"seed": r.seed, "outcome": r.outcome, "levels_won": r.levels_won, "turns": r.turns,
			"level_turns": level_turns, "final_tokens": r.final_tokens, "final_reputation": r.final_reputation,
			"cards_played": r.cards_played, "choices": r.choices, "shop_actions": r.shop_actions,
			"errors": r.errors, "warnings": r.warnings, "invariant_violations": r.invariant_violations,
			"hangs": r.hangs, "hash": r.hash, "elapsed_sec": snappedf(r.elapsed_sec, 0.001),
		}
		if r.has("hash_repeat"):
			entry["deterministic"] = r.hash_repeat == r.hash
		per_seed.append(entry)
		if not SimRunner.is_clean(r) or r.seed in nondeterministic:
			var issues: Array = []
			issues.append_array(r.error_samples.slice(0, MAX_REPORTED_ISSUES))
			for level in r.levels:
				issues.append_array(level.violations.slice(0, MAX_REPORTED_ISSUES))
			issues.append_array(r.notes)
			if r.seed in nondeterministic:
				issues.append("run hash differs between two runs of the same seed")
			failed.append({"seed": r.seed, "outcome": r.outcome, "issues": issues.slice(0, MAX_REPORTED_ISSUES * 2)})
	var level_stats: Dictionary = {}
	var level_ids := levels.keys()
	level_ids.sort()
	for level_id in level_ids:
		var l: Dictionary = levels[level_id]
		var group_stats: Dictionary = {}
		var group_ids: Array = l.groups.keys()
		group_ids.sort()
		for group_id in group_ids:
			var g: Dictionary = l.groups[group_id]
			group_stats[group_id] = {"played": g.played, "won": g.won, "win_rate": _ratio(g.won, g.played)}
		level_stats[level_id] = {
			"played": l.played, "won": l.won, "win_rate": _ratio(l.won, l.played),
			"avg_turns": _ratio(l.turns, l.played), "groups": group_stats,
		}
	var ok: bool = failed.is_empty() and nondeterministic.is_empty()
	return {
		"ok": ok, "runs": n, "victories": totals.victories, "defeats": totals.defeats,
		"run_errors": totals.run_errors, "win_rate": _ratio(totals.victories, n),
		"levels": level_stats, "avg_levels_won": _ratio(totals.levels_won, n),
		"avg_turns": _ratio(totals.turns, n), "avg_cards_played": _ratio(totals.cards_played, n),
		"avg_final_tokens": _ratio(totals.final_tokens, n),
		"avg_final_reputation": _ratio(totals.final_reputation, n),
		"errors": totals.errors, "warnings": totals.warnings,
		"invariant_violations": totals.invariant_violations, "hangs": totals.hangs,
		"nondeterministic_seeds": nondeterministic, "failed_seeds": failed,
		"elapsed_sec": snappedf(totals.elapsed_sec, 0.001), "per_seed": per_seed,
	}


static func summary_line(report: Dictionary) -> String:
	var parts: PackedStringArray = []
	for policy in report.policies:
		var p: Dictionary = report.policies[policy]
		parts.append("%s: runs=%d win_rate=%.2f avg_levels_won=%.2f errors=%d violations=%d hangs=%d nondeterministic=%d" % [
			policy, p.runs, p.win_rate, p.avg_levels_won, p.errors, p.invariant_violations, p.hangs,
			p.nondeterministic_seeds.size()])
	return "SIM_SUMMARY ok=%s seeds=%d determinism=%s elapsed=%.1fs | %s" % [
		report.ok, report.seeds, report.determinism_checked, report.elapsed_sec, " | ".join(parts)]


static func _ratio(a: float, b: float) -> float:
	return snappedf(a / b, 0.001) if b > 0 else 0.0


func _write_trace(path: String, lines: PackedStringArray) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file:
		file.store_string("\n".join(lines) + "\n")
		file.close()
