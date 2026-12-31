extends Control

## Subtle celebratory fireworks over the winning Run End's sunrise sky: a few small bursts of
## amber, champagne, jade and vermilion sparks blooming in turn in the upper corners, clear of
## the centred summary panel. Procedural, no textures; ignores the mouse. `animate = false`
## freezes the clock (set_clock) for reproducible screenshots.

const COLORS: Array[Color] = [Color("ffc764"), Color("f0d28c"), Color("7fd1ae"), Color("ff8a5c")]
const BURSTS: int = 6
const SPARKS: int = 14
const PERIOD: float = 3.4
## Burst radius as a fraction of the screen height.
const RADIUS: float = 0.085

var animate: bool = true:
	set(value):
		animate = value
		set_process(animate)

var _clock: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	set_process(animate)


func set_clock(seconds: float) -> void:
	_clock = seconds
	queue_redraw()


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


## Burst i's centre (fraction of the rect): alternating corners, fixed per index.
static func burst_anchor(i: int) -> Vector2:
	var left := i % 2 == 0
	var x := 0.06 + _hash(i, 1) * 0.14
	var y := 0.08 + _hash(i, 2) * 0.26
	return Vector2(x if left else 1.0 - x, y)


func _draw() -> void:
	var h := size.y
	for i in BURSTS:
		var t := fposmod(_clock / PERIOD + float(i) / BURSTS, 1.0)
		if t > 0.72:
			continue
		var k := t / 0.72
		var c := burst_anchor(i) * size
		var col: Color = COLORS[i % COLORS.size()]
		var reach := h * RADIUS * (1.0 - pow(1.0 - k, 3.0))
		var fade := pow(1.0 - k, 1.6) * 0.75
		if k < 0.12:
			draw_circle(c, h * 0.012 * (1.0 - k / 0.12), Color(1.0, 0.95, 0.8, 0.8), true, -1.0, true)
		for j in SPARKS:
			var a := TAU * float(j) / SPARKS + _hash(i, 3) * TAU
			var dir := Vector2(cos(a), sin(a))
			var tip := c + dir * reach + Vector2(0.0, k * k * h * 0.02)
			var tail := c + dir * reach * 0.72 + Vector2(0.0, k * k * h * 0.012)
			draw_line(tail, tip, Color(col, fade * 0.6), 1.4, true)
			draw_circle(tip, 1.8, Color(col, fade), true, -1.0, true)


static func _hash(i: int, salt: int) -> float:
	return fposmod(sin(float(i) * 12.9898 + float(salt) * 78.233) * 43758.5453, 1.0)
