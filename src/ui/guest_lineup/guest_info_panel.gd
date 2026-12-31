class_name GuestInfoPanel
extends PanelContainer

## A guest's full details in the Hanafuda lacquer language: name (and "×N" when grouped), tags
## (Boss / Beast / Guest / Summon), needs and Coins as stat icons, the full ability text (the
## same GuestDefinition.get_description() the guest cards show) with its status keyword rows
## (HanafudaCardAdapter.status_rows), and for a boss the Night it arrives.
##
## Reusable: the guest lineup slides it in beside an inspected guest, and GuestInfoModal shows it
## on its own (the Hub's kōsatsu boss notice). close_requested fires from its × button.

signal close_requested

const Style = preload("res://src/ui/hanafuda/hanafuda_style.gd")
const WIDTH: float = 360.0
const FILL: Color = Color(0.098, 0.071, 0.094, 0.97)
const MUTED: Color = Color("b9aa95")
const BOSS_INK: Color = Color("f2a184")
## Tag id -> [locales key, fill, ink].
const TAGS: Dictionary = {
	"boss": ["UI_GUEST_INFO_TAG_BOSS", Color("8f2a20"), Color("fbe3cf")],
	"beast": ["UI_GUEST_INFO_TAG_BEAST", Color("2f6b5c"), Color("e2f3ea")],
	"guest": ["UI_GUEST_INFO_TAG_GUEST", Color("3b3366"), Color("ece6fa")],
	"summon": ["UI_GUEST_INFO_TAG_SUMMON", Color("5a4a2c"), Color("f6ead0")],
}

var entry: GuestLineupEntry
var boss_night: int = 0
var close_button: Button
var _name_label: Label
var _count_label: Label
var _tags: HBoxContainer
var _stats: HFlowContainer
var _ability_label: Label
var _keywords: VBoxContainer
var _boss_line: Label
var _bag_line: Label


func _init() -> void:
	name = "GuestInfoPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP
	custom_minimum_size = Vector2(WIDTH, 0.0)
	var box := StyleBoxFlat.new()
	box.bg_color = FILL
	box.border_color = Style.BRONZE_GOLD
	box.set_border_width_all(2)
	box.set_corner_radius_all(6)
	box.set_content_margin_all(18.0)
	box.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	box.shadow_size = 14
	box.anti_aliasing = true
	add_theme_stylebox_override("panel", box)
	var column := VBoxContainer.new()
	column.name = "Column"
	column.add_theme_constant_override("separation", 10)
	add_child(column)
	var header := HBoxContainer.new()
	header.name = "Header"
	header.add_theme_constant_override("separation", 8)
	column.add_child(header)
	_name_label = OverlayTheme.make_label("", "display", 27, Style.CHAMPAGNE, true)
	_name_label.name = "NameLabel"
	_name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(_name_label)
	_count_label = OverlayTheme.make_label("", "num", 22, Style.CREAM)
	_count_label.name = "CountLabel"
	_count_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_count_label)
	close_button = Button.new()
	close_button.name = "CloseButton"
	close_button.text = "×"
	close_button.flat = true
	close_button.focus_mode = Control.FOCUS_NONE
	close_button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	close_button.add_theme_font_override("font", Style.font("bold"))
	close_button.add_theme_font_size_override("font_size", 26)
	close_button.add_theme_color_override("font_color", MUTED)
	close_button.add_theme_color_override("font_hover_color", Style.CHAMPAGNE)
	close_button.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close_button.custom_minimum_size = Vector2(32.0, 32.0)
	close_button.pressed.connect(func() -> void: close_requested.emit())
	header.add_child(close_button)
	_tags = HBoxContainer.new()
	_tags.name = "Tags"
	_tags.add_theme_constant_override("separation", 6)
	column.add_child(_tags)
	column.add_child(_rule())
	column.add_child(_section("UI_GUEST_INFO_NEEDS"))
	_stats = HFlowContainer.new()
	_stats.name = "Stats"
	_stats.add_theme_constant_override("h_separation", 16)
	_stats.add_theme_constant_override("v_separation", 6)
	column.add_child(_stats)
	column.add_child(_section("UI_GUEST_INFO_ABILITY"))
	_ability_label = OverlayTheme.make_label("", "body", 18, Style.CREAM)
	_ability_label.name = "AbilityLabel"
	_ability_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_ability_label.custom_minimum_size.x = WIDTH - 36.0
	column.add_child(_ability_label)
	_keywords = VBoxContainer.new()
	_keywords.name = "Keywords"
	_keywords.add_theme_constant_override("separation", 6)
	column.add_child(_keywords)
	_boss_line = OverlayTheme.make_label("", "bold", 16, BOSS_INK)
	_boss_line.name = "BossLine"
	_boss_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_boss_line.custom_minimum_size.x = WIDTH - 36.0
	column.add_child(_boss_line)
	_bag_line = OverlayTheme.make_label("", "body", 15, MUTED)
	_bag_line.name = "BagLine"
	column.add_child(_bag_line)


## Fills the panel for `p_entry`; `p_boss_night` (> 0) adds the boss's arrival line.
func show_entry(p_entry: GuestLineupEntry, p_boss_night: int = 0) -> void:
	entry = p_entry
	boss_night = p_boss_night
	var guest := entry.guest if entry else null
	_name_label.text = entry.get_display_name() if entry else ""
	_count_label.text = _t("UI_GUEST_INFO_COUNT").format({"count": entry.count}) if entry and entry.count > 1 else ""
	_count_label.visible = not _count_label.text.is_empty()
	_clear(_tags)
	for tag in tags_for(entry):
		_tags.add_child(_tag_chip(tag))
	_clear(_stats)
	for item: Array in GuestStatIcons.items(guest):
		_stats.add_child(_stat_chip(item[0], int(item[1])))
	_ability_label.text = ability_text(guest)
	_clear(_keywords)
	if guest:
		for row: Array in HanafudaCardAdapter.status_rows(guest):
			_keywords.add_child(_keyword_row(row[0], row[1]))
	_keywords.visible = _keywords.get_child_count() > 0
	_boss_line.text = _t("UI_GUEST_INFO_BOSS_LINE").format({"night": boss_night}) \
			if entry and entry.is_boss and boss_night > 0 else ""
	_boss_line.visible = not _boss_line.text.is_empty()
	_bag_line.text = _t("UI_GUEST_INFO_IN_BAG").format({"count": entry.count}) if entry and entry.count > 1 else ""
	_bag_line.visible = not _bag_line.text.is_empty()


## Tag ids for an entry, most telling first: boss / beast, else guest / summon.
static func tags_for(p_entry: GuestLineupEntry) -> PackedStringArray:
	var tags := PackedStringArray()
	if p_entry == null or p_entry.guest == null:
		return tags
	var guest := p_entry.guest
	if p_entry.is_boss or guest.is_boss:
		tags.append("boss")
	if guest.is_mythical_beast:
		tags.append("beast")
	elif not guest.is_boss:
		tags.append("guest" if guest.is_core_guest else "summon")
	return tags


## The guest's ability text (its card text), or "No special ability.".
static func ability_text(guest: GuestDefinition) -> String:
	var text := guest.get_description().strip_edges() if guest else ""
	return text if not text.is_empty() else _t("UI_GUEST_INFO_NO_ABILITY")


func get_name_text() -> String:
	return _name_label.text


func get_count_text() -> String:
	return _count_label.text


func get_ability_text() -> String:
	return _ability_label.text


func get_tag_texts() -> PackedStringArray:
	var out := PackedStringArray()
	for chip in _tags.get_children():
		out.append((chip.get_child(0) as Label).text)
	return out


func get_boss_line() -> String:
	return _boss_line.text


# =============================================================================
# Pieces
# =============================================================================

func _section(key: String) -> Label:
	var label := OverlayTheme.make_label(_t(key).to_upper(), "caps", 13, MUTED)
	label.name = "Section_" + key.trim_prefix("UI_GUEST_INFO_").to_lower()
	return label


func _rule() -> Control:
	var rule := ColorRect.new()
	rule.color = Color(Style.BRONZE_GOLD, 0.55)
	rule.custom_minimum_size = Vector2(0.0, 1.0)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule


func _tag_chip(tag: String) -> PanelContainer:
	var spec: Array = TAGS[tag]
	var chip := PanelContainer.new()
	chip.name = "Tag_" + tag
	var box := StyleBoxFlat.new()
	box.bg_color = spec[1]
	box.set_corner_radius_all(3)
	box.content_margin_left = 8.0
	box.content_margin_right = 8.0
	box.content_margin_top = 2.0
	box.content_margin_bottom = 2.0
	chip.add_theme_stylebox_override("panel", box)
	chip.add_child(OverlayTheme.make_label(_t(spec[0]).to_upper(), "caps", 12, spec[2]))
	return chip


func _stat_chip(icon: String, value: int) -> HBoxContainer:
	var chip := HBoxContainer.new()
	chip.name = "Stat_" + icon
	chip.add_theme_constant_override("separation", 6)
	var glyph := StatIcon.new()
	glyph.icon = icon
	chip.add_child(glyph)
	var text := _t("UI_COINS").format({"count": value}) if icon == "coin" \
			else "%s %d" % [GuestStatIcons.need_name(icon), value]
	var label := OverlayTheme.make_label(text, "bold", 18, Style.CREAM)
	label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	chip.add_child(label)
	return chip


func _keyword_row(header: String, line: String) -> VBoxContainer:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	row.add_child(OverlayTheme.make_label(header, "bold", 15, Style.CHAMPAGNE))
	var body := OverlayTheme.make_label(line, "body", 15, MUTED)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.custom_minimum_size.x = WIDTH - 36.0
	row.add_child(body)
	return row


## Frees a container's children now (never called from inside one of them).
static func _clear(container: Node) -> void:
	for child in container.get_children():
		container.remove_child(child)
		child.free()


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))


## One stat icon (GuestStatIcons) as a small Control.
class StatIcon:
	extends Control

	var icon: String = "food"

	func _init() -> void:
		custom_minimum_size = Vector2(26.0, 26.0)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		GuestStatIcons.draw_icon(self, icon, size * 0.5, 1.7, Color(0.098, 0.071, 0.094))
