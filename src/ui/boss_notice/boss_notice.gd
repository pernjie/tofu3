class_name BossNotice
extends RefCounted

## The rules and words of the act boss's advance notice, shared by the Hub's kōsatsu board
## (KosatsuBoard) and the Night HUD's mini notice (HanafudaBossBadge):
##
##   - shown only on Nights BEFORE the boss's Night (night < boss_night). On its Night the boss
##     stands at the end of the Hub lineup instead (GuestLineupData.boss_in_lineup), and after it
##     the notice has been torn down;
##   - worded from the boss's data: GuestDefinition.boss_notice_key (a locales/en.csv row with
##     {name} and {night}), else UI_BOSS_NOTICE_DEFAULT ("{name} arrives on Night {night}").

const DEFAULT_KEY: String = "UI_BOSS_NOTICE_DEFAULT"


## True while the act's boss is still to come: a boss, a known Night, and an earlier Night now.
static func is_shown(boss: GuestDefinition, night: int, boss_night: int) -> bool:
	return boss != null and boss_night > 0 and night < boss_night


## The locales/en.csv key that words `boss`'s notice: its own, if it has one with a row, else
## the default.
static func notice_key(boss: GuestDefinition) -> String:
	if boss and not boss.boss_notice_key.is_empty() and _has_row(boss.boss_notice_key):
		return boss.boss_notice_key
	return DEFAULT_KEY


## "Beware: the Monkey King comes on Night 5" (or the default wording). "" without a boss.
static func notice_text(boss: GuestDefinition, boss_night: int) -> String:
	if boss == null:
		return ""
	return _t(notice_key(boss)).format({"name": boss.get_display_name(), "night": boss_night})


static func _has_row(key: String) -> bool:
	return _t(key) != key


static func _t(key: String) -> String:
	return String(TranslationServer.translate(key))
