extends RefCounted
## Look-dev market mix for the street sandboxes (not game data: the live street shows the
## real StallInstances). kind: tofu / theatre / empty; tier 1..3; lanterns 0..2;
## stock full / half / empty.

## Per lane; the first slots_per_lane entries are used, wrapping past 8.
const MARKET: Array = [
	[
		{"kind": "tofu", "tier": 1, "lanterns": 1, "stock": "full"},
		{"kind": "empty"},
		{"kind": "theatre", "tier": 2, "lanterns": 2, "stock": "full"},
		{"kind": "tofu", "tier": 2, "lanterns": 0, "stock": "half"},
		{"kind": "empty"},
		{"kind": "theatre", "tier": 1, "lanterns": 1, "stock": "empty"},
		{"kind": "tofu", "tier": 3, "lanterns": 2, "stock": "full"},
		{"kind": "empty"},
	],
	[
		{"kind": "theatre", "tier": 3, "lanterns": 1, "stock": "half"},
		{"kind": "tofu", "tier": 1, "lanterns": 0, "stock": "empty"},
		{"kind": "empty"},
		{"kind": "tofu", "tier": 2, "lanterns": 2, "stock": "full"},
		{"kind": "theatre", "tier": 1, "lanterns": 0, "stock": "full"},
		{"kind": "empty"},
		{"kind": "tofu", "tier": 1, "lanterns": 1, "stock": "half"},
		{"kind": "theatre", "tier": 2, "lanterns": 1, "stock": "full"},
	],
	[
		{"kind": "empty"},
		{"kind": "tofu", "tier": 2, "lanterns": 1, "stock": "full"},
		{"kind": "theatre", "tier": 2, "lanterns": 2, "stock": "half"},
		{"kind": "tofu", "tier": 3, "lanterns": 0, "stock": "half"},
		{"kind": "empty"},
		{"kind": "theatre", "tier": 3, "lanterns": 2, "stock": "full"},
		{"kind": "tofu", "tier": 1, "lanterns": 1, "stock": "full"},
		{"kind": "empty"},
	],
]


static func cell(lane: int, slot: int) -> Dictionary:
	var row: Array = MARKET[lane % MARKET.size()]
	return row[slot % row.size()]
