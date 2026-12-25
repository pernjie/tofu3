class_name BoardDefinition
extends Resource

## The terraced street shared by every level of a run (a run JSON's "board").
##
## Lists every lane the street can grow to, front (Lane 1, lowest terrace) to
## back. Each lane is one line of `slots_per_lane` placement slots fronting a
## walkway of the same length. Which lanes are open is per act
## (RunDefinition.ActData.active_lanes); Board.create() builds the snake route
## over the first N of them.

const DEFAULT_SLOTS_PER_LANE := 6
## Art direction: the street grows to at most 3 terraced lanes.
const MAX_LANES := 3

var slots_per_lane: int = DEFAULT_SLOTS_PER_LANE
var lane_ids: Array[String] = []  # Front (Lane 1) to back


static func from_dict(data: Dictionary) -> BoardDefinition:
	var def := BoardDefinition.new()
	def.slots_per_lane = int(data.get("slots_per_lane", DEFAULT_SLOTS_PER_LANE))
	for lane_data in data.get("lanes", []):
		def.lane_ids.append(str(lane_data.get("id", "lane_%d" % (def.lane_ids.size() + 1))))
	return def


static func create(lane_count: int, p_slots_per_lane: int = DEFAULT_SLOTS_PER_LANE) -> BoardDefinition:
	## Programmatic layout (tests, tools): `lane_count` lanes named lane_1..N.
	var def := BoardDefinition.new()
	def.slots_per_lane = p_slots_per_lane
	for i in lane_count:
		def.lane_ids.append("lane_%d" % (i + 1))
	return def


func get_max_lanes() -> int:
	return lane_ids.size()
