extends Control
## The level's floating Edo Top HUD (docs/art-direction.md, "Floating Top HUD"). No backing
## strip: separate lacquer pieces float over the street and the ukiyo-e sky.
##
##   top-left    Reputation charm (shrine lantern) and Jade charm (jade teardrop), icon +
##               number only, after a small reserve for a future Hero portrait medallion
##   top-centre  one row on the charms' midline: the time-of-day dial (TimeOfDayDial) with its
##               "Night N" tag, and the clickable Arriving badge
##   top-right   the boss notice (HanafudaBossBadge: a tiny kōsatsu paper notice of the act's
##               boss, rolled at run start, shown on the Nights before the boss's Night so the
##               player can draft around it; hover for its needs and ability, click for its
##               card), then the corner gear (SystemMenuButton: the pause menu, like Esc)
##
## The dial's pointer walks the night: Dusk -> Midnight while the core guests arrive
## (NightProgress.guests_until_midnight()), then on to Dawn as the core guests leave the street
## (NightProgress.night_fraction()). Its tag reads "Night N" over "M to Midnight", then
## "Midnight"; strike_midnight() (EventBus.midnight_reached) pulses a moonlit halo round it.
## Hovering it shows the night's tooltip (turn, guests until Midnight, what Midnight does).
##
## Pure view: game.gd feeds the numbers in. Every piece shows a Hanafuda tooltip stack on
## hover; only the pieces take the mouse, the rest lets clicks through.

signal arriving_pressed
## The boss notice was clicked / tapped (game.gd opens the boss's full guest card).
signal boss_pressed
## The corner gear was clicked (game.gd opens the pause menu).
signal menu_pressed

const Charm = preload("res://src/ui/hanafuda/hanafuda_hud_charm.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")
const BossBadge = preload("res://src/ui/hanafuda/hanafuda_boss_badge.gd")

## Height of the top band the street camera keeps clear of stalls (720 px reference): the
## charms' tags and shadows (TOP_MARGIN + 42 px) plus a little air.
const SAFE_HEIGHT: float = 56.0
## Left reserve for the future Hero portrait medallion.
const HERO_RESERVE: float = 72.0
const TOP_MARGIN: float = 10.0
const CHARM_GAP: float = 10.0
## Right margin of the corner gear, and the gap between it and the boss notice.
const RIGHT_MARGIN: float = 16.0
const MENU_GAP: float = 12.0
## Tag height of the centre row's badges (the corner charms are 38).
const BADGE_HEIGHT: float = 30.0
const CLUSTER_GAP: float = 8.0
## The time-of-day dial's radius (it stays inside SAFE_HEIGHT).
const DIAL_RADIUS: float = 22.0

var _reputation: Charm
var _jade: Charm
var _dial: TimeOfDayDial
var _arriving: Charm
var _boss: BossBadge
var _menu: SystemMenuButton
var _tooltip: TooltipStack
var _progress: NightProgress = NightProgress.new()
## False until the first night progress arrives (the default snapshot would read as Midnight).
var _has_progress: bool = false
## EventBus.midnight_reached fired this night.
var _midnight_struck: bool = false
## Core guests still out when Midnight struck (the dial's Midnight -> Dawn span); -1 = not yet.
var _core_left_at_midnight: int = -1
var _night: int = 1
var _has_reputation: bool = false
var _hovered: Control = null


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = SAFE_HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reputation = _add_charm(Charm.new(), "ReputationCharm", "reputation")
	_jade = _add_charm(Charm.new(), "JadeCharm", "jade")
	_reputation.minimum_size_changed.connect(_layout_charms)
	_layout_charms()
	_dial = TimeOfDayDial.new()
	_dial.radius = DIAL_RADIUS
	_add_piece(_dial, "TimeOfDayDial")
	_arriving = Charm.new()
	_arriving.clickable = true
	_add_charm(_arriving, "ArrivingBadge", "arriving", BADGE_HEIGHT)
	_arriving.pressed.connect(func() -> void: arriving_pressed.emit())
	for piece: Control in [_dial, _arriving]:
		piece.minimum_size_changed.connect(_layout_cluster)
	resized.connect(_layout_cluster)
	_boss = BossBadge.new()
	_add_piece(_boss, "BossBadge")
	_boss.visible = false
	_boss.pressed.connect(func() -> void: boss_pressed.emit())
	_boss.minimum_size_changed.connect(_layout_corner)
	_menu = SystemMenuButton.new()
	add_child(_menu)
	_menu.pressed.connect(func() -> void: menu_pressed.emit())
	resized.connect(_layout_corner)
	_update_dial(false)
	_layout_cluster()
	_layout_corner()
	_tooltip = TooltipStack.new()
	_tooltip.name = "Tooltip"
	_tooltip.visible = false
	add_child(_tooltip)


# =============================================================================
# Data
# =============================================================================

## Reputation; a drop flickers the lantern.
func set_reputation(value: int) -> void:
	if _has_reputation and value < _reputation.value:
		_reputation.flash()
	_has_reputation = true
	_reputation.value = value
	_refresh_tooltip()


## Jade (the player's run currency; GameManager.tokens in code).
func set_jade(value: int) -> void:
	_jade.value = value
	_refresh_tooltip()


## Guests still queued to arrive tonight (BoardSystem.guest_queue).
func set_arriving(count: int) -> void:
	_arriving.value = count
	_refresh_tooltip()


func set_night(number: int) -> void:
	_night = number
	_boss.set_current_night(number)
	_layout_corner()
	_dial.set_night_number(number)
	_update_dial(false)
	_refresh_tooltip()


## The act's upcoming boss and its Night (null hides the notice; so does reaching that Night,
## set_night()).
func set_boss(boss: GuestDefinition, night: int) -> void:
	_boss.set_current_night(_night)
	_boss.set_boss(boss, night)
	_layout_corner()
	_refresh_tooltip()


## Live night progress: the dial's pointer moves on toward Midnight, then Dawn.
func set_night_progress(progress: NightProgress) -> void:
	_progress = progress
	_has_progress = true
	_update_dial(true)
	_refresh_tooltip()


## A new night begins: the dial snaps back to Dusk without animating.
func reset_night(progress: NightProgress) -> void:
	_progress = progress
	_has_progress = true
	_midnight_struck = false
	_core_left_at_midnight = -1
	_update_dial(false)
	_refresh_tooltip()


## EventBus.midnight_reached: a moonlit halo pulses round the dial.
func strike_midnight() -> void:
	_midnight_struck = true
	_dial.pulse()
	_update_dial(true)
	_refresh_tooltip()


# =============================================================================
# Queries (tests, UI smoke run)
# =============================================================================

func get_arriving_control() -> Control:
	return _arriving


func get_reputation_control() -> Control:
	return _reputation


func get_jade_control() -> Control:
	return _jade


## The time-of-day dial in the centre row.
func get_dial() -> TimeOfDayDial:
	return _dial


## The corner gear (opens the pause menu).
func get_menu_button() -> SystemMenuButton:
	return _menu


## The boss notice (hidden until set_boss() gives it a boss, and from the boss's Night on).
func get_boss_badge() -> BossBadge:
	return _boss


## Rows of the tooltip stack on screen ([[header, line], ...]; empty when hidden).
func get_tooltip_rows() -> Array:
	return _tooltip.rows() if _tooltip.visible else []


# =============================================================================
# Internals
# =============================================================================

func _add_charm(charm: Charm, node_name: String, kind: String, plaque_height: float = 38.0) -> Charm:
	charm.kind = kind
	charm.plaque_height = plaque_height
	_add_piece(charm, node_name)
	return charm


func _add_piece(piece: Control, node_name: String) -> void:
	piece.name = node_name
	add_child(piece)
	piece.hover_changed.connect(_on_hover.bind(piece))


func _layout_charms() -> void:
	if _reputation == null or _jade == null:
		return
	_reputation.position = Vector2(HERO_RESERVE, TOP_MARGIN)
	_jade.position = Vector2(HERO_RESERVE + _reputation.size.x + CHARM_GAP, TOP_MARGIN)


## Top-right corner: the gear at the edge, the boss notice left of it, both on the charms'
## midline, on whole pixels.
func _layout_corner() -> void:
	if _boss == null or _menu == null or _reputation == null:
		return
	var mid_y := _midline()
	_menu.size = _menu.custom_minimum_size
	_menu.position = Vector2(roundf(size.x - RIGHT_MARGIN - _menu.size.x), roundf(mid_y - _menu.size.y * 0.5))
	_boss.position = Vector2(roundf(_menu.position.x - MENU_GAP - _boss.size.x), roundf(mid_y - _boss.size.y * 0.5))
	if _hovered == _boss:
		_refresh_tooltip()


func _midline() -> float:
	return TOP_MARGIN + 2.0 + _reputation.plaque_height * 0.5


## The dial's pointer, its "Night N" tag and its caption from the night progress.
func _update_dial(animate: bool) -> void:
	if _dial == null:
		return
	_dial.title_text = _t("UI_HUD_NIGHT").format({"night": _night})
	if not _has_progress:
		_dial.caption_text = ""
		_dial.set_progress(0.0, false)
		_layout_cluster()
		return
	var midnight := _midnight_struck or _progress.is_midnight()
	if midnight and _core_left_at_midnight < 0:
		_core_left_at_midnight = _progress.core_left
	var until := _progress.guests_until_midnight()
	_dial.caption_text = _t("UI_HUD_MIDNIGHT") if midnight \
		else _t("UI_HUD_TO_MIDNIGHT").format({"count": until})
	_dial.set_progress(_progress.night_fraction(maxi(_core_left_at_midnight, 0)), animate)
	_layout_cluster()  # the tag may have changed width


## Centre row: [dial + Night N] [Arriving], centred on screen, every piece centred on the
## corner charms' midline, on whole pixels.
func _layout_cluster() -> void:
	if _dial == null or _arriving == null:
		return
	var total := _dial.size.x + CLUSTER_GAP + _arriving.size.x
	var mid_y := _midline()
	var x := roundf((size.x - total) * 0.5)
	for piece: Control in [_dial, _arriving]:
		piece.position = Vector2(x, roundf(mid_y - piece.size.y * 0.5))
		x += piece.size.x + CLUSTER_GAP
	if _hovered != null:
		_refresh_tooltip()


func _on_hover(on: bool, piece: Control) -> void:
	if on:
		_hovered = piece
	elif _hovered == piece:
		_hovered = null
	_refresh_tooltip()


func _refresh_tooltip() -> void:
	if _tooltip == null:
		return
	if _hovered != null and not _hovered.visible:
		_hovered = null  # the countdown hid under the mouse
	var rows := _rows_for(_hovered)
	_tooltip.visible = not rows.is_empty()
	if rows.is_empty():
		return
	_tooltip.set_rows(rows)
	var rect := Rect2(_hovered.get_global_rect().position - get_global_rect().position, _hovered.size)
	_tooltip.place_below(rect, Rect2(Vector2.ZERO, get_viewport_rect().size))


func _rows_for(piece: Control) -> Array:
	if piece == null:
		return []
	if piece == _reputation:
		return [
			["Reputation", "Each guest left wanting costs 1 Reputation."],
			["At 0 Reputation", "The run ends."],
		]
	if piece == _jade:
		return [
			["Jade", "Spend in the Shop between nights."],
			["Earned each night", "Hosting a night pays Jade; flawless nights pay more."],
		]
	if piece == _arriving:
		return [
			["Arriving · %d" % _arriving.value, "Guests still to come tonight."],
			["Click to see who", "Opens the arriving guests (Tab)."],
		]
	if piece == _dial:
		return _night_rows()
	if piece == _boss:
		return _boss.get_tooltip_rows()
	return []


func _night_rows() -> Array:
	var until := _progress.guests_until_midnight()
	var status := _t("UI_HUD_MIDNIGHT_ACTIVE")
	if until > 0:
		status = _t("UI_HUD_GUESTS_UNTIL_MIDNIGHT" if until > 1 else "UI_HUD_GUEST_UNTIL_MIDNIGHT").format({"count": until})
	return [
		[_t("UI_HUD_NIGHT_TURN").format({"night": _night, "turn": _progress.turn}), status],
		[_t("UI_HUD_MIDNIGHT"), _t("UI_HUD_MIDNIGHT_LINE")],
	]


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))
