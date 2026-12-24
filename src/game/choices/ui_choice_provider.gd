class_name UiChoiceProvider
extends ChoiceProvider

## Player-facing choices: shows the discover overlay and waits for a click.

const DiscoverOverlayScene = preload("res://src/ui/overlays/discover_overlay.tscn")

var _parent: Node


func _init(overlay_parent: Node) -> void:
	_parent = overlay_parent


func choose(kind: String, prompt: String, options: Array[Dictionary]) -> Variant:
	if options.is_empty() or not is_instance_valid(_parent):
		return null
	var overlay = DiscoverOverlayScene.instantiate()
	_parent.add_child(overlay)
	overlay.setup(_parent.tr(prompt), options)
	var chosen = await overlay.option_selected
	overlay.queue_free()
	return chosen
