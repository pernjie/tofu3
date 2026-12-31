extends Control

## Title screen: the dusk market street with the curved-eave entrance archway (the game title
## on its plaque, two hanging paper lanterns) and a centred Start / Settings / Quit stack in
## the archway's opening, below the lanterns. Start opens Hero Select; Settings opens the
## SettingsOverlay on top; Quit leaves the game. There is no Continue (no mid-run saves).
##
## The backdrop comes from ScreenRouter.create_backdrop, so a registered 3D street provider
## replaces the painted one with no change here.

@onready var button_stack: VBoxContainer = $ButtonStack

var start_button: Button
var settings_button: Button
var quit_button: Button
var backdrop: ScreenBackdropProvider
var settings_overlay: SettingsOverlay = null


func _ready() -> void:
	backdrop = ScreenRouter.create_backdrop(ScreenBackdropProvider.MOOD_DUSK,
			{"show_archway": true, "archway_title": tr("UI_TITLE_NAME")})
	backdrop.name = "Backdrop"
	add_child(backdrop)
	move_child(backdrop, 0)
	start_button = _add_button("StartButton", "UI_TITLE_START", OverlayTheme.ButtonKind.JADE)
	settings_button = _add_button("SettingsButton", "UI_TITLE_SETTINGS", OverlayTheme.ButtonKind.LACQUER)
	quit_button = _add_button("QuitButton", "UI_TITLE_QUIT", OverlayTheme.ButtonKind.CRIMSON)
	start_button.pressed.connect(_on_start_pressed)
	settings_button.pressed.connect(open_settings)
	quit_button.pressed.connect(_on_quit_pressed)
	start_button.grab_focus()


func open_settings() -> void:
	if settings_overlay != null:
		return
	settings_overlay = SettingsOverlay.new()
	settings_overlay.closed.connect(_on_settings_closed)
	add_child(settings_overlay)


func is_settings_open() -> bool:
	return settings_overlay != null


func _add_button(node_name: String, key: String, kind: OverlayTheme.ButtonKind) -> Button:
	var button := OverlayTheme.make_button(node_name, tr(key), kind)
	button_stack.add_child(button)
	return button


func _on_settings_closed() -> void:
	settings_overlay = null
	if is_inside_tree():
		settings_button.grab_focus()


func _on_start_pressed() -> void:
	LevelFlowManager.show_hero_select()


func _on_quit_pressed() -> void:
	LevelFlowManager.quit_game()
