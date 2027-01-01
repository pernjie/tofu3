extends RefCounted
## Palette, fonts and shared lacquer drawing helpers for the Tall Hanafuda cards & hand UI
## look-dev (docs/art-direction.md, "Tall Hanafuda cards & hand UI").
##
## Fonts are self-contained OFL variable TTFs in res://assets/fonts/. Both default to an
## extreme instance (Fraunces: wght 900 / opsz 9 / WONK 1, Source Sans 3: wght 200), so every
## face is a FontVariation with explicit OpenType axis coordinates:
##   title  Fraunces wght 680, opsz 24, SOFT 60, WONK 0 (warm display serif)
##   body   Source Sans 3 wght 500 (plain humanist sans)
##   bold   Source Sans 3 wght 700 (bold keyword prefix, tooltip headers, type cartouche)
##   num    Source Sans 3 wght 760 (stat numerals; Source Sans figures are tabular by default)

const SERIF_PATH: String = "res://assets/fonts/Fraunces-Variable.ttf"
const SANS_PATH: String = "res://assets/fonts/SourceSans3-Variable.ttf"
const FACES: Dictionary = {
	"title": [SERIF_PATH, {"wght": 680.0, "opsz": 24.0, "SOFT": 60.0, "WONK": 0.0}, 0],
	"display": [SERIF_PATH, {"wght": 620.0, "opsz": 48.0, "SOFT": 50.0, "WONK": 0.0}, 0],
	"body": [SANS_PATH, {"wght": 500.0}, 0],
	"bold": [SANS_PATH, {"wght": 700.0}, 0],
	"num": [SANS_PATH, {"wght": 760.0}, 0],
	"caps": [SANS_PATH, {"wght": 680.0}, 1],
}

## Design grid: every card is laid out on a 150 x 240 (5:8) unit grid, scaled to its size.
const DESIGN_W: float = 150.0
const DESIGN_H: float = 240.0
const WRAP: float = 7.5
const HAIR: float = 1.75
const RADIUS: float = 4.5
const ART_BOTTOM: float = 128.0
const BANNER_BOTTOM: float = 154.5
const RULE_Y: float = 156.5
const PLATE_TOP: float = 159.0
const PLATE_BOTTOM: float = 230.75

const SUMI: Color = Color("171014")
const INK: Color = Color("1c1416")
const INK_BODY: Color = Color("2e2224")
const CINNABAR: Color = Color("a62c22")
const IVORY: Color = Color("f5e8ce")
const BRONZE_GOLD: Color = Color("cfa354")
const MIDNIGHT: Color = Color("1e1836")
const CHAMPAGNE: Color = Color("f0d28c")
const CREAM: Color = Color("eedfc4")
const WISTERIA: Color = Color("6f4e7c")
const PARCHMENT: Color = Color("ebe0d0")
const ANTIQUE_BRONZE: Color = Color("9a7438")
const TIP_FILL: Color = Color(0.098, 0.071, 0.094, 0.97)
const JADE: Color = Color("3f8a6e")
const AMBER: Color = Color("e09a3a")

## Per frame: inner rule, plate, art paper, title ink, body ink, cartouche fill / hairline / text.
const FRAMES: Dictionary = {
	"stall": {
		"rule": CINNABAR, "plate": IVORY, "art": Color("e9d2ab"), "title": INK, "body": INK_BODY,
		"badge": CINNABAR, "badge_hair": Color("f3dcb4"), "badge_text": Color("fbefd9"), "kind": 0,
	},
	"relic": {
		"rule": BRONZE_GOLD, "plate": MIDNIGHT, "art": Color("37304f"), "title": CHAMPAGNE, "body": CREAM,
		"badge": SUMI, "badge_hair": BRONZE_GOLD, "badge_text": CHAMPAGNE, "kind": 1,
	},
	"imp": {
		"rule": JADE, "plate": IVORY, "art": Color("d9e3cf"), "title": INK, "body": INK_BODY,
		"badge": JADE, "badge_hair": Color("d6ecdf"), "badge_text": Color("f3fbf6"), "kind": 0,
	},
	"spell": {
		"rule": WISTERIA, "plate": PARCHMENT, "art": Color("d8cbd6"), "title": INK, "body": INK_BODY,
		"badge": WISTERIA, "badge_hair": Color("e6d6e6"), "badge_text": Color("f7eef3"), "kind": 2,
	},
}

static var _fonts: Dictionary = {}


static func font(face: String) -> Font:
	if not _fonts.has(face):
		var spec: Array = FACES[face]
		var variation := FontVariation.new()
		variation.base_font = load(spec[0]) as FontFile
		var ts := TextServerManager.get_primary_interface()
		var coords := {}
		var axes: Dictionary = spec[1]
		for axis: String in axes:
			coords[ts.name_to_tag(axis)] = axes[axis]
		variation.variation_opentype = coords
		variation.spacing_glyph = spec[2]
		_fonts[face] = variation
	return _fonts[face]


## "product" / "service" share the unified Stall frame.
static func frame_for(kind: String) -> Dictionary:
	if kind == "relic" or kind == "spell" or kind == "imp":
		return FRAMES[kind]
	return FRAMES["stall"]


## Baseline that optically centres cap-height text (numerals, capitals) on `center_y`.
static func cap_baseline(center_y: float, size: int) -> float:
	return center_y + size * 0.345


static func text_width(face: String, text: String, size: int) -> float:
	return font(face).get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x


static func draw_centered(ci: CanvasItem, face: String, text: String, center: Vector2, size: int,
		color: Color) -> void:
	var w := text_width(face, text, size)
	ci.draw_string(font(face), Vector2(center.x - w * 0.5, cap_baseline(center.y, size)), text,
			HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Word-wraps styled runs ([[text, face], ...]) into `width` and draws each line centred on
## `center_x`; the block is vertically centred on `center_y`. Returns the line count.
static func draw_runs(ci: CanvasItem, runs: Array, center_x: float, center_y: float, width: float,
		size: int, line_h: float, color: Color) -> int:
	var lines := wrap_runs(runs, width, size)
	var top := center_y - (lines.size() - 1) * line_h * 0.5
	for li in lines.size():
		var line: Array = lines[li]
		var total := 0.0
		for word: Array in line:
			total += word[2]
		var x := center_x - total * 0.5
		var baseline := cap_baseline(top + li * line_h, size)
		for word: Array in line:
			ci.draw_string(font(word[1]), Vector2(x, baseline), word[0], HORIZONTAL_ALIGNMENT_LEFT, -1,
					size, color)
			x += word[2]
	return lines.size()


## Lines of [text, face, advance] words (advances include the trailing space).
static func wrap_runs(runs: Array, width: float, size: int) -> Array:
	var words: Array = []
	for run: Array in runs:
		for part in (run[0] as String).split(" ", false):
			words.append([part, run[1]])
	var lines: Array = []
	var line: Array = []
	var line_w := 0.0
	for i in words.size():
		var text: String = words[i][0]
		var face: String = words[i][1]
		var w := text_width(face, text, size)
		var space := text_width(face, " ", size)
		if not line.is_empty() and line_w + w > width:
			lines.append(line)
			line = []
			line_w = 0.0
		var is_last := i == words.size() - 1
		line.append([text + ("" if is_last else " "), face, w + (0.0 if is_last else space)])
		line_w += w + space
	if not line.is_empty():
		var last: Array = line[line.size() - 1]
		last[0] = (last[0] as String).strip_edges(false, true)
		last[2] = text_width(last[1], last[0], size)
		lines.append(line)
	return lines


## Octagon with 45-degree chamfered (notched) corners.
static func chamfer_points(rect: Rect2, chamfer: float) -> PackedVector2Array:
	var c := minf(chamfer, minf(rect.size.x, rect.size.y) * 0.5)
	var a := rect.position
	var b := rect.end
	return PackedVector2Array([
		Vector2(a.x + c, a.y), Vector2(b.x - c, a.y), Vector2(b.x, a.y + c), Vector2(b.x, b.y - c),
		Vector2(b.x - c, b.y), Vector2(a.x + c, b.y), Vector2(a.x, b.y - c), Vector2(a.x, a.y + c),
	])


## Lacquer cartouche: chamfered fill, crisp sumi edge and a hairline inner border.
static func draw_cartouche(ci: CanvasItem, rect: Rect2, chamfer: float, fill: Color, edge: Color,
		hair: Color, edge_w: float, hair_w: float, inset: float) -> void:
	var outer := chamfer_points(rect, chamfer)
	ci.draw_colored_polygon(outer, fill)
	_closed_line(ci, outer, edge, edge_w)
	var inner_rect := rect.grow(-inset)
	_closed_line(ci, chamfer_points(inner_rect, maxf(chamfer - inset * 0.6, 0.5)), hair, hair_w)


## Small L-shaped corner bracket; `dir` points from the corner into the plate.
static func draw_bracket(ci: CanvasItem, corner: Vector2, dir: Vector2, arm: float, color: Color,
		width: float) -> void:
	ci.draw_polyline(PackedVector2Array([corner + Vector2(dir.x * arm, 0.0), corner, corner + Vector2(0.0, dir.y * arm)]),
			color, width, true)


static func _closed_line(ci: CanvasItem, pts: PackedVector2Array, color: Color, width: float) -> void:
	var loop := pts.duplicate()
	loop.append(pts[0])
	ci.draw_polyline(loop, color, width, true)
