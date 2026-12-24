class_name UiChoiceProvider
extends ChoiceProvider

## Player-facing choices: shows the discover overlay and waits for a click.

const DiscoverOverlayScene = preload("res://src/ui/overlays/discover_overlay.tscn")

## Shown when a prompt key has no translation (the project ships no
## translation tables yet), mirroring BaseDefinition.get_display_name()'s
## fallback so the overlay never shows a raw key.
const PROMPT_FALLBACKS: Dictionary = {
	"DISCOVER_BEAST_PROMPT": "Choose a beast",
	"DISCOVER_DEFAULT_PROMPT": "Choose one",
}

var _parent: Node


func _init(overlay_parent: Node) -> void:
	_parent = overlay_parent


func choose(kind: String, prompt: String, options: Array[Dictionary]) -> Variant:
	if options.is_empty() or not is_instance_valid(_parent):
		return null
	var overlay = DiscoverOverlayScene.instantiate()
	_parent.add_child(overlay)
	overlay.setup(prompt_text(_parent, prompt), options)
	var chosen = await overlay.option_selected
	overlay.queue_free()
	return chosen


static func prompt_text(translator: Object, prompt: String) -> String:
	## The translated prompt, or a readable fallback when the key is untranslated.
	var translated := translator.tr(prompt)
	if translated != prompt:
		return translated
	return PROMPT_FALLBACKS.get(prompt, prompt)
