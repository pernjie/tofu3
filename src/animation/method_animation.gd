class_name MethodAnimation
extends QueuedAnimation

## Drives any visual through a 0..1 progress callback, so views whose motion is not a single
## node property (3D walk paths, fades on shader parameters, ...) still join
## AnimationCoordinator batches and honour skip / speed like TweenAnimation.
##
##   start   optional, called once when the animation begins (or is skipped)
##   step    called with k in 0..1 every frame (k = 1 on finish / skip)
##   finish  optional, called once after the final step

var start: Callable
var step: Callable
var finish: Callable
var _tween: Tween
var _started: bool = false
var _done: bool = false


static func create(p_target: Node, p_duration: float, p_step: Callable, p_start: Callable = Callable(),
		p_finish: Callable = Callable()) -> MethodAnimation:
	var anim := MethodAnimation.new()
	anim.target = p_target
	anim.duration = p_duration
	anim.step = p_step
	anim.start = p_start
	anim.finish = p_finish
	return anim


func play() -> void:
	if not target or not target.is_inside_tree() or duration <= 0.0:
		skip()
		finished.emit()
		return
	_begin()
	# bound methods, not lambdas: a lambda would hold this animation strongly from the
	# tween it owns (a reference cycle that leaks whatever the callbacks capture)
	_tween = target.create_tween()
	_tween.tween_method(_step, 0.0, 1.0, duration)
	_tween.finished.connect(_on_tween_finished)


func skip() -> void:
	if _tween and _tween.is_valid():
		_tween.kill()
	_tween = null
	_begin()
	_end()


func _on_tween_finished() -> void:
	_tween = null
	_end()
	finished.emit()


func _begin() -> void:
	if _started:
		return
	_started = true
	if start.is_valid():
		start.call()


func _step(k: float) -> void:
	if not _done and step.is_valid():
		step.call(k)


func _end() -> void:
	if _done:
		return
	_step(1.0)
	_done = true
	if finish.is_valid():
		finish.call()
