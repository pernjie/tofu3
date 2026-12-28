extends Control

## Hero Select: Start -> pick a hero -> Begin starts the run (LevelFlowManager.start_new_run).
##
## Lists every hero in data/heroes/ in select_order (RunProgression.get_selectable_heroes()),
## so a new hero JSON drops in with no code change. The first hero is selected on open. The
## details panel shows the selected hero's name, description, starting stats (Reputation,
## Jade, opening hand), starting deck and the shop cards only that hero can find. All text
## comes from locales/en.csv (the summary helpers below are static so tests can read them).

@onready var title_label: Label = $VBoxContainer/TitleLabel
@onready var hero_list: HBoxContainer = $VBoxContainer/HeroList
@onready var name_label: Label = $VBoxContainer/DetailsPanel/MarginContainer/Details/NameLabel
@onready var description_label: Label = $VBoxContainer/DetailsPanel/MarginContainer/Details/DescriptionLabel
@onready var stats_label: Label = $VBoxContainer/DetailsPanel/MarginContainer/Details/StatsLabel
@onready var deck_label: Label = $VBoxContainer/DetailsPanel/MarginContainer/Details/DeckLabel
@onready var hero_cards_label: Label = $VBoxContainer/DetailsPanel/MarginContainer/Details/HeroCardsLabel
@onready var back_button: Button = $VBoxContainer/ButtonContainer/BackButton
@onready var begin_button: Button = $VBoxContainer/ButtonContainer/BeginButton

## Hero id -> its toggle button in the hero list (Hero Select order).
var hero_buttons: Dictionary = {}
var selected_hero_id: String = ""

var _heroes: Array[HeroDefinition] = []
var _button_group: ButtonGroup = ButtonGroup.new()


func _ready() -> void:
	title_label.text = tr("UI_HERO_SELECT_TITLE")
	back_button.text = tr("UI_HERO_SELECT_BACK")
	begin_button.text = tr("UI_HERO_SELECT_BEGIN")
	back_button.pressed.connect(_on_back_pressed)
	begin_button.pressed.connect(_on_begin_pressed)

	_heroes = RunProgression.get_selectable_heroes()
	for hero in _heroes:
		var button := Button.new()
		button.name = "Hero_%s" % hero.id
		button.text = hero.get_display_name()
		button.toggle_mode = true
		button.button_group = _button_group
		button.custom_minimum_size = Vector2(160, 44)
		button.toggled.connect(_on_hero_toggled.bind(hero.id))
		hero_list.add_child(button)
		hero_buttons[hero.id] = button
	begin_button.disabled = _heroes.is_empty()
	if not _heroes.is_empty():
		select_hero(_heroes[0].id)
	begin_button.grab_focus()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		_on_back_pressed()
		get_viewport().set_input_as_handled()


func select_hero(hero_id: String) -> void:
	## Select a hero (its button turns on) and show its details.
	var hero := _find_hero(hero_id)
	if hero == null:
		return
	selected_hero_id = hero_id
	(hero_buttons[hero_id] as Button).set_pressed_no_signal(true)
	name_label.text = hero.get_display_name()
	description_label.text = hero.get_description()
	description_label.visible = not description_label.text.is_empty()
	stats_label.text = stats_text(hero)
	deck_label.text = "%s\n%s" % [deck_title(hero), "\n".join(deck_lines(hero))]
	var hero_cards := hero_card_names(hero.id)
	hero_cards_label.visible = not hero_cards.is_empty()
	hero_cards_label.text = tr("UI_HERO_SHOP_CARDS").format({"cards": ", ".join(hero_cards)})


# =============================================================================
# Summary text (static: also read by tests)
# =============================================================================

static func stats_text(hero: HeroDefinition) -> String:
	## "Reputation 10 · Jade 10 · Opening hand 3" (GameManager.start_run reads the same keys).
	return _t("UI_HERO_STATS").format({
		"reputation": int(hero.starting_stats.get("reputation", 10)),
		"jade": int(hero.starting_stats.get("tokens", 10)),
		"hand": hero.opening_hand_size,
	})


static func deck_size(hero: HeroDefinition) -> int:
	var total := 0
	for entry in hero.starting_deck:
		total += int(entry.get("count", 1))
	return total


static func deck_title(hero: HeroDefinition) -> String:
	return _t("UI_HERO_DECK_TITLE").format({"count": deck_size(hero)})


static func deck_lines(hero: HeroDefinition) -> Array[String]:
	## One line per starting_deck entry, in data order: "Barley Tea ×3".
	var lines: Array[String] = []
	for entry in hero.starting_deck:
		var card_id: String = entry.get("card_id", "")
		var card_def := ContentRegistry.get_card_definition(card_id)
		var card_name: String = card_def.get_display_name() if card_def else card_id
		lines.append(_t("UI_HERO_DECK_ENTRY").format({
			"name": card_name, "count": int(entry.get("count", 1))}))
	return lines


static func hero_card_names(hero_id: String) -> Array[String]:
	## Display names of the shop cards only this hero can find (ShopSystem.get_hero_cards).
	var names: Array[String] = []
	for card_def in ShopSystem.get_hero_cards(hero_id):
		names.append(card_def.get_display_name())
	return names


# =============================================================================
# Internals
# =============================================================================

func _find_hero(hero_id: String) -> HeroDefinition:
	for hero in _heroes:
		if hero.id == hero_id:
			return hero
	return null


func _on_hero_toggled(pressed: bool, hero_id: String) -> void:
	if pressed:
		select_hero(hero_id)


func _on_back_pressed() -> void:
	LevelFlowManager.show_start_screen()


func _on_begin_pressed() -> void:
	if not selected_hero_id.is_empty():
		LevelFlowManager.start_new_run(selected_hero_id)


static func _t(key: String) -> String:
	## locales/en.csv text for key (TranslationServer returns a StringName).
	return String(TranslationServer.translate(key))
