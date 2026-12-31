class_name HubGuestView
extends HubPopup

## The Hub's upcoming Guests view: the coming Night's guests as guest cards, then, as the LAST
## entry, the act's boss in a crimson-and-gold boss frame with a "Night N Boss" kicker over its
## guest card (name, needs, ability). Hovering the boss shows the same rows the Night HUD's
## Boss pill does (BossBadge.tooltip_rows: needs and Coins, each ability, the drafting hint);
## clicking it asks for its full card (boss_pressed). On the boss's own Night the boss is not
## listed twice: the preview's copy becomes the boss entry.

signal boss_pressed(boss: GuestDefinition)

const BossBadge = preload("res://src/ui/hanafuda/hanafuda_boss_badge.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")
const BOSS_FILL: Color = Color("3a1219")
const BOSS_RIM: Color = Color("e0b25a")
const BOSS_KICKER: Color = Color("f0d28c")
## Guest cards are shown a little smaller than CardDisplay's default so two rows (the guests,
## then the boss in its frame) fit the popup without scrolling.
const CARD_SCALE: float = 0.85

var close_button: Button
## The boss entry (null without an act boss).
var boss_entry: PanelContainer = null

var _card_display_scene: PackedScene = preload("res://src/ui/components/card_display.tscn")
var _boss: GuestDefinition = null
var _boss_night: int = 0
var _tooltip: TooltipStack


func _init() -> void:
	super._init()
	name = "GuestView"
	close_button = add_footer_button("CloseButton", OverlayTheme.ButtonKind.LACQUER)
	close_button.pressed.connect(close)
	_tooltip = TooltipStack.new()
	_tooltip.name = "BossTooltip"
	_tooltip.visible = false
	add_child(_tooltip)


func _ready() -> void:
	close_button.text = tr("UI_HUB_CLOSE")


## `guests`: the coming Night's guests (GuestDefinitions, RunProgression.get_guest_preview);
## `boss` / `boss_night`: the act's boss and its Night (null = no boss entry).
func open_guests(guests: Array, boss: GuestDefinition, boss_night: int) -> void:
	_boss = boss
	_boss_night = boss_night
	clear_entries()
	boss_entry = null
	_tooltip.visible = false
	title_label.text = tr("UI_HUB_GUESTS_TITLE").format({"count": guests.size()})
	for guest_def: GuestDefinition in regular_guests(guests, boss):
		var card := _card_display_scene.instantiate() as CardDisplay
		flow.add_child(card)
		card.set_display_scale(CARD_SCALE)
		card.setup_unit(guest_def)
	if boss:
		boss_entry = _make_boss_entry(boss, boss_night)
		flow.add_child(boss_entry)
		var boss_card := boss_entry.get_node("Column/BossCard") as CardDisplay
		boss_card.set_display_scale(CARD_SCALE)
		boss_card.setup_unit(boss)
	open()


func close() -> void:
	_tooltip.visible = false
	super.close()


## The guests listed before the boss entry: `guests` without the act boss itself.
static func regular_guests(guests: Array, boss: GuestDefinition) -> Array:
	var out: Array = []
	for guest_def: GuestDefinition in guests:
		if boss == null or guest_def != boss:
			out.append(guest_def)
	return out


## Rows of the boss tooltip on screen (empty when hidden).
func get_boss_tooltip_rows() -> Array:
	return _tooltip.rows() if _tooltip.visible else []


func _make_boss_entry(boss: GuestDefinition, night: int) -> PanelContainer:
	var entry := PanelContainer.new()
	entry.name = "BossEntry"
	entry.mouse_filter = Control.MOUSE_FILTER_STOP
	entry.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var frame := OverlayTheme.tinted_panel_style(BOSS_FILL, BOSS_RIM, 3, 8.0)
	frame.shadow_color = Color(0.85, 0.25, 0.15, 0.35)
	frame.shadow_size = 10
	entry.add_theme_stylebox_override("panel", frame)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_theme_constant_override("separation", 6)
	entry.add_child(column)
	var kicker := OverlayTheme.make_label(tr("UI_BOSS_BADGE_KICKER").format({"night": night}).to_upper(), "caps", 13,
			BOSS_KICKER)
	kicker.name = "Kicker"
	kicker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	kicker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(kicker)
	# Scaled and filled by open_guests once in the tree (CardDisplay's nodes are @onready).
	var card := _card_display_scene.instantiate() as CardDisplay
	card.name = "BossCard"
	column.add_child(card)
	entry.mouse_entered.connect(_on_boss_hover.bind(true))
	entry.mouse_exited.connect(_on_boss_hover.bind(false))
	entry.gui_input.connect(_on_boss_input)
	return entry


func _on_boss_hover(hovered: bool) -> void:
	var rows := BossBadge.tooltip_rows(_boss, _boss_night) if hovered and boss_entry else []
	_tooltip.visible = not rows.is_empty()
	if rows.is_empty():
		return
	_tooltip.set_rows(rows)
	var rect := Rect2(boss_entry.get_global_rect().position - get_global_rect().position, boss_entry.size)
	_tooltip.place_beside(rect, Rect2(Vector2.ZERO, size))


func _on_boss_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT and _boss:
		accept_event()
		boss_pressed.emit(_boss)
