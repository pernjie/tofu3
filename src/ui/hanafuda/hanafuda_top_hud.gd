extends Control
## The level's floating Edo Top HUD (docs/art-direction.md, "Floating Top HUD"). No backing
## strip: separate lacquer pieces float over the street and the ukiyo-e sky.
##
##   top-left    Reputation charm (shrine lantern) and Jade charm (jade teardrop), icon +
##               number only, after a small reserve for a future Hero portrait medallion
##   top-centre  one row on the charms' midline: the "Night N" stamp, the clickable Arriving
##               badge and, only when it adds information, the crescent Midnight countdown
##   top-right   the Boss preview pill: the act's boss (rolled at run start) from Night 1, so the
##               player can draft around it; hover for its needs and ability, click for its card
##
## Midnight in the centre row:
##   Dusk, countdown == Arriving   [Night N] [spirit N]            (the same number twice is noise)
##   Dusk, countdown != Arriving   [Night N] [spirit N] [crescent M]  (Midnight Bell, non-core guests)
##   Midnight                      [moon Night N] [spirit N]       (the stamp turns moonlit)
## The countdown is NightProgress.guests_until_midnight() and is compared with the number the
## Arriving badge shows (set_arriving()), so the row never shows a duplicate or a 0 countdown.
##
## Pure view: game.gd feeds the numbers in. Every piece shows a Hanafuda tooltip stack on
## hover; only the pieces take the mouse, the rest lets clicks through.

signal arriving_pressed
## The Boss pill was clicked / tapped (game.gd opens the boss's full guest card).
signal boss_pressed

const Charm = preload("res://src/ui/hanafuda/hanafuda_hud_charm.gd")
const NightStamp = preload("res://src/ui/hanafuda/hanafuda_night_stamp.gd")
const TooltipStack = preload("res://src/ui/hanafuda/hanafuda_tooltip_stack.gd")
const BossBadge = preload("res://src/ui/hanafuda/hanafuda_boss_badge.gd")

## Height of the top band the street camera keeps clear of stalls (720 px reference): the
## charms' tags and shadows (TOP_MARGIN + 42 px) plus a little air.
const SAFE_HEIGHT: float = 56.0
## Left reserve for the future Hero portrait medallion.
const HERO_RESERVE: float = 72.0
const TOP_MARGIN: float = 10.0
const CHARM_GAP: float = 10.0
## Right margin of the Boss pill.
const RIGHT_MARGIN: float = 16.0
## Tag height of the centre row's badges (the corner charms are 38).
const BADGE_HEIGHT: float = 30.0
const CLUSTER_GAP: float = 8.0
## Seconds for the crescent countdown to fade / slide in or out of the centre row.
const COUNTDOWN_FADE: float = 0.3

var _reputation: Charm
var _jade: Charm
var _stamp: NightStamp
var _arriving: Charm
var _countdown: Charm
var _boss: BossBadge
var _tooltip: TooltipStack
var _progress: NightProgress = NightProgress.new()
## False until the first night progress arrives (the default snapshot would read as Midnight).
var _has_progress: bool = false
## EventBus.midnight_reached fired this night.
var _midnight_struck: bool = false
## Whether the crescent countdown belongs in the row, and its eased presence (0..1).
var _countdown_shown: bool = false
var _countdown_presence: float = 0.0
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
	_countdown = Charm.new()
	_add_charm(_countdown, "MidnightBadge", "midnight", BADGE_HEIGHT)
	_countdown.visible = false
	for piece: Control in [_stamp, _arriving, _countdown]:
		piece.minimum_size_changed.connect(_layout_cluster)
	resized.connect(_layout_cluster)
	_boss = BossBadge.new()
	_add_piece(_boss, "BossBadge")
	_boss.visible = false
	_boss.pressed.connect(func() -> void: boss_pressed.emit())
	_boss.minimum_size_changed.connect(_layout_boss)
	resized.connect(_layout_boss)
	set_process(false)
	_layout_cluster()
	_layout_boss()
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
	_update_midnight(true)
	_refresh_tooltip()


func set_night(number: int) -> void:
	_stamp.night = number
	_refresh_tooltip()


## The act's upcoming boss and its Night (null hides the pill).
func set_boss(boss: GuestDefinition, night: int) -> void:
	_boss.set_boss(boss, night)
	_layout_boss()
	_refresh_tooltip()


## Live night progress: the countdown (when it differs from Arriving), then the moonlit stamp.
func set_night_progress(progress: NightProgress) -> void:
	_progress = progress
	_has_progress = true
	_update_midnight(true)
	_refresh_tooltip()


## A new night begins: the row snaps to its Dusk state without animating.
func reset_night(progress: NightProgress) -> void:
	_progress = progress
	_has_progress = true
	_midnight_struck = false
	_update_midnight(false)
	_refresh_tooltip()


## EventBus.midnight_reached: the Night N stamp turns moonlit with a halo pulse.
func strike_midnight() -> void:
	_midnight_struck = true
	_stamp.strike_midnight()
	_update_midnight(true)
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


## The crescent Midnight countdown charm (hidden unless is_countdown_shown()).
func get_midnight_badge() -> Charm:
	return _countdown


## Whether the crescent countdown belongs in the centre row (its fade may still be running).
func is_countdown_shown() -> bool:
	return _countdown_shown


## The Boss preview pill (hidden until set_boss() gives it a boss).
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


## Boss pill: top-right, on the corner charms' midline, on whole pixels.
func _layout_boss() -> void:
	if _boss == null or _reputation == null:
		return
	var mid_y := TOP_MARGIN + 2.0 + _reputation.plaque_height * 0.5
	_boss.position = Vector2(roundf(size.x - RIGHT_MARGIN - _boss.size.x), roundf(mid_y - _boss.size.y * 0.5))
	if _hovered == _boss:
		_refresh_tooltip()


## Decide the countdown's place in the row and the stamp's Dusk / Midnight look.
func _update_midnight(animate: bool) -> void:
	if _countdown == null or not _has_progress:
		return
	var until := _progress.guests_until_midnight()
	if until > 0:
		_countdown.value = until  # at Midnight the last count fades out with the badge
	_countdown_shown = until > 0 and until != _arriving.value
	var midnight := _midnight_struck or _progress.is_midnight()
	if midnight:
		_countdown_shown = false
	_stamp.set_midnight(midnight, animate)
	if not animate:
		_countdown_presence = 1.0 if _countdown_shown else 0.0
	_apply_countdown_presence()
	set_process(_countdown_presence != (1.0 if _countdown_shown else 0.0))


func _process(delta: float) -> void:
	var target := 1.0 if _countdown_shown else 0.0
	_countdown_presence = move_toward(_countdown_presence, target, delta / COUNTDOWN_FADE)
	_apply_countdown_presence()
	if _countdown_presence == target:
		set_process(false)


func _apply_countdown_presence() -> void:
	var p := smoothstep(0.0, 1.0, _countdown_presence)
	_countdown.visible = p > 0.0
	_countdown.modulate.a = p
	_layout_cluster()


## Centre row: [Night N] [Arriving] ([Midnight]), centred on screen, every tag centred on the
## corner charms' midline, on whole pixels. The countdown's share of the row eases with its fade,
## so the row glides as it comes and goes (and as the stamp widens for the Full Moon).
func _layout_cluster() -> void:
	if _countdown == null:
		return
	var p := smoothstep(0.0, 1.0, _countdown_presence)
	var total := _stamp.size.x + CLUSTER_GAP + _arriving.size.x + (CLUSTER_GAP + _countdown.size.x) * p
	var mid_y := TOP_MARGIN + 2.0 + _reputation.plaque_height * 0.5
	var x := roundf((size.x - total) * 0.5)
	for piece: Control in [_stamp, _arriving, _countdown]:
		piece.position = Vector2(x, roundf(mid_y - piece.size.y * 0.5))
		x += piece.size.x + CLUSTER_GAP
	# The countdown slides out from behind the Arriving badge as it fades in.
	_countdown.position.x = roundf(_countdown.position.x - (1.0 - p) * CLUSTER_GAP)
	if _hovered != null:
		_refresh_tooltip()  # keep the tooltip under its piece as the row glides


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
	if piece == _countdown or piece == _stamp:
		return _night_rows()
	if piece == _boss:
		return _boss.get_tooltip_rows()
	return []


func _night_rows() -> Array:
	var until := _progress.guests_until_midnight()
	var status := "Midnight active"
	if until > 0:
		status = "%d %s until Midnight" % [until, "guest" if until == 1 else "guests"]
	return [
		["Night %d · Turn %d" % [_stamp.night, _progress.turn], status],
		["Midnight", "Midnight effects trigger; the Parade's Beasts arrive each turn."],
	]
