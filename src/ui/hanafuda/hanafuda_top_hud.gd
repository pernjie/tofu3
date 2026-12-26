extends Control
## The level's floating Edo Top HUD (docs/art-direction.md, "Floating Top HUD"). No backing
## strip: separate lacquer pieces float over the street and the ukiyo-e sky.
##
##   top-left    Reputation charm (shrine lantern) and Jade charm (jade teardrop), icon +
##               number only, after a small reserve for a future Hero portrait medallion
##   top-centre  the Night & Midnight Moon Arc with its "Night N" stamp and the clickable
##               Arriving badge
##   top-right   open sky
##
## Pure view: game.gd feeds the numbers in. Every piece shows a Hanafuda tooltip stack on
## hover; only the charms, the arc and the badge take the mouse, the rest lets clicks through.

signal arriving_pressed

const Charm = preload("res://src/ui/hanafuda/hanafuda_hud_charm.gd")
const MoonArc = preload("res://src/ui/hanafuda/hanafuda_moon_arc.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")

## Height of the top band the street camera keeps clear of stalls (720 px reference).
const SAFE_HEIGHT: float = 64.0
## Left reserve for the future Hero portrait medallion.
const HERO_RESERVE: float = 72.0
const TOP_MARGIN: float = 10.0
const CHARM_GAP: float = 10.0

var _reputation: Charm
var _jade: Charm
var _arc: MoonArc
var _tooltip: TooltipStack
var _progress: NightProgress = NightProgress.new()
var _has_reputation: bool = false
## Pieces under the mouse, last entered last (the badge sits inside the arc); the last one
## shows its tooltip.
var _hover_stack: Array[Control] = []


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	offset_bottom = SAFE_HEIGHT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_reputation = _add_charm("ReputationCharm", "reputation")
	_jade = _add_charm("JadeCharm", "jade")
	_reputation.minimum_size_changed.connect(_layout_charms)
	_layout_charms()
	_arc = MoonArc.new()
	_arc.name = "MoonArc"
	add_child(_arc)
	_arc.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_arc.offset_left = -MoonArc.ARC_SIZE.x * 0.5
	_arc.offset_right = MoonArc.ARC_SIZE.x * 0.5
	_arc.offset_top = 0.0
	_arc.offset_bottom = MoonArc.ARC_SIZE.y
	_arc.hover_changed.connect(_on_hover.bind(_arc))
	var badge := _arc.get_arriving_badge()
	badge.hover_changed.connect(_on_hover.bind(badge))
	badge.pressed.connect(func() -> void: arriving_pressed.emit())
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
	_arc.get_arriving_badge().value = count
	_refresh_tooltip()


func set_night(number: int) -> void:
	_arc.night = number
	_refresh_tooltip()


func set_night_progress(progress: NightProgress) -> void:
	_progress = progress
	_arc.set_progress(progress)
	_refresh_tooltip()


## A new night begins: the Moon starts at Dusk without sliding back.
func reset_night(progress: NightProgress) -> void:
	_progress = progress
	_arc.reset(progress)
	_refresh_tooltip()


## EventBus.midnight_reached: the Moon blooms and the Midnight bell lights.
func strike_midnight() -> void:
	_arc.strike_midnight()
	_refresh_tooltip()


# =============================================================================
# Queries (tests, UI smoke run)
# =============================================================================

func get_arriving_control() -> Control:
	return _arc.get_arriving_badge()


func get_reputation_control() -> Control:
	return _reputation


func get_jade_control() -> Control:
	return _jade


func get_moon_arc() -> MoonArc:
	return _arc


## Rows of the tooltip stack on screen ([[header, line], ...]; empty when hidden).
func get_tooltip_rows() -> Array:
	return _tooltip.rows() if _tooltip.visible else []


# =============================================================================
# Internals
# =============================================================================

func _add_charm(node_name: String, kind: String) -> Charm:
	var charm := Charm.new()
	charm.name = node_name
	charm.kind = kind
	add_child(charm)
	charm.hover_changed.connect(_on_hover.bind(charm))
	return charm


func _layout_charms() -> void:
	if _reputation == null or _jade == null:
		return
	_reputation.position = Vector2(HERO_RESERVE, TOP_MARGIN)
	_jade.position = Vector2(HERO_RESERVE + _reputation.size.x + CHARM_GAP, TOP_MARGIN)


func _on_hover(on: bool, piece: Control) -> void:
	_hover_stack.erase(piece)
	if on:
		_hover_stack.append(piece)
	_refresh_tooltip()


func _refresh_tooltip() -> void:
	if _tooltip == null:
		return
	var hovered: Control = _hover_stack.back() if not _hover_stack.is_empty() else null
	var rows := _rows_for(hovered)
	_tooltip.visible = not rows.is_empty()
	if rows.is_empty():
		return
	_tooltip.set_rows(rows)
	var origin := get_global_rect().position
	var rect := Rect2(hovered.get_global_rect().position - origin, hovered.size)
	if hovered == _arc:
		# Anchor under the arc's stamp row rather than the full arc rect.
		rect = Rect2(rect.position + Vector2(0.0, rect.size.y - 8.0), Vector2(rect.size.x, 1.0))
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
	if piece == _arc.get_arriving_badge():
		return [
			["Arriving · %d" % _arc.get_arriving_badge().value, "Guests still to come tonight."],
			["Click to see who", "Opens the arriving guests (Tab)."],
		]
	if piece == _arc:
		return _night_rows()
	return []


func _night_rows() -> Array:
	var header := "Night %d · Turn %d" % [_arc.night, _progress.turn]
	if not _progress.after_midnight:
		var until := _progress.guests_until_midnight()
		return [
			[header, "Dusk · %d %s until Midnight" % [until, "guest" if until == 1 else "guests"]],
			["Midnight", "Strikes when the Moon reaches the bell."],
		]
	var left := _progress.core_left
	return [
		[header, "Midnight · %d %s still to go" % [left, "guest" if left == 1 else "guests"]],
		["Dawn", "The night ends once every guest has gone."],
	]
