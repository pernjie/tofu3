extends Control

## Start screen shown when the game launches. Start opens Hero Select.

@onready var start_button: Button = $VBoxContainer/StartButton
@onready var quit_button: Button = $VBoxContainer/QuitButton


func _ready() -> void:
	start_button.pressed.connect(_on_start_pressed)
	quit_button.pressed.connect(_on_quit_pressed)
	start_button.grab_focus()


func _on_start_pressed() -> void:
	LevelFlowManager.show_hero_select()


func _on_quit_pressed() -> void:
	get_tree().quit()
