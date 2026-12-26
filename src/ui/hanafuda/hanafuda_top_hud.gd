extends Control
## The level's floating Edo Top HUD (docs/art-direction.md, "Floating Top HUD"). No backing
## strip: separate lacquer pieces float over the street and the ukiyo-e sky.
##
##   top-left    Reputation charm (shrine lantern) and Jade charm (jade teardrop), icon +
##               number only, after a small reserve for a future Hero portrait medallion
##   top-centre  one row on the charms' midline: the "Night N" stamp, the clickable Arriving
##               badge and the Midnight badge (crescent countdown, then the Full Moon seal)
##   top-right   open sky
##
## Pure view: game.gd feeds the numbers in. Every piece shows a Hanafuda tooltip stack on
## hover; only the pieces take the mouse, the rest lets clicks through.

signal arriving_pressed

const Charm = preload("res://src/ui/hanafuda/hanafuda_hud_charm.gd")
const MidnightBadge = preload("res://src/ui/hanafuda/hanafuda_midnight_badge.gd")
const NightStamp = preload("res://src/ui/hanafuda/hanafuda_night_stamp.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")

## Height of the top band the street camera keeps clear of stalls (720 px reference): the
## charms' tags and shadows (TOP_MARGIN + 42 px) plus a little air.
const SAFE_HEIGHT: float = 56.0
## Left reserve for the future Hero portrait medallion.
const HERO_RESERVE: float = 72.0
const TOP_MARGIN: float = 10.0
const CHARM_GAP: float = 10.0
## Tag height of the centre row's badges (the corner charms are 38).
const BADGE_HEIGHT: float = 30.0
const CLUSTER_GAP: float = 8.0

var _reputation: Charm
var _jade: Charm
var _stamp: NightStamp
var _arriving: Charm
var _midnight: MidnightBadge
var _tooltip: TooltipStack
var _progress: NightProgress = NightProgress.new()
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
	_stamp = NightStamp.new()
	_add_piece(_stamp, "NightStamp")
	_arriving = Charm.new()
	_arriving.clickable = true
	_add_charm(_arriving, "ArrivingBadge", "arriving", BADGE_HEIGHT)
	_arriving.pressed.connect(func() -> void: arriving_pressed.emit())
	_midnight = MidnightBadge.new()
	_add_charm(_midnight, "MidnightBadge", "midnight", BADGE_HEIGHT)
	for piece: Control in [_stamp, _arriving, _midnight]:
		piece.minimum_size_changed.connect(_layout_cluster)
	resized.connect(_layout_cluster)
	_layout_cluster()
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


## Guests still queued to arrive tonight.
func set_arriving(count: int) -> void:
	_arriving.value = count
	_refresh_tooltip()


func set_night(number: int) -> void:
	_stamp.night = number
	_refresh_tooltip()


## Live night progress: the Midnight countdown, or the Full Moon once Midnight fires.
func set_night_progress(progress: NightProgress) -> void:
	_progress = progress
	_midnight.set_progress(progress)
	_refresh_tooltip()


## A new night begins: the Midnight badge snaps to its countdown.
func reset_night(progress: NightProgress) -> void:
	_progress = progress
	_midnight.reset(progress)
	_refresh_tooltip()


## EventBus.midnight_reached: the Full Moon seal blooms.
func strike_midnight() -> void:
	_midnight.strike_midnight()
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


func get_night_stamp() -> NightStamp:
	return _stamp


func get_midnight_badge() -> MidnightBadge:
	return _midnight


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


## Centre row: [Night N] [Arriving] [Midnight], centred on screen, every tag centred on the
## corner charms' midline, on whole pixels.
func _layout_cluster() -> void:
	if _midnight == null:
		return
	var pieces: Array[Control] = [_stamp, _arriving, _midnight]
	var total := CLUSTER_GAP * (pieces.size() - 1)
	for piece in pieces:
		total += piece.size.x
	var mid_y := TOP_MARGIN + 2.0 + _reputation.plaque_height * 0.5
	var x := roundf((size.x - total) * 0.5)
	for piece in pieces:
		piece.position = Vector2(x, roundf(mid_y - piece.size.y * 0.5))
		x += piece.size.x + CLUSTER_GAP


func _on_hover(on: bool, piece: Control) -> void:
	if on:
		_hovered = piece
	elif _hovered == piece:
		_hovered = null
	_refresh_tooltip()


func _refresh_tooltip() -> void:
	if _tooltip == null:
		return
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
	if piece == _midnight or piece == _stamp:
		return _night_rows()
	return []


func _night_rows() -> Array:
	var header := "Night %d · Turn %d" % [_stamp.night, _progress.turn]
	var until := _progress.guests_until_midnight()
	if until > 0:
		return [
			[header, "%d %s until Midnight" % [until, "guest" if until == 1 else "guests"]],
			["Midnight", "Midnight effects trigger; the Parade's Beasts arrive each turn."],
		]
	return [
		[header, "Midnight active"],
		["Midnight", "Midnight effects are on; the Parade's Beasts arrive each turn."],
	]
