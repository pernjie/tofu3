class_name RelicEntity
extends Node2D

## Visual representation of a relic on the board.

## The view that owns this entity (set before it enters the tree).
var board_view: BoardView = null
var instance: RelicInstance

@onready var sprite: ColorRect = $Sprite
@onready var name_label: Label = $NameLabel

const TILE_SIZE := 144
const SPRITE_SIZE := 108


func setup(relic_instance: RelicInstance, tile_pos: Vector2i) -> void:
	instance = relic_instance
	position = Vector2(tile_pos.x, tile_pos.y) * TILE_SIZE
	position += Vector2(TILE_SIZE / 2, TILE_SIZE / 2)
	refresh()


func refresh() -> void:
	if not instance:
		return
	sprite.color = Color.MEDIUM_PURPLE
	name_label.text = instance.definition.id.replace("_", " ").capitalize()


func _unhandled_input(event: InputEvent) -> void:
	if board_view and board_view.is_placement_active():
		return
	if not event is InputEventMouseButton or not event.pressed:
		return
	var local_pos = to_local(event.global_position)
	var half_size = SPRITE_SIZE / 2.0
	if local_pos.x < -half_size or local_pos.x > half_size or local_pos.y < -half_size or local_pos.y > half_size:
		return

	if event.button_index == MOUSE_BUTTON_LEFT:
		if instance:
			EventBus.debug_show_relic.emit(instance)
			get_viewport().set_input_as_handled()
	elif event.button_index == MOUSE_BUTTON_RIGHT:
		if instance:
			var relic_def := instance.definition as RelicDefinition
			if relic_def:
				var card := CardInstance.new(relic_def)
				EventBus.card_preview_requested.emit(card)
				get_viewport().set_input_as_handled()


func create_status_applied_animation(status_def: StatusEffectDefinition, stacks: int) -> FloatingTextAnimation:
	var anim = FloatingTextAnimation.new()
	anim.target = self
	anim.text = "+%s (%d)" % [status_def.id.capitalize(), stacks]
	anim.color = Color.MEDIUM_PURPLE if status_def.effect_type == "debuff" else Color.LIME_GREEN
	return anim


func create_status_removed_animation(status_def: StatusEffectDefinition) -> FloatingTextAnimation:
	var anim = FloatingTextAnimation.new()
	anim.target = self
	anim.text = "-%s" % status_def.id.capitalize()
	anim.color = Color.MEDIUM_PURPLE if status_def.effect_type == "debuff" else Color.LIME_GREEN
	return anim


func create_status_stacks_changed_animation(status_def: StatusEffectDefinition, delta: int) -> FloatingTextAnimation:
	var anim = FloatingTextAnimation.new()
	anim.target = self
	var sign_str = "+" if delta > 0 else ""
	anim.text = "%s %s%d" % [status_def.id.capitalize(), sign_str, delta]
	anim.color = Color.MEDIUM_PURPLE if status_def.effect_type == "debuff" else Color.LIME_GREEN
	return anim
