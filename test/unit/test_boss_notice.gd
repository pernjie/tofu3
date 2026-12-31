# test/unit/test_boss_notice.gd
extends GutTest

## The act boss's advance notice: posted only on Nights before the boss's Night (the Hub's
## kōsatsu board and the Night HUD's mini notice), worded per boss from data
## (GuestDefinition.boss_notice_key) with a default for bosses without their own line.

const BossBadge = preload("res://src/ui/hanafuda/hanafuda_boss_badge.gd")
const TopHud = preload("res://src/ui/hanafuda/hanafuda_top_hud.gd")


func _def(id: String) -> GuestDefinition:
	return ContentRegistry.get_definition("guests", id)


## A boss with no notice of its own (a fresh definition, named from its id).
func _plain_boss() -> GuestDefinition:
	var boss := GuestDefinition.new()
	boss.id = "old_kitsune"
	boss.is_boss = true
	return boss


func test_notice_is_shown_only_before_the_boss_night():
	var boss := _def("monkey_king")
	assert_true(BossNotice.is_shown(boss, 1, 5))
	assert_true(BossNotice.is_shown(boss, 4, 5))
	assert_false(BossNotice.is_shown(boss, 5, 5), "on its Night it stands in the lineup instead")
	assert_false(BossNotice.is_shown(boss, 6, 5), "after its Night the notice is torn down")
	assert_false(BossNotice.is_shown(null, 1, 5), "no boss")
	assert_false(BossNotice.is_shown(boss, 1, 0), "no boss Night planned")


func test_monkey_king_and_tengu_have_their_own_wording():
	assert_eq(BossNotice.notice_key(_def("monkey_king")), "GUEST_MONKEY_KING_NOTICE")
	assert_eq(BossNotice.notice_text(_def("monkey_king"), 5), "Beware: the Monkey King comes on Night 5")
	assert_eq(BossNotice.notice_key(_def("tengu")), "GUEST_TENGU_NOTICE")
	assert_eq(BossNotice.notice_text(_def("tengu"), 3), "Mind the mountain winds: the Tengu descends on Night 3")


func test_a_boss_without_its_own_line_gets_the_default_wording():
	var boss := _plain_boss()
	assert_eq(BossNotice.notice_key(boss), BossNotice.DEFAULT_KEY)
	assert_eq(BossNotice.notice_text(boss, 5), "Old Kitsune arrives on Night 5")
	boss.boss_notice_key = "GUEST_NOBODY_NOTICE"
	assert_eq(BossNotice.notice_key(boss), BossNotice.DEFAULT_KEY, "a key without a locale row falls back")
	assert_eq(BossNotice.notice_text(null, 5), "")


func test_kosatsu_board_is_posted_before_the_boss_night_and_hidden_from_it():
	var board := KosatsuBoard.new()
	add_child_autofree(board)
	assert_false(board.is_posted(), "nothing posted until a boss is set")
	board.set_notice(_def("monkey_king"), 5, 1)
	assert_true(board.is_posted())
	assert_eq(board.get_notice_text(), "Beware: the Monkey King comes on Night 5")
	assert_eq(board.get_boss().id, "monkey_king")
	assert_eq(board.get_boss_night(), 5)
	board.set_notice(_def("monkey_king"), 5, 4)
	assert_true(board.is_posted(), "the Night before")
	board.set_notice(_def("monkey_king"), 5, 5)
	assert_false(board.is_posted(), "the boss's own Night")
	board.set_notice(_def("monkey_king"), 5, 7)
	assert_false(board.is_posted(), "after the boss Night")


func test_kosatsu_board_click_emits_pressed():
	var board := KosatsuBoard.new()
	add_child_autofree(board)
	board.set_notice(_def("tengu"), 5, 2)
	watch_signals(board)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	board._gui_input(click)
	assert_signal_emitted(board, "pressed")


func test_hud_boss_badge_shows_only_before_the_boss_night():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.set_night(1)
	hud.set_boss(_def("monkey_king"), 5)
	var badge: BossBadge = hud.get_boss_badge()
	assert_true(badge.visible, "Night 1: the mini notice is up")
	assert_eq(badge.get_current_night(), 1)
	hud.set_night(4)
	assert_true(badge.visible)
	hud.set_night(5)
	assert_false(badge.visible, "the boss's Night: no notice")
	hud.set_night(6)
	assert_false(badge.visible)
	hud.set_boss(_def("tengu"), 9)
	assert_true(badge.visible, "a new act's boss posts again")
	hud.set_boss(null, 0)
	assert_false(badge.visible)


func test_hud_boss_badge_follows_set_boss_after_set_night():
	var hud: TopHud = TopHud.new()
	add_child_autofree(hud)
	hud.set_night(5)
	hud.set_boss(_def("monkey_king"), 5)
	assert_false(hud.get_boss_badge().visible, "set on the boss Night itself: hidden")
	assert_eq(hud.get_boss_badge().get_boss_night(), 5)
