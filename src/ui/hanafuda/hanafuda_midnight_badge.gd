extends "res://src/ui/hanafuda/hanafuda_hud_charm.gd"
## Top HUD Midnight badge (docs/art-direction.md, "Floating Top HUD"): ultra-minimal.
##
##   before Midnight  a charm like Reputation / Jade: a clean crescent moon and the core guests
##                    still to arrive before Midnight (NightProgress.guests_until_midnight())
##   Midnight         the tag folds into a square, glowing Full Moon seal with a warm halo and
##                    no number; strike_midnight() (EventBus.midnight_reached) blooms it once
##
## The countdown never reads 0: the arrival that brings it to 0 is the one that fires Midnight
## (NightProgress.is_midnight()), so the badge flips to the Full Moon instead. `value` holds the
## live count (0 at Midnight); the last count shown fades out with the flip.

const FLIP_TIME: float = 0.45
const BLOOM_TIME: float = 1.6
const HALO: Color = Color("ffd98a")
const SEAL_FILL: Color = Color(0.13, 0.09, 0.1, 0.9)
## Full moon size in the seal, relative to the crescent.
const SEAL_MOON: float = 0.78

var _midnight: bool = false
## Last non-zero count, drawn while the number fades out during the flip.
var _shown_count: int = 1
## 0 = countdown tag, 1 = Full Moon seal; eases toward _midnight.
var _flip: float = 0.0
## Seconds since midnight struck (drives the bloom); < 0 = idle.
var _bloom_t: float = -1.0


## Live progress. Flips (eased) between the countdown and the Full Moon seal.
func set_progress(progress: NightProgress) -> void:
	_apply(progress)
	set_process(true)


## A new night: snap to its state without animating.
func reset(progress: NightProgress) -> void:
	_apply(progress)
	_flip = 1.0 if _midnight else 0.0
	_bloom_t = -1.0
	set_process(false)
	_resize()


## Midnight struck: show the Full Moon and bloom once.
func strike_midnight() -> void:
	_midnight = true
	_bloom_t = 0.0
	set_process(true)


func is_midnight() -> bool:
	return _midnight


func is_blooming() -> bool:
	return _bloom_t >= 0.0


## The number on the badge, or -1 when it shows the Full Moon (no number).
func shown_number() -> int:
	return -1 if _midnight else value


func _apply(progress: NightProgress) -> void:
	var until := progress.guests_until_midnight()
	if until > 0:
		_shown_count = until
	_midnight = progress.is_midnight()
	value = until
	_resize()


func _process(delta: float) -> void:
	_flip = move_toward(_flip, 1.0 if _midnight else 0.0, delta / FLIP_TIME)
	if _bloom_t >= 0.0:
		_bloom_t += delta
		if _bloom_t > BLOOM_TIME:
			_bloom_t = -1.0
	_resize()
	if _flip == (1.0 if _midnight else 0.0) and _bloom_t < 0.0:
		set_process(false)


func _resize() -> void:
	# The tag narrows into a square seal (moon in the same spot), so the cluster glides once.
	var w := lerpf(_width_for(str(_shown_count)), plaque_height, _eased_flip())
	var target := Vector2(ceilf(w), ceilf(plaque_height + 4.0))
	if custom_minimum_size != target:
		custom_minimum_size = target
		size = target
	queue_redraw()


func _eased_flip() -> float:
	return smoothstep(0.0, 1.0, _flip)


func _bloom() -> float:
	## 0..1 swell right after midnight, easing out.
	if _bloom_t < 0.0:
		return 0.0
	var k := _bloom_t / BLOOM_TIME
	return sin(minf(k * 3.0, 1.0) * PI * 0.5) * (1.0 - smoothstep(0.3, 1.0, k))


func _draw() -> void:
	var h := plaque_height
	var e := _eased_flip()
	var bloom := _bloom()
	var c := _icon_center()
	var u := h / 13.5
	if e > 0.0:
		# Warm halo behind the seal: a soft rim of light around the lacquer.
		for i in 6:
			var r := h * 0.44 + i * h * 0.075 + bloom * (h * 0.22 + i * 2.0)
			draw_circle(c, r, Color(HALO, (0.06 + bloom * 0.07) * (1.0 - i / 6.5) * e), true, -1.0, true)
	var left := lerpf(h * 0.42, 0.0, e)
	var hair := Color(Style.ANTIQUE_BRONZE, 0.95).lerp(Style.BRONZE_GOLD, e).lerp(Style.CHAMPAGNE, _hover * 0.5)
	_draw_plaque(Rect2(left, 2.0, size.x - left, h), PLAQUE_FILL.lerp(SEAL_FILL, e), hair)
	if e < 1.0:
		Icons.crescent_moon(self, c, u, 1.0 - e)
		_draw_number(str(_shown_count), Color(NUMBER_INK, 1.0 - smoothstep(0.0, 0.5, e)),
				_width_for(str(_shown_count)))
	# The full moon sits a little smaller than the crescent, so the seal keeps a lacquer margin.
	var mu := u * lerpf(1.0, SEAL_MOON, e) * (1.0 + bloom * 0.08)
	if e > 0.0:
		# The moon's own glow, then the disc (a touch larger on the bloom).
		draw_circle(c, 5.0 * mu + 2.0, Color(HALO, (0.22 + bloom * 0.25) * e), true, -1.0, true)
		Icons.full_moon(self, c, mu, e, 0.35 + bloom * 0.65)
	if bloom > 0.01:
		draw_circle(c, 5.0 * mu + 3.0 + bloom * 6.0, Color(1.0, 0.92, 0.7, 0.55 * bloom), false, 1.4, true)
