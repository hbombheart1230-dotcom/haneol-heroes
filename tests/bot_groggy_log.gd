class_name BotGroggyLog
extends RefCounted
## 대장 무력화를 어디서 얻었나 (12-23 메인: 사용자는 23을 쉽다고 했는데 손 패널은 어렵다고 했다 — 기세(BossMomentum, 큰 수를 아슬하게 세 번 피하면 금빛 그로기)가
## 손들에게 얼마나 나오는지 본다). 재기만 한다 (움직임 안 바꿈, 봇 판 그대로).
##  - n: 까닭별 무력화 수. 그로기(피해 배율이 붙는 것): momentum(기세) · answer(필살 답·셈 막대) · dodge_last(필살 마지막 칼 피함) · banner(군기 꺾음) · other
##    그로기가 아닌 것: stagger (휘청 셈이 차서 잠깐 휘청, 피해 배율 없음)
##  - hp: 까닭별로 그 무력화 동안 깎인 대장 체력 몫 (최대 체력 대비, 합)
##  - big: 기세 칸이 찰 수 있는 큰 수가 친 수 · dash_in: 그 가운데 영웅이 칠 때 앞 읽기 창(read_window) 안에 내닫은 수 · stack: 실제로 칸이 찬 수 · broken: 무력화 중이라 안 센 수
##  - ring: 광폭 외침 동안 [roar_s 외침 초, in_s 그 가운데 고리 바깥 반지름(r) 안에 있은 초, dmg 고리의 영웅 피해 값 (HH_AP_RING_DMG로 바꿨으면 그 값)]
##  - gap: 큰 수가 칠 때 '마지막 내닫기를 시작한 지 몇 초'의 합과 수 (평균 = gap[0] ÷ gap[1], 내닫은 적 없으면 안 셈)
const NEAR := 1.0  # 까닭이 된 일(답함·마지막 칼 피함·군기)과 무력화가 열린 때 사이 (초, 예고 중이면 친 뒤로 밀리므로 넉넉히)

static var c := {}
static var _stacks := 0
static var _count := 0
static var _strikes := 0
static var _mom_due := false
static var _ans := 0
static var _ans_at := -INF
static var _dodge := 0
static var _dodge_at := -INF
static var _flags := 0
static var _flag_at := -INF
static var _ms_at := -INF  ## 마지막 기세 휘청 (빌드 24)
static var _src := ""
static var _hp0 := 0
static var _max := 1
static var _last_hp := 0


static func reset() -> void:
	c = {"n": {}, "hp": {}, "big": 0, "dash_in": 0, "stack": 0, "broken": 0, "gap": [0.0, 0], "ring": {"roar_s": 0.0, "in_s": 0.0, "dmg": FrenzyRing.ring_data().hero_damage, "r": 0.0}}
	_stacks = 0
	_count = 0
	_strikes = 0
	_mom_due = false
	_ans = 0
	_dodge = 0
	_flags = 0
	_ans_at = -INF
	_dodge_at = -INF
	_flag_at = -INF
	_ms_at = -INF
	_src = ""


## 순수 (시험용): 기세가 짧은 휘청으로 쓰였나 — 기세 휘청이 방금(0.5초 안) 났다 (빌드 24부터. 23에는 그 휘청이 없어 늘 false).
static func spent(stag_ago: float) -> bool:
	return stag_ago <= 0.5


## 순수 (시험용): 그로기가 열린 순간의 까닭 — 기세가 걸려 있으면 기세, 아니면 가장 가까운 일.
static func source(groggy: bool, mom_due: bool, ans_ago: float, dodge_ago: float, flag_ago: float) -> String:
	if not groggy:
		return "stagger"
	if mom_due:
		return "momentum"
	if ans_ago <= NEAR:
		return "answer"
	if dodge_ago <= NEAR:
		return "dodge_last"
	if flag_ago <= NEAR:
		return "banner"
	return "other"


static func tick(boss: Enemy, p: Player, now: float) -> void:
	if c.is_empty():
		return
	if boss == null or not is_instance_valid(boss) or boss.health == null:
		return  # 쓰러졌으면 report가 닫는다 (남은 체력 전부를 그 무력화에)
	_max = maxi(boss.health.max, 1)
	_last_hp = maxi(boss.health.current, 0)
	if BossFrenzyRoar.roaring(boss):  # 광폭 외침 동안 고리 바깥 반지름 안에 있은 시간 (12-23 초대형 고리 살피기)
		var outer := maxf(BotRingLeave.ring_r(boss), float(c["ring"]["r"]))  # 그려진 고리의 반지름 (빌드마다 식이 달라도 같게)
		c["ring"]["r"] = snappedf(outer, 1.0)
		c["ring"]["roar_s"] += 1.0 / 60.0
		if outer > 0.0 and p.global_position.distance_to(boss.global_position) <= outer:  # 참자리: 셈만
			c["ring"]["in_s"] += 1.0 / 60.0
	# 빌드 25: 대장 디버프 (걸린 수·빠져나온 수 — BossDebuff.LANDED·BROKEN), 붙들려 있던 초, 광폭 새 기술을 끝까지 친 수 (BossFrenzySkill.COUNT). 셈만.
	c["debuff"] = [int(boss.get_meta(&"boss_debuff_landed", 0)), int(boss.get_meta(&"boss_debuff_broken", 0))]
	c["held_s"] = snappedf(float(c.get("held_s", 0.0)) + (1.0 / 60.0 if p.has_meta(&"boss_debuffed") and boss.has_meta(&"boss_debuff") else 0.0), 0.01)
	c["fz_skill"] = int(boss.get_meta(&"frenzy_skill_count", 0))
	var ms := int(boss.get_meta(&"momentum_staggers", 0))  # 빌드 24: 기세가 차면 짧은 휘청 (BossMomentum.COUNT — 23에는 없어 0)
	if ms > int(c.get("mom_stag", 0)):
		_ms_at = now
		_mom_due = false  # 기세는 그 휘청에 쓰였다: 다음 그로기를 기세로 적지 않는다 (12-23 commander-attack: 답으로 연 그로기가 기세로 적히던 것)
	c["mom_stag"] = ms
	var f := BossFrame.of(boss)
	var st := BossMomentum.stacks(boss)
	if st != _stacks:
		c["stack"] += 1
		_mom_due = _mom_due or (st < _stacks and not spent(now - _ms_at))  # 다 차서 0으로: 다음 그로기는 기세 (휘청으로 쓰였으면 아님)
		_stacks = st
	var ans := int(boss.get_meta(BossPilsalAnswer.OK, 0)) + int(boss.get_meta(BossBreakCheck.OK, 0)) + int(boss.get_meta(PilsalCounterAnswer.OKS, 0))
	if ans > _ans or BossBreakCheck.checking(boss):
		_ans_at = now
	_ans = ans
	var dg := int(boss.get_meta(BossPilsalDodge.OKS, 0))
	if dg > _dodge:
		_dodge_at = now
	_dodge = dg
	var fl := (boss.get_meta(BossFrame.PLANTS, []) as Array).size()
	if fl < _flags:
		_flag_at = now
	_flags = fl
	if boss.attack and boss.attack.strikes != _strikes:
		_strikes = boss.attack.strikes
		if f and BossMomentum.big(boss, boss.attack.last_struck):
			c["big"] += 1
			c["broken"] += 1 if BossBreak.broken(boss) else 0
			c["dash_in"] += 1 if p.dashed_within(f.read_window) else 0
			if p.dashed_within(30.0):
				c["gap"][0] += p._since_dash_start
				c["gap"][1] += 1
	var n := int(boss.get_meta(BossBreak.COUNT, 0))
	if n != _count:
		_count = n
		_end()
		_src = source(boss.has_meta(BossFrame.GROGGY), _mom_due, now - _ans_at, now - _dodge_at, now - _flag_at)
		_mom_due = false if _src == "momentum" else _mom_due
		c["n"][_src] = int(c["n"].get(_src, 0)) + 1
		_hp0 = _last_hp
	elif _src != "" and not BossBreak.broken(boss):
		_end()


## 열려 있던 무력화를 닫는다: 그동안 깎인 체력 몫을 까닭에 더한다 (대장이 쓰러졌으면 남은 체력 전부).
static func _end() -> void:
	if _src == "":
		return
	c["hp"][_src] = snappedf(float(c["hp"].get(_src, 0.0)) + float(_hp0 - _last_hp) / _max, 0.001)
	_src = ""


static func report(boss_dead: bool) -> Dictionary:
	if boss_dead:
		_last_hp = 0
	_end()
	return c.duplicate(true)
