class_name DodgeTune
extends RefCounted
## 피할 틈 기준표 제안 시험 (12-22 메인, 보고만 — data/는 그대로): 시험 안에서 공격 목록 사본에만 예고를 늘이고 줄인다.
## 열쇠 "사슬 머리 이름#차례" (DodgeCalc.label, 0 = 머리). 값: dw = 예고에 더할 초 (보통 광폭 전 최종 값 기준),
## radius_mult = 넓이 배 (반지름·길이). 피해는 그대로.
## 제 박자 지키기: 예고에 더한 만큼 그 뒤 기다림(max(회복, 이어치기 틈 또는 쿨))에서 뺀다 (회복·틈 바닥 0.30초, 모자라면 사슬 다음 고리로).
## 예고를 줄이면 그만큼 그 뒤 쿨(이어치기면 틈)에 더한다. 광폭 뒤 빠르기 표시(BossSpeedAfter PRE/POST)도 새 값으로 다시 셈한다.

const FLOOR := 0.30

## 안 이름 → 우두머리 id → {열쇠: {dw, radius_mult}}.
const VARIANTS := {
	"prop": {
		"waegun_commander": {"3연_베기#0": {"dw": 0.45}, "3연_베기#1": {"dw": 0.45}, "3연_베기#2": {"dw": 0.25},
			"군기_꽂기#0": {"dw": 0.2}, "갈고리_당기기#0": {"dw": 0.2}},
		"boss_general": {"말_돌진#0": {"dw": 0.15}, "말_돌진#1": {"dw": 0.35}, "말_위_활·도끼#0": {"dw": 0.35},
			"도끼_내려찍기#0": {"dw": 0.15}, "올가미_낚기#0": {"dw": 0.1}},
		"myeongnyang_kurushima": {"뱃칼_베기#1": {"dw": -0.2}},
		"tsushima_pirate_chief": {"해적칼_쓸기#0": {"dw": -0.2}, "해적칼_쓸기#1": {"dw": -0.2}},
		"four_garrisons_chief": {"사냥_덫#0": {"dw": -0.25}, "칼_베기#0": {"dw": -0.3}},
		"mukpodo_squirrel": {"앞발_할퀴기#1": {"dw": -0.25}, "앞발_할퀴기#2": {"dw": -0.25}, "도토리_벼락#2": {"dw": -0.25},
			"도토리_벼락#3": {"dw": -0.25}},
		"noryang_shimazu": {"칼_베기#0": {"dw": -0.2}},
	},
	"waki_two": {"waegun_commander": {"3연_베기#0": {"dw": 0.64}, "3연_베기#1": {"dw": 0.64}}},
	"waki_two_min0": {"waegun_commander": {"3연_베기#0": {"dw": 0.17}, "3연_베기#1": {"dw": 0.17}}},
	"waki_reach": {"waegun_commander": {"3연_베기#0": {"dw": 0.25, "radius_mult": 0.8}, "3연_베기#1": {"dw": 0.25, "radius_mult": 0.8}}},
}


static func of(variant: String, boss_id: StringName) -> Dictionary:
	var v: Dictionary = VARIANTS.get(variant, {})
	return v.get(String(boss_id), {})


## 목록 사본: 사슬마다 사본 (같은 목록 안 같은 고리는 같은 사본 — 한 번만 손댄다).
static func apply_list(e: EnemyData, list: Array, tune: Dictionary) -> Array:
	if tune.is_empty():
		return list
	var memo := {}
	var touched := {}
	var out: Array = []
	for x in list:
		var root := _copy(x as EnemyAttackData, memo)
		out.append(root)
		var links := DodgeCalc.chain(root)
		var carry := 0.0
		for i in links.size():
			var d: EnemyAttackData = links[i]
			var key := "%s#%d" % [DodgeCalc.label(root), i]
			var t: Dictionary = tune.get(key, {})
			if not t.is_empty() and not touched.has(d):
				touched[d] = true
				_reach(d, float(t.get("radius_mult", 1.0)))
				var dw := float(t.get("dw", 0.0))
				d.windup = maxf(d.windup + dw, 0.05)
				_post_windup(e, d)
				carry += dw
			if carry != 0.0:
				carry = _absorb(d, carry, i + 1 < links.size())
	return out


static func _copy(a: EnemyAttackData, memo: Dictionary) -> EnemyAttackData:
	if a == null:
		return null
	if memo.has(a):
		return memo[a]
	var c := a.duplicate() as EnemyAttackData
	memo[a] = c
	c.follow_up = _copy(a.follow_up, memo)
	return c


static func _reach(d: EnemyAttackData, k: float) -> void:
	if is_equal_approx(k, 1.0):
		return
	d.radius *= k
	d.length *= k


## 더한 예고 dw를 이 고리 뒤 기다림에서 뺀다 (음수면 더한다). 다 못 뺀 몫을 돌려준다 (다음 고리로).
static func _absorb(d: EnemyAttackData, dw: float, chained: bool) -> float:
	var nxt := d.follow_gap if chained else maxf(d.cooldown, d.miss_recovery)
	var wait := maxf(d.recovery, nxt)
	var want := maxf(wait - dw, FLOOR)
	var old := {"r": d.recovery, "c": d.cooldown, "g": d.follow_gap, "m": d.miss_recovery}
	if dw > 0.0:
		d.recovery = minf(d.recovery, want)
		if chained:
			d.follow_gap = minf(d.follow_gap, want)
		else:
			d.cooldown = minf(d.cooldown, want)
			d.miss_recovery = minf(d.miss_recovery, want)
	elif chained:
		d.follow_gap = maxf(d.follow_gap, want)
	else:
		d.cooldown = maxf(d.cooldown, want)
	_post_waits(d, old)
	var now := maxf(d.recovery, d.follow_gap if chained else maxf(d.cooldown, d.miss_recovery))
	return dw - (wait - now)


## 광폭 뒤 표시: 예고는 뒤 단계 규칙(BossSpeed.windup, 틀 바닥)으로 새 값에서 다시, 기다림은 같은 비율로.
static func _post_windup(e: EnemyData, d: EnemyAttackData) -> void:
	if not d.has_meta(BossSpeedAfter.POST):
		return
	var post := BossSpeed.chosen_after()
	var fr := e.boss_feel.frame if e.boss_feel else null
	var lo := (fr.chain_min_tell if d.frame_hp_frac > 0.0 else fr.read_min_windup) if fr else (post.chain_floor if d.frame_hp_frac > 0.0 else post.read_floor)
	var q: Dictionary = (d.get_meta(BossSpeedAfter.PRE) as Dictionary).duplicate()
	var p: Dictionary = (d.get_meta(BossSpeedAfter.POST) as Dictionary).duplicate()
	q["w"] = d.windup
	p["w"] = BossSpeed.windup(d.windup, post.windup_mult, lo)
	d.set_meta(BossSpeedAfter.PRE, q)
	d.set_meta(BossSpeedAfter.POST, p)


static func _post_waits(d: EnemyAttackData, old: Dictionary) -> void:
	if not d.has_meta(BossSpeedAfter.POST):
		return
	var q: Dictionary = (d.get_meta(BossSpeedAfter.PRE) as Dictionary).duplicate()
	var p: Dictionary = (d.get_meta(BossSpeedAfter.POST) as Dictionary).duplicate()
	var now := {"r": d.recovery, "c": d.cooldown, "g": d.follow_gap, "m": d.miss_recovery}
	for k in now:
		var o := float(old[k])
		if o > 0.0001 and not is_equal_approx(o, float(now[k])):
			p[k] = float(p[k]) * float(now[k]) / o
		q[k] = now[k]
	d.set_meta(BossSpeedAfter.PRE, q)
	d.set_meta(BossSpeedAfter.POST, p)
