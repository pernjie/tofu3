extends Control

## A shop Enhancement offering on the Hanafuda 5:8 grid: the same thick sumi-lacquer wrap as a
## card around a midnight-indigo plate with a rarity-coloured hairline, an "Enhancement"
## kicker, the name as a single shrink-to-fit serif title, the woodblock rule, the effect text
## and which stalls it applies to. Not a card (it is applied to one), so it has no art field.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const RARITY_COLORS: Dictionary = {
	"common": Color("b9aa95"),
	"rare": Color("6f9be0"),
	"epic": Color("b07ad8"),
	"legendary": Color("f0c454"),
}
const BODY_SIZE: float = 13.0
const BODY_MIN: float = 8.5
const BODY_LINES: int = 6

var enhancement: EnhancementDefinition = null:
	set(value):
		enhancement = value
		queue_redraw()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


## Player names of the stall types (operation models), in docs/glossary.md terms.
const MODEL_NAMES: Dictionary = {
	"product": "Stocked Stalls",
	"service": "Service Stalls",
	"bulk_service": "Crowds",
}


## Player names of the printed need types, in docs/glossary.md terms ("an Any stall" serves
## any need: Paper Offerings).
const NEED_NAMES: Dictionary = {
	"food": "Food",
	"joy": "Joy",
	"any": "Any",
}
## The noun when the enhancement fits every stall type.
const ANY_MODEL_NAME: String = "stalls"


## "(Stocked Stalls only)" style line, or "" when the enhancement fits any stall. A Crowd is a
## Service Stall too (it has the Crowd keyword), so "Service Stalls" covers Crowds, and a list
## that allows Service Stalls but not Crowds says so: "(Service Stalls only, not Crowds)".
## Need types lead: "(Food stalls only)", "(Joy Service Stalls only)".
static func applies_text(def: EnhancementDefinition) -> String:
	var models: Array = def.applicable_to.get("operation_models", [])
	var needs: Array = def.applicable_to.get("need_types", [])
	if models.is_empty() and needs.is_empty():
		return ""
	var names: Array[String] = []
	for model: String in MODEL_NAMES:
		if model in models and not (model == "bulk_service" and "service" in models):
			names.append(MODEL_NAMES[model])
	var subject := " / ".join(names) if not names.is_empty() else ANY_MODEL_NAME
	var need_names: Array[String] = []
	for need: String in NEED_NAMES:
		if need in needs:
			need_names.append(NEED_NAMES[need])
	if not need_names.is_empty():
		subject = "%s %s" % [" / ".join(need_names), subject]
	var key := "UI_SHOP_APPLIES_TO_NOT_CROWDS" if "service" in models and "bulk_service" not in models \
			else "UI_SHOP_APPLIES_TO"
	return String(TranslationServer.translate(key)).format({"models": subject})


func _draw() -> void:
	if enhancement == null or size.x < 24.0:
		return
	var s := size.x / Style.DESIGN_W
	var outer := Rect2(Vector2.ZERO, size)
	var hair: Color = RARITY_COLORS.get(enhancement.rarity, RARITY_COLORS["common"])
	Style.draw_cartouche(self, outer, Style.RADIUS * s, Style.SUMI, Style.SUMI, Color(0, 0, 0, 0), 1.0, 0.1, 0.0)
	var plate := outer.grow(-Style.WRAP * s)
	draw_rect(plate, Style.MIDNIGHT)
	draw_rect(plate, hair, false, maxf(Style.HAIR * s, 1.0))
	var cx := size.x * 0.5
	Style.draw_centered(self, "caps", tr("UI_SHOP_ENHANCEMENT"), Vector2(cx, 30.0 * s), roundi(9.5 * s), hair)
	var title_size := 18.0 * s
	var tw := Style.text_width("title", enhancement.get_display_name(), roundi(title_size))
	if tw > 120.0 * s:
		title_size = maxf(title_size * 120.0 * s / tw, 9.0 * s)
	Style.draw_centered(self, "title", enhancement.get_display_name(), Vector2(cx, 56.0 * s), roundi(title_size),
			Style.CHAMPAGNE)
	var rule := Color(Style.CHAMPAGNE, 0.5)
	draw_line(Vector2(20.0, 70.0) * s, Vector2(130.0, 70.0) * s, rule, maxf(0.9 * s, 0.8), true)
	draw_line(Vector2(24.0, 72.4) * s, Vector2(126.0, 72.4) * s, Color(rule, 0.34), maxf(0.55 * s, 0.5), true)
	var runs: Array = [[enhancement.get_description().replace("\n", " "), "body"]]
	var body := BODY_SIZE
	while body > BODY_MIN and Style.wrap_runs(runs, 118.0 * s, roundi(body * s)).size() > BODY_LINES:
		body -= 0.5
	Style.draw_runs(self, runs, cx, 130.0 * s, 118.0 * s, roundi(body * s), 15.5 * s * body / BODY_SIZE, Style.CREAM)
	var applies := applies_text(enhancement)
	if not applies.is_empty():
		Style.draw_centered(self, "body", applies, Vector2(cx, 212.0 * s), roundi(10.0 * s),
				Color(Style.CREAM, 0.6))
