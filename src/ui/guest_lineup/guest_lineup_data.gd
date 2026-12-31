class_name GuestLineupData
extends RefCounted

## Pure rules behind the guest lineup (no nodes, no RNG): which guests a Night's lineup shows
## and in what order, and how selection steps along the row.
##
## The Hub shows a Night's BAG, not its arrival order (RunProgression.build_guest_queue shuffles
## the group on the LEVEL stream when the Night starts; the lineup never touches it):
##   - identical guests collapse into one entry with a count (first appearance order);
##   - bosses go last;
##   - the act's boss shows only on the Night it actually arrives (night == boss_night).
##     Before that Night the Hub's kōsatsu notice (BossNotice) announces it instead.


## The Hub lineup for a Night: `guests` is the Night's preview (GuestDefinitions,
## RunProgression.get_guest_preview: the planned group, then the boss on its Night);
## `act_boss` / `boss_night` the act's pre-rolled boss and its Night; `night` the Night shown.
static func for_night(guests: Array, act_boss: GuestDefinition, night: int, boss_night: int) -> Array[GuestLineupEntry]:
	var bag: Array = []
	for guest_def: GuestDefinition in guests:
		if guest_def == null:
			continue
		if act_boss != null and guest_def == act_boss and not boss_in_lineup(night, boss_night):
			continue
		bag.append(guest_def)
	return group_bag(bag)


## True on the Night the act's boss arrives: it stands at the end of the lineup.
static func boss_in_lineup(night: int, boss_night: int) -> bool:
	return boss_night > 0 and night == boss_night


## Groups a bag of GuestDefinitions into entries: one per guest id, in first-appearance order,
## counting duplicates; every boss entry moves to the end (in its own appearance order).
static func group_bag(guests: Array) -> Array[GuestLineupEntry]:
	var by_id: Dictionary = {}
	var regular: Array[GuestLineupEntry] = []
	var bosses: Array[GuestLineupEntry] = []
	for guest_def: GuestDefinition in guests:
		if guest_def == null:
			continue
		if by_id.has(guest_def.id):
			(by_id[guest_def.id] as GuestLineupEntry).count += 1
			continue
		var entry := GuestLineupEntry.new(guest_def, 1, guest_def.is_boss)
		by_id[guest_def.id] = entry
		if entry.is_boss:
			bosses.append(entry)
		else:
			regular.append(entry)
	regular.append_array(bosses)
	return regular


## Guests the entries stand for (the sum of their counts).
static func total_count(entries: Array[GuestLineupEntry]) -> int:
	var total := 0
	for entry in entries:
		total += entry.count
	return total


## True when both lists show the same lineup: the same guests, counts and boss flags, in order
## (a lineup view keeps such a row as built instead of rebuilding it).
static func same_entries(a: Array[GuestLineupEntry], b: Array[GuestLineupEntry]) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if a[i].guest != b[i].guest or a[i].count != b[i].count or a[i].is_boss != b[i].is_boss:
			return false
	return true


## The index `delta` steps from `current` along a row of `count` (Left / Right while zoomed in).
## wrap: past either end comes round to the other; otherwise it stops at the ends. -1 when the
## row is empty; an out-of-range `current` starts from the nearest end.
static func step_index(current: int, delta: int, count: int, wrap: bool = true) -> int:
	if count <= 0:
		return -1
	var from := clampi(current, 0, count - 1)
	if wrap:
		return posmod(from + delta, count)
	return clampi(from + delta, 0, count - 1)
