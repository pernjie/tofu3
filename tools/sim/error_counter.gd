extends Logger

## Counts engine/script errors and warnings while installed (OS.add_logger).
## Used by the simulator to fail runs that log errors even when the game
## keeps going (GDScript runtime errors abort only the current function).

const MAX_SAMPLES: int = 10

var errors: int = 0
var warnings: int = 0
var error_samples: Array[String] = []
var warning_samples: Array[String] = []

var _mutex := Mutex.new()


func _log_error(function: String, file: String, line: int, code: String, rationale: String,
		_editor_notify: bool, error_type: int, _script_backtraces: Array[ScriptBacktrace]) -> void:
	var text := "%s (%s:%d %s)" % [rationale if not rationale.is_empty() else code, file, line, function]
	_mutex.lock()
	if error_type == ERROR_TYPE_WARNING:
		warnings += 1
		if warning_samples.size() < MAX_SAMPLES:
			warning_samples.append(text)
	else:
		errors += 1
		if error_samples.size() < MAX_SAMPLES:
			error_samples.append(text)
	_mutex.unlock()


func _log_message(_message: String, _error: bool) -> void:
	pass


func snapshot() -> Dictionary:
	_mutex.lock()
	var result := {"errors": errors, "warnings": warnings}
	_mutex.unlock()
	return result
