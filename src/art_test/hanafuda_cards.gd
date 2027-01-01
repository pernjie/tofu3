extends RefCounted
## Look-dev card specs for the Tall Hanafuda hand (not game data: the real cards load from
## data/ through ContentRegistry). One dictionary per card:
##   name, kind (product / service / relic / spell), text, bold (keyword prefix, e.g. "Instant."),
##   keywords (ids into KEYWORDS, in tooltip order), street (matching 3D stall kind for the
##   Merge preview: "tofu" / "theatre" / ""), charms (top-right enhancement charms) and, for
##   stalls, the fixed 4-slot stat row: need (food / joy), value ("*" = dynamic), price,
##   amount (stock for Products, capacity for Services) and turns ("—" = no auto-restock).

const HAND: Array[Dictionary] = [
	{"name": "Smelly Tofu", "kind": "product", "need": "food", "fulfillment": "3", "price": "2", "amount": "3",
		"turns": "2", "charms": ["fresh", "exotic"], "text": "Adjacent stalls +1 value.", "street": "tofu",
		"keywords": ["product", "fresh", "exotic", "merge"]},
	{"name": "Mooncakes", "kind": "product", "need": "food", "fulfillment": "2", "price": "2", "amount": "4",
		"turns": "2", "keywords": ["product"]},
	{"name": "Paper Boats", "kind": "service", "need": "joy", "fulfillment": "3", "price": "2", "amount": "2",
		"turns": "2", "keywords": ["service"]},
	{"name": "Stone Guardian", "kind": "relic", "text": "Adjacent stalls +1 capacity.", "keywords": ["relic", "adjacent"]},
	{"name": "Shadow Puppets", "kind": "service", "need": "joy", "fulfillment": "*", "price": "3", "amount": "3",
		"turns": "2", "text": "Value equals guests in lane.", "street": "theatre",
		"keywords": ["service", "dynamic", "merge"]},
	{"name": "Red Bean", "kind": "product", "need": "food", "fulfillment": "2", "price": "1", "amount": "3",
		"turns": "1", "keywords": ["product"]},
	{"name": "Forge Ahead", "kind": "spell", "text": "Restock all stalls in a lane.", "keywords": ["spell", "restock"]},
	{"name": "Beast Call", "kind": "spell", "bold": "Instant.", "text": "Summon 2 hungry spirits.",
		"keywords": ["instant", "spell", "hungry"]},
]

## Card Anatomy Close-Up: Product with charms, Service with "*", Relic, Spell, Spell with Instant.
const ANATOMY: Array[int] = [0, 4, 3, 6, 7]
const ANATOMY_CAPTIONS: Array[String] = [
	"Product · charms", "Service · dynamic *", "Relic", "Spell", "Spell · Instant.",
]

## Uniform tooltip boxes: 1 bold header + 1 plain line each.
const KEYWORDS: Dictionary = {
	"product": ["Product Stall", "Sells from stock; restocks on a timer."],
	"service": ["Service Stall", "Holds guests for several turns."],
	"relic": ["Relic", "Placed on a slot; never serves guests."],
	"spell": ["Spell", "Cast once, then discarded."],
	"instant": ["Instant", "Resolves the moment it is played."],
	"fresh": ["Fresh", "+1 value while fully stocked."],
	"exotic": ["Exotic", "Guests pay +1 token here."],
	"adjacent": ["Adjacent", "The slots touching this one on the street."],
	"dynamic": ["Dynamic  *", "Value is recalculated every turn."],
	"restock": ["Restock", "Refill a stall to its full stock."],
	"hungry": ["Hungry Spirit", "A beast guest that only needs Food."],
}
const MERGE_LINE: String = "Play onto a matching stall to upgrade it."
## Street stall tier the Merge preview upgrades from (the Lane 1 stalls of the locked market).
const MERGE_FROM_TIER: Dictionary = {"tofu": 1, "theatre": 2}


static func is_stall(card: Dictionary) -> bool:
	return card.get("kind", "") in ["product", "service"]


## [[header, line], ...] for the hovered card's tooltip stack.
static func tooltip_rows(card: Dictionary) -> Array:
	var rows: Array = []
	for id: String in card.get("keywords", []):
		if id == "merge":
			var from_tier: int = MERGE_FROM_TIER.get(card.get("street", ""), 1)
			rows.append(["Merge → Tier %d" % (from_tier + 1), MERGE_LINE])
		elif KEYWORDS.has(id):
			rows.append(KEYWORDS[id])
	return rows
