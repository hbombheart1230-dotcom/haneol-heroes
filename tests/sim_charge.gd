class_name SimCharge
extends RefCounted
## 시뮬 봇의 4번 기 모으기 (B6, 메인 2026-12-01: "4번 짧게/길게가 전략의 핵심인데 봇이 안 써서 측정에 안 잡힌다").
## 실제 한 손 제스처 그대로 (제자리 꾹 → 모으기 → 떼기, SkillCaster.gesture_*): 모으는 시간 동안 걷지 못하는 값을 봇도 치른다.
##   피하는 봇: 원거리 무리(같은 쏘기 적 셋 이상이 사거리 안)거나 가장 가까운 적이 멀면 길게(다 모음), 연타 중 조금 떨어진 적엔 짧게.
##   서툰 봇: 적이 가까우면 아무 때나 짧게.
## 끔/켬은 ENABLED. 기본 켬 (메인 2026-12-01: 켜면 피하는 봇이 사람처럼 4번을 써서 한산 4→6·경복궁 5→6), HH_CHARGE_AI=0이면 끔.

static var ENABLED: bool = OS.get_environment("HH_CHARGE_AI") != "0"
const FINGER := 7  # 다른 터치와 겹치지 않는 손가락 번호
## 짧게 모으는 시간(초, 제스처 꾹 문턱 hold_threshold보다 조금 길게)과 길게 = 다 모음(kit.full_charge_time).
const SHORT := 0.3
## 원거리 무리로 보는 쏘기 적 수, 멀다고 보는 거리(px), 짧게 쓸 '조금 떨어진' 거리 위 끝(px).
## 멀리 서는 영웅(탭 거리 RANGED_TAP 이상, 세종 520)은 탭 거리에 묶는다 (탭 + FAR_PAST_TAP · 탭 + NEAR_BAND):
## 고정 320이면 세종은 늘 '멀어' 길게만 모으며 서 있던 것 (B6 2026-12-01 cover·fire·hazard sim이 깨짐). 근접 영웅은 그대로.
const VOLLEY_COUNT := 3
const FAR := 320.0
const NEAR_MAX := 300.0
const RANGED_TAP := 400.0
const FAR_PAST_TAP := 150.0
const NEAR_BAND := 130.0

var _hold_left := -1.0
var casts := 0
var long_casts := 0


func holding() -> bool:
	return _hold_left >= 0.0


## 판(run)이 끝날 때: 쥐고 있던 모으기를 놓지 않고 그만둔다 (다음 판이 IDLE이면 tick을 안 불러 영웅이 모으는 자세로 묶여 있던 것,
## test_boss_chase_report kite gap, 통합 2026-12-01).
func stop(sim: BossSim) -> void:
	if holding():
		sim.caster.gesture_cancel(FINGER)
		_hold_left = -1.0


## 한 틱. 반환: 이번 틱에 봇이 모으는 중이면 true (그동안 탭·다가가기를 하지 않는다).
## danger: 봇이 지금 걸어서 비켜야 하는 것(장치 줄 등)이 있음 — 모으는 동안은 못 걸으니 쥔 것을 바로 놓고, 새로 모으지 않는다.
func tick(sim: BossSim, list: Array, sloppy: bool, dt: float, danger: bool = false) -> bool:
	var c := sim.caster
	if holding():
		_hold_left -= dt
		c.gesture_move(FINGER, Vector2.ZERO, sim._t)
		if _hold_left < 0.0 or danger or sim.player.is_dashing():
			if not sim.player.is_dashing():
				c.gesture_up(FINGER, sim._t)
			else:
				c.gesture_cancel(FINGER)
			_hold_left = -1.0
		return holding()
	if not ENABLED or danger or c.kit == null or not c.is_ready(SkillCaster.Slot.CHARGE) or sim.player.is_dashing():
		return false
	var near := _nearest(sim, list)
	if near == null:
		return false
	var d := near.global_position.distance_to(sim.player.global_position)
	var hold := -1.0
	var ranged := sim.tap_range >= RANGED_TAP
	var near_max := sim.tap_range + NEAR_BAND if ranged else NEAR_MAX
	var far := sim.tap_range + FAR_PAST_TAP if ranged else FAR
	if sloppy:
		if d <= near_max:
			hold = SHORT
	elif _volley(sim, list) or d > far:
		hold = c.kit.full_charge_time + 0.05
	elif d > sim.tap_range and d <= near_max:
		hold = SHORT
	if hold < 0.0:
		return false
	sim.player.facing = (near.global_position - sim.player.global_position).normalized()
	sim.player.set_move_input(Vector2.ZERO)
	if not c.gesture_down(FINGER, Vector2.ZERO, sim._t):
		return false
	_hold_left = hold
	casts += 1
	long_casts += 1 if hold > SHORT else 0
	return true


static func _nearest(sim: BossSim, list: Array) -> Enemy:
	var best: Enemy = null
	var bd := INF
	for e: Enemy in list:
		if not is_instance_valid(e) or e.health.is_dead():
			continue
		var d := e.global_position.distance_to(sim.player.global_position)
		if d < bd:
			bd = d
			best = e
	return best


## 쏘기 적이 VOLLEY_COUNT 이상 그 사거리 안에 있다 (원거리 대형).
static func _volley(sim: BossSim, list: Array) -> bool:
	var n := 0
	for e: Enemy in list:
		if is_instance_valid(e) and not e.health.is_dead() and e.attack and e.attack.is_shoot() \
				and e.global_position.distance_to(sim.player.global_position) <= e.attack.data.trigger_range:
			n += 1
	return n >= VOLLEY_COUNT
