class_name HubGuestView
extends HubPopup

## The Hub's upcoming Guests view: the coming Night's BAG as a 3D guest lineup (GuestLineupView):
## each guest type once, as its real spirit on the river dock, with a "×N" badge for repeats, and
## its needs and Coins on a strip beneath. Arrival order is not shown (the Night shuffles its
## queue when it starts). The act's boss stands at the end of the row, larger and haloed in
## crimson, only on the Night it actually arrives (GuestLineupData.for_night); before that the
## Hub's kōsatsu notice (KosatsuBoard) announces it.
##
## Clicking a guest zooms in on it with its info panel; Esc backs out of the zoom first, then
## closes the view (on_cancel), and never reaches the pause menu (HubPopup is a modal).
##
## The Hub prepares the lineup once (prepare_guests) and prewarms it while the player shops, so
## opening shows it at once; reopening with the same bag keeps the row as built.

## The view's size: as much of the Hub as the lineup can use, the top bar's edges still showing.
const VIEW_SIZE: Vector2 = Vector2(1180.0, 640.0)

var close_button: Button
var lineup: GuestLineupView
var subtitle_label: Label
var _night: int = 0


func _init() -> void:
	super._init()
	name = "GuestView"
	set_popup_size(VIEW_SIZE)
	subtitle_label = OverlayTheme.make_label("", "bold", 15, OverlayTheme.TEXT_MUTED)
	subtitle_label.name = "Subtitle"
	subtitle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_header_row(subtitle_label)
	lineup = GuestLineupView.new()
	set_body(lineup)
	close_button = add_footer_button("CloseButton", OverlayTheme.ButtonKind.LACQUER)
	close_button.pressed.connect(close)


func _ready() -> void:
	close_button.text = tr("UI_HUB_CLOSE")


## `guests`: the coming Night's preview (GuestDefinitions, RunProgression.get_guest_preview);
## `boss` / `boss_night`: the act's boss and its Night; `night`: the Night coming next.
func open_guests(guests: Array, boss: GuestDefinition, boss_night: int, night: int) -> void:
	prepare_guests(guests, boss, boss_night, night)
	open()


## Sets up the lineup for this bag without opening the view (its 3D row is built when shown or
## prewarmed; the same bag again keeps the row as built).
func prepare_guests(guests: Array, boss: GuestDefinition, boss_night: int, night: int) -> void:
	_night = night
	var entries := GuestLineupData.for_night(guests, boss, night, boss_night)
	title_label.text = tr("UI_HUB_GUESTS_TITLE").format({"count": GuestLineupData.total_count(entries)})
	subtitle_label.text = tr("UI_HUB_GUESTS_SUBTITLE").format({"night": night}) if night > 0 else ""
	subtitle_label.visible = night > 0
	lineup.set_entries(entries, boss_night)


## Builds and warms the lineup's 3D stage offscreen while the view is closed.
func prewarm() -> void:
	lineup.prewarm()


func get_entries() -> Array[GuestLineupEntry]:
	return lineup.get_entries()


func close() -> void:
	if visible:
		lineup.zoom_out()
		lineup.settle()
	super.close()


## Esc: out of an inspected guest first, then out of the view.
func on_cancel() -> void:
	if lineup.is_zoomed():
		lineup.zoom_out()
	else:
		close()
