extends Control

## Run End: one screen for every way a run ends (LevelFlowManager routes victory, defeat and
## Abandon Run here), in two moods driven by the run's RunStats outcome:
##
##   win                 "Dawn Breaks": the golden sunrise backdrop (run_end_win) with subtle
##                       fireworks; warm washi paper in a vermilion lacquer frame with gold
##                       trim (WashiPanel), vermilion-ink header, sumi text, jade accent
##   loss / abandoned    "Night Falls" / "Run Abandoned": the dim ink-wash backdrop
##                       (run_end_loss); paper in a sumi-indigo lacquer frame with pewter
##                       trim, everything in sumi ink, so it reads clearly on the dark street
##
## The summary (no score) comes from LevelFlowManager.run_stats and the run's deck: Nights
## Reached and Hosted, Jade Earned, Guests Ascended and Drifted Back, the Best Stall, and the
## Final Deck as a strip of hanafuda-framed chips (name and count; the pip is the rarity).
## New Run opens Hero Select; Title returns to the Title screen. Set `stats` / `deck` before
## the node enters the tree to show something else (tests); otherwise it reads the live run.

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const Sparkles = preload("res://src/ui/screens/run_end/run_end_sparkles.gd")

const HEADER_KEYS: Dictionary = {
	RunStats.OUTCOME_WIN: "UI_RUN_END_WIN",
	RunStats.OUTCOME_LOSS: "UI_RUN_END_LOSS",
	RunStats.OUTCOME_ABANDONED: "UI_RUN_END_ABANDONED",
}
## Per mood: the WashiPanel look, header ink, row label / value ink, accent (Jade Earned).
const MOODS: Dictionary = {
	&"win": {
		"look": &"win", "header": Color("8f2216"), "label": Color("3a2c2a"), "value": Color("171014"),
		"accent": Color("23684f"), "rule": Color(0.56, 0.2, 0.12, 0.55),
	},
	&"loss": {
		"look": &"loss", "header": Color("171014"), "label": Color("3a3440"), "value": Color("171014"),
		"accent": Color("23684f"), "rule": Color(0.09, 0.06, 0.08, 0.45),
	},
}
const RARITY_COLORS: Dictionary = {
	"common": Color("b9aa95"), "rare": Color("4f7fd0"), "epic": Color("9a5cc8"), "legendary": Color("e0a630"),
}
const KIND_ORDER: Array[String] = ["product", "service", "relic", "spell", "imp"]
const PANEL_WIDTH: float = 620.0
const DECK_HEIGHT: float = 76.0

## The run to summarise (default: LevelFlowManager.run_stats and the current run's deck).
var stats: RunStats = null
var deck: Array[CardInstance] = []
var outcome: StringName = RunStats.OUTCOME_LOSS

var backdrop: ScreenBackdropProvider
var sparkles: Control = null
## The washi-and-lacquer summary panel.
var panel: WashiPanel
var header_label: Label
var deck_title_label: Label
var deck_flow: HFlowContainer
var new_run_button: Button
var title_button: Button
## Summary row key (UI_RUN_END_*) -> its value Label.
var value_labels: Dictionary = {}


func _ready() -> void:
	if stats == null:
		stats = LevelFlowManager.run_stats
		if GameManager.current_run:
			deck = GameManager.current_run.deck
	outcome = stats.outcome if HEADER_KEYS.has(stats.outcome) else RunStats.OUTCOME_LOSS
	var won := is_win()
	backdrop = ScreenRouter.create_backdrop(
			ScreenBackdropProvider.MOOD_RUN_END_WIN if won else ScreenBackdropProvider.MOOD_RUN_END_LOSS)
	backdrop.name = "Backdrop"
	add_child(backdrop)
	if won:
		sparkles = Sparkles.new()
		sparkles.name = "Sparkles"
		add_child(sparkles)
	_build_panel(MOODS[&"win" if won else &"loss"])
	new_run_button.grab_focus()


func is_win() -> bool:
	return outcome == RunStats.OUTCOME_WIN


# =============================================================================
# Summary (static: also read by tests)
# =============================================================================

## [[label key, value text], ...] in display order.
static func summary_rows(run_stats: RunStats) -> Array:
	return [
		["UI_RUN_END_NIGHTS_REACHED", str(run_stats.nights_reached)],
		["UI_RUN_END_NIGHTS_HOSTED", str(run_stats.nights_survived)],
		["UI_RUN_END_JADE_EARNED", str(run_stats.total_jade_earned)],
		["UI_RUN_END_ASCENDED", str(run_stats.guests_ascended)],
		["UI_RUN_END_DRIFTED_BACK", str(run_stats.guests_drifted_back)],
		["UI_RUN_END_BEST_STALL", best_stall_text(run_stats)],
	]


## "Barley Tea · 12 served", or "—" when no stall served anyone.
static func best_stall_text(run_stats: RunStats) -> String:
	if run_stats.best_stall_id.is_empty() or run_stats.best_stall_serves <= 0:
		return _t("UI_RUN_END_NONE")
	var def := ContentRegistry.get_definition("stalls", run_stats.best_stall_id)
	var stall_name: String = def.get_display_name() if def else run_stats.best_stall_id
	return _t("UI_RUN_END_BEST_STALL_VALUE").format({"name": stall_name, "count": run_stats.best_stall_serves})


## The deck's cards still in it, one entry per definition: [{"def", "count"}, ...], stalls
## first, then relics and spells, each by name.
static func deck_entries(cards: Array[CardInstance]) -> Array[Dictionary]:
	var by_id: Dictionary = {}
	var order: Array[String] = []
	for card in cards:
		if card == null or card.location == CardInstance.Location.REMOVED:
			continue
		var id := card.definition.id
		if not by_id.has(id):
			by_id[id] = {"def": card.definition, "count": 0}
			order.append(id)
		by_id[id]["count"] += 1
	var entries: Array[Dictionary] = []
	for id in order:
		entries.append(by_id[id])
	entries.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ka := KIND_ORDER.find(_kind(a["def"]))
		var kb := KIND_ORDER.find(_kind(b["def"]))
		if ka != kb:
			return ka < kb
		return (a["def"] as CardDefinition).get_display_name() < (b["def"] as CardDefinition).get_display_name())
	return entries


static func deck_count(entries: Array[Dictionary]) -> int:
	var total := 0
	for entry in entries:
		total += int(entry["count"])
	return total


# =============================================================================
# Layout
# =============================================================================

func _build_panel(mood: Dictionary) -> void:
	var center := CenterContainer.new()
	center.name = "Center"
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	panel = WashiPanel.new()
	panel.name = "Panel"
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	panel.set_look(mood["look"])
	center.add_child(panel)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 14)
	panel.add_child(column)
	header_label = OverlayTheme.make_label(tr(HEADER_KEYS[outcome]), "display", 44, mood["header"])
	header_label.name = "HeaderLabel"
	header_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	column.add_child(header_label)
	column.add_child(_make_rule(mood["rule"]))
	column.add_child(_build_stats(mood))
	var entries := deck_entries(deck)
	deck_title_label = OverlayTheme.make_label(tr("UI_RUN_END_FINAL_DECK").format({"count": deck_count(entries)}),
			"bold", 18, mood["label"])
	deck_title_label.name = "DeckTitle"
	column.add_child(deck_title_label)
	column.add_child(_build_deck_strip(entries))
	column.add_child(_build_buttons())


func _build_stats(mood: Dictionary) -> GridContainer:
	var grid := GridContainer.new()
	grid.name = "Stats"
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	for row: Array in summary_rows(stats):
		var key: String = row[0]
		var name_label := OverlayTheme.make_label(tr(key), "body", 18, mood["label"])
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grid.add_child(name_label)
		var value_color: Color = mood["accent"] if key == "UI_RUN_END_JADE_EARNED" else mood["value"]
		var value := OverlayTheme.make_label(row[1], "display", 21, value_color)
		value.name = key.trim_prefix("UI_RUN_END_").to_pascal_case()
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		value.custom_minimum_size.x = 60.0
		grid.add_child(value)
		value_labels[key] = value
	return grid


func _build_deck_strip(entries: Array[Dictionary]) -> ScrollContainer:
	var scroll := ScrollContainer.new()
	scroll.name = "DeckScroll"
	scroll.custom_minimum_size = Vector2(0.0, DECK_HEIGHT)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	deck_flow = HFlowContainer.new()
	deck_flow.name = "DeckFlow"
	deck_flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_flow.add_theme_constant_override("h_separation", 8)
	deck_flow.add_theme_constant_override("v_separation", 8)
	scroll.add_child(deck_flow)
	for entry in entries:
		deck_flow.add_child(_make_chip(entry["def"], int(entry["count"])))
	return scroll


## A hanafuda-framed chip: the card's frame colours, a rarity pip, "Name ×N".
func _make_chip(def: CardDefinition, count: int) -> PanelContainer:
	var frame := Style.frame_for(_kind(def))
	var chip := PanelContainer.new()
	chip.name = "Chip_%s" % def.id
	var box := StyleBoxFlat.new()
	box.bg_color = frame["plate"]
	box.border_color = frame["rule"]
	box.set_border_width_all(2)
	box.set_corner_radius_all(4)
	box.content_margin_left = 10.0
	box.content_margin_right = 12.0
	box.content_margin_top = 5.0
	box.content_margin_bottom = 5.0
	chip.add_theme_stylebox_override("panel", box)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 7)
	chip.add_child(row)
	var pip := Control.new()
	pip.custom_minimum_size = Vector2(10.0, 10.0)
	pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var rarity: Color = RARITY_COLORS.get(def.rarity, RARITY_COLORS["common"])
	pip.draw.connect(func() -> void:
		pip.draw_circle(pip.size * 0.5, 4.5, rarity, true, -1.0, true)
		pip.draw_circle(pip.size * 0.5, 4.5, Style.SUMI, false, 1.0, true))
	row.add_child(pip)
	var label := OverlayTheme.make_label(tr("UI_RUN_END_DECK_ENTRY").format({"name": def.get_display_name(),
			"count": count}), "bold", 15, frame["title"])
	row.add_child(label)
	return chip


func _build_buttons() -> HBoxContainer:
	var row := HBoxContainer.new()
	row.name = "Buttons"
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 24)
	new_run_button = OverlayTheme.make_button("NewRunButton", tr("UI_RUN_END_NEW_RUN"),
			OverlayTheme.ButtonKind.JADE if is_win() else OverlayTheme.ButtonKind.CRIMSON, Vector2(190.0, 48.0))
	title_button = OverlayTheme.make_button("TitleButton", tr("UI_RUN_END_TITLE"), OverlayTheme.ButtonKind.LACQUER,
			Vector2(190.0, 48.0))
	new_run_button.pressed.connect(_on_new_run_pressed)
	title_button.pressed.connect(_on_title_pressed)
	row.add_child(new_run_button)
	row.add_child(title_button)
	return row


func _make_rule(color: Color) -> Control:
	var rule := Control.new()
	rule.custom_minimum_size = Vector2(0.0, 6.0)
	rule.draw.connect(func() -> void:
		var w := rule.size.x
		rule.draw_line(Vector2(w * 0.12, 1.0), Vector2(w * 0.88, 1.0), color, 1.2, true)
		rule.draw_line(Vector2(w * 0.16, 4.0), Vector2(w * 0.84, 4.0), Color(color, color.a * 0.6), 0.8, true))
	return rule


func _on_new_run_pressed() -> void:
	LevelFlowManager.show_hero_select()


func _on_title_pressed() -> void:
	LevelFlowManager.show_start_screen()


static func _kind(def: CardDefinition) -> String:
	if def is StallDefinition:
		return "product" if (def as StallDefinition).operation_model == "product" else "service"
	if def is RelicDefinition:
		return "relic"
	if def is ImpDefinition:
		return "imp"
	return "spell"


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))
