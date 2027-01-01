# src/skills/intercept_result.gd
class_name InterceptResult
extends RefCounted

## Keys of the result dictionaries that on_pre_* interceptor skills write into and the
## firing code reads back (TriggerContext.*_result). The defaults are seeded by
## TriggerContext.with_*_result(); readers use .get(KEY, same default).
##
## Which result holds which key:
##   service_result      (on_pre_serve)        BLOCKED, FULFILLMENT_MULTIPLIER,
##                                             FULFILLMENT_BONUS, SERVE_BONUS,
##                                             COINS_INSTEAD_OF_STOCK, REPEAT_SERVICE, HITS
##   fulfillment_result  (on_pre_fulfill)      BLOCKED, FULFILLMENT_BONUS,
##                                             FULFILLMENT_MULTIPLIER
##   movement_result     (on_pre_move)         DIRECTION
##   encounter_result    (on_pre_encounter)    BLOCKED, BENEFIT_MULTIPLIER
##   entry_result        (on_pre_enter_stall)  BLOCKED, BLOCKED_BY (not seeded)
##   status_result       (on_pre_status)       BLOCKED
##   banish_result       (on_pre_banish)       BLOCKED

## bool: the intercepted action does not happen. Default false.
const BLOCKED := "blocked"
## Array of SkillInstance: every block_entry skill that blocked this entry, so a Wet
## charge can tell whether it was the only blocker. Not seeded; read with [].
const BLOCKED_BY := "blocked_by"
## int: added to the fulfillment before the multiplier (on_pre_serve) or after it
## (on_pre_fulfill). Default 0.
const FULFILLMENT_BONUS := "fulfillment_bonus"
## int: added once per serve, to the first hit only, before the multiplier (on_pre_serve:
## modify_fulfillment "once_per_serve", the Pilgrim's). FULFILLMENT_BONUS instead lands on
## every hit of a multi-hit serve (Sushi). Default 0.
const SERVE_BONUS := "serve_bonus"
## float: scales the fulfillment. Default 1.0.
const FULFILLMENT_MULTIPLIER := "fulfillment_multiplier"
## int: extra Coins the guest pays so a Stocked stall keeps its Stock. Default 0 (no offer).
const COINS_INSTEAD_OF_STOCK := "coins_instead_of_stock"
## bool: the guest starts another round at this Service stall after the serve. Default false.
const REPEAT_SERVICE := "repeat_service"
## int: how many times the serve's Fulfillment lands. Default 1.
const HITS := "hits"
## int: movement direction, 1 = forward, -1 = reverse. Default 1.
const DIRECTION := "direction"
## float: scales a beast encounter's benefits. Default 1.0.
const BENEFIT_MULTIPLIER := "benefit_multiplier"
