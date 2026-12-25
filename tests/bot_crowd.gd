class_name BotCrowd
extends RefCounted
## 물결·끝없는 싸움에서 4번(기 모으기)을 무리에 쓴다 (12-26 넓히기, HH_BOT_CROWD=1. 비움 = 예전 그대로) + 4번을 몇 번 썼나 세기 (늘, 읽기만).
## 그 전 봇: 졸병 물결의 4번은 SimCharge의 옛 규칙뿐 — 가장 가까운 적이 탭 거리 밖이거나 쏘는 적이 셋 넘을 때만. 무리에 둘러싸이면 (가장 값질 때) 한 번도 안 모았고,
##   칼바람(제자리 4번)도 물결의 중장에게는 안 썼다 (bot.aim이 대장전에서만 찬다).
## 이제: 닿는 곳에 적이 cr_n만큼 모였고 (중장은 ELITE명 몫) 알아챈 예고가 없으면 그쪽을 보고 모은다. 모으다 위험하면 놓는 것은 SimCharge 그대로 (걷지 못하는 값도 그대로).
## 대장전은 안 건드린다. 값은 모두 [짐작]이고 이김 수에 맞추지 않았다.

const AXES := {
	"cr_n": [3.0, 7.0, 0.0, -0.3, 1.0],    # 이만큼 모이면 모은다 (욕심 많은 사람은 적게 모여도)
	"cr_full": [0.0, 1.0, 0.5, 0.0, 1.0],  # 다 모으는 몫 (아니면 짧게)
	"cr_see": [0.3, 1.0, 0.5, 0.0, 1.0],   # 볼 때마다 떠올리는 몫
}
const LOOK := 1.0
const REACH := 280.0  ## 멀리 쏘는 4번이 무리로 보는 거리
const ELITE := 3

static var ON: bool = OS.get_environment("HH_BOT_CROWD") == "1"
static var c := {}
static var _look := 0.0
static var _n := 0
static var _casts := 0


static func reset() -> void:
	c = {}
	_look = 0.0
	_n = 0
	_casts = 0


static func add_axes(p: Dictionary, who: int) -> void:
	if ON:
		for k: String in AXES:
			p[k] = snappedf(BotPersona.axis_of(who, k, AXES[k]), 0.001)


## 순수: 이 무리에 모을 만한가.
static func worth(foes: int, elites: int, need: float) -> bool:
	return foes + elites * (ELITE - 1) >= need


## 매 틱 (BotDecision, 4번 틱 바로 뒤): 쓴 수를 물결별로 [쓴 수, 그때까지 다 모은 수(판 합), 새 규칙으로 쓴 수].
static func saw(ch: SimCharge, wave: String, mine: bool) -> void:
	if ch.casts < _casts:
		_casts = 0
	if ch.casts > _casts:
		var x: Array = c.get_or_add(wave, [0, 0, 0])
		x[0] += ch.casts - _casts
		x[1] = ch.long_casts
		x[2] += 1 if mine else 0
	_casts = ch.casts


## 모으기를 시작했으면 true (이어서 쥐고 놓는 것은 SimCharge.tick).
static func start(bot: StageSim, list: Array, seen: Array, boss: Enemy, danger: bool, now: float) -> bool:
	if not ON or boss != null or danger or not seen.is_empty() or now < _look or bot.charge.holding() or bot.player.is_dashing():
		return false
	var k := bot.caster
	if not SimCharge.ENABLED or k.kit == null or not k.is_ready(SkillCaster.Slot.CHARGE):
		return false
	var p := bot.player
	var at := p.global_position
	var reach := SimCharge.close_reach(k)
	reach = reach if reach > 0.0 else REACH
	var foes := 0
	var elites := 0
	var mid := Vector2.ZERO
	for e: Enemy in list:
		if e.global_position.distance_to(at) <= reach:
			foes += 1
			elites += 1 if e.data and e.data.is_elite else 0
			mid += e.global_position
	if not worth(foes, elites, BotHands.f("cr_n")):
		return false
	_n += 1
	_look = now + LOOK * BotRng.range_f(&"cr_look", [_n], 0.6, 1.4)
	if BotRng.f(&"cr_see", [_n]) >= BotHands.f("cr_see"):
		return false
	var to := mid / foes - at
	if to.length() > 1.0:
		p.facing = to.normalized()
	p.set_move_input(Vector2.ZERO)
	if not k.gesture_down(SimCharge.FINGER, Vector2.ZERO, bot._t):
		return false
	var full := BotRng.f(&"cr_full", [_n]) < BotHands.f("cr_full")
	var thr := k.input.threshold()
	bot.charge._hold_left = k.kit.full_charge_time + 0.05 - SimCharge.OLD_THRESHOLD + thr if full else thr + SkillGesture.min_charge_time(k) + SimCharge.OVER
	bot.charge.casts += 1
	bot.charge.long_casts += 1 if full else 0
	return true
