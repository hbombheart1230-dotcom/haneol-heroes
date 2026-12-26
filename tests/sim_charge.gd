class_name SimCharge
extends RefCounted
## 시뮬 봇의 4번 기 모으기 (B6, 메인 2026-12-01: "4번 짧게/길게가 전략의 핵심인데 봇이 안 써서 측정에 안 잡힌다").
## 실제 한 손 제스처 그대로 (제자리 꾹 → 모으기 → 떼기, SkillCaster.gesture_*): 모으는 시간 동안 걷지 못하는 값을 봇도 치른다.
##   피하는 봇: 원거리 무리(같은 쏘기 적 셋 이상이 사거리 안)거나 가장 가까운 적이 멀면 길게(다 모음), 연타 중 조금 떨어진 적엔 짧게.
##   서툰 봇: 적이 가까우면 아무 때나 짧게.
## 끔/켬은 ENABLED. 기본 켬 (메인 2026-12-01: 켜면 피하는 봇이 사람처럼 4번을 써서 한산 4→6·경복궁 5→6), HH_CHARGE_AI=0이면 끔.

static var ENABLED: bool = OS.get_environment("HH_CHARGE_AI") != "0"
const FINGER := 7  # 다른 터치와 겹치지 않는 손가락 번호
## 짧게 = 모으기 시작 + 첫 마디(SkillGesture.min_charge_time, 12-08부터 첫 마디 전엔 안 나감)를 막 넘긴 만큼.
## 길게 = 예전과 같은 모은 양 (예전 문턱 0.3초에서 1.05초 누름 = 0.75): 문턱만 늦어진 만큼 더 쥔다.
const SHORT := 0.3  # 예전 짧게 (문턱 그대로): long_casts 셈에만
const OLD_THRESHOLD := 0.3
const OVER := 0.03
## 원거리 무리로 보는 쏘기 적 수, 멀다고 보는 거리(px), 짧게 쓸 '조금 떨어진' 거리 위 끝(px). 영웅 모두 같은 값:
## 세종만 탭 거리에 묶었더니(520 + 150) 덜 모아 경복궁 피하는 봇이 6/6 → 4/6 (B6 v3, 2026-12-01). 장치 시험 셋은 봇 4번을 꺼서 상관없다.
const VOLLEY_COUNT := 3
const FAR := 320.0
const NEAR_MAX := 300.0

var _hold_left := -1.0
var casts := 0
var long_casts := 0


func holding() -> bool:
	return _hold_left >= 0.0


## 판(run)이 끝날 때: 쥐고 있던 모으기를 놓지 않고 그만둔다 (다음 판이 IDLE이면 tick을 안 불러 영웅이 모으는 자세로 묶여 있던 것,
## test_boss_chase_report kite gap, 통합 2026-12-01).
## 쥔 손가락을 뗀다 (사람이 떼는 것과 같은 길: 모은 만큼 나간다). 숨죽이기 창에서 아는 손이 쓴다.
func release(sim: BossSim) -> void:
	if holding():
		_let_go(sim)
		_hold_left = -1.0


func stop(sim: BossSim) -> void:
	if holding():
		_drop(sim)
		_hold_left = -1.0


## 진짜 손 받는 곳으로 넣는 판(BotFinger)이면 그 손가락으로, 아니면 예전처럼 곧장.
func _let_go(sim: BossSim) -> void:
	if BotFinger.active():
		BotFinger.let_go()
	else:
		BotSwap.real(sim.caster.gesture_up.bind(FINGER, sim._t))


func _drop(sim: BossSim) -> void:
	if BotFinger.active():
		BotFinger.drop()
	else:
		BotSwap.real(sim.caster.gesture_cancel.bind(FINGER))


## 한 틱. 반환: 이번 틱에 봇이 모으는 중이면 true (그동안 탭·다가가기를 하지 않는다).
## danger: 봇이 지금 걸어서 비켜야 하는 것(장치 줄 등)이 있음 — 모으는 동안은 못 걸으니 쥔 것을 바로 놓고, 새로 모으지 않는다.
func tick(sim: BossSim, list: Array, sloppy: bool, dt: float, danger: bool = false) -> bool:
	var c := sim.caster
	if holding():
		_hold_left -= dt
		c.gesture_move(FINGER, Vector2.ZERO, sim._t)
		if _hold_left < 0.0 or danger or sim.player.is_dashing():
			if not sim.player.is_dashing():
				_let_go(sim)
			else:
				_drop(sim)
			_hold_left = -1.0
		return holding()
	if not ENABLED or danger or c.kit == null or not c.is_ready(SkillCaster.Slot.CHARGE) or sim.player.is_dashing():
		return false
	var near := _nearest(sim, list)
	if near == null:
		return false
	var d := near.global_position.distance_to(sim.player.global_position)
	var hold := -1.0
	var near_max := NEAR_MAX
	var far := FAR
	var long := false
	var close := close_reach(c)
	var head := _head(sim)
	# 4번 칼바람: 졸병 물결은 예전 규칙 (멀리 무리에 쏘면 칼바람이 뛰어들어 벤다 — 통합 12-09 한산 물결 시험이 이 규칙 기준)
	if close > 0.0 and head:  # 제자리 칼질 4번 (순신 칼바람 12-09): 우두머리·정예와 싸울 때는 사람처럼 그가 칼끝 안에 들 때 다 모아 쓴다
		d = head.global_position.distance_to(sim.player.global_position)  # 곁의 졸병에 헛쓰지 않게 (경복궁·묵포도 셋)
		near = head
		if d > close:
			return false
		long = not sloppy
	elif sloppy:
		if d > near_max:
			return false
	elif _volley(sim, list) or d > far:
		long = true
	elif not (d > sim.tap_range and d <= near_max):
		return false
	sim.player.facing = (near.global_position - sim.player.global_position).normalized()
	sim.player.set_move_input(Vector2.ZERO)
	if not (BotFinger.hold() if BotFinger.active() else BotSwap.real(c.gesture_down.bind(FINGER, Vector2.ZERO, sim._t))):
		return false
	var thr := c.input.threshold()
	if long:
		hold = c.kit.full_charge_time + 0.05 - OLD_THRESHOLD + thr
	else:
		hold = thr + SkillGesture.min_charge_time(c) + OVER
	_hold_left = hold
	casts += 1
	long_casts += 1 if long else 0
	return true


## 봇이 싸우는 상대가 우두머리·정예면 그 적 (아니면 null: 졸병 물결).
static func _head(sim: BossSim) -> Enemy:
	var a := sim.aim
	if not is_instance_valid(a) or a.health.is_dead() or a.data == null:
		return null
	return a if a.data.is_boss or a.data.is_elite else null


## 4번이 제자리 가까이 베는 기술이면 그 닿는 거리(px, 칼끝 85%), 아니면 -1 (멀리 쏘는 4번).
static func close_reach(c: SkillCaster) -> float:
	var ch := c.kit.charge if c.kit else null
	return (ch as BladeStormSkill).radius * 0.85 if ch is BladeStormSkill else -1.0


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
