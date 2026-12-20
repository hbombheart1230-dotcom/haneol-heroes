class_name BossSpeedAfter
extends RefCounted
## 광폭 뒤 빠르기 (사용자 12-20 "광폭전 보통 광폭후 아주 빠르게", 스위치 '광폭 전 빠르기'·'광폭 후 빠르기'):
## 판 시작 때 (BossSpeed.apply) 우두머리 데이터 사본의 공격마다 광폭 전 단계(pre)와 광폭 후 단계(post)로 다시 짠 값
## (예고·회복·쿨타임·늦게 치기·몫)을 표시로 붙여 둔다. 광폭이 공격 목록을 갈아 끼울 때 (BossFrenzy.tuned_for) 그 차이만큼
## 옮긴다 — 단계 배율·능력치 배율 같은 다른 손질은 그대로 남는다. 이동은 외침이 끝나 돌아올 때 post/pre 배.
## 뽑기 기술(판 시작 뒤 더함)은 표시가 없어 그대로. 원본 .tres는 건드리지 않는다.

const PRE := &"speed_pre_vals"
const POST := &"speed_post_vals"
## 데이터 사본에: 광폭 뒤 이동 배율 (post.speed_mult / pre.speed_mult).
const MOVE := &"speed_after_move"


## c = 광폭 전 빠르기를 건 사본 (src와 다른 객체), pre_done = 그때 shape가 채운 원본 → 사본 (pre가 그대로면 빈 것).
static func prepare(c: EnemyData, src: EnemyData, pre: BossModeData, post: BossModeData, pre_done: Dictionary) -> void:
	if c == null or src == null or post == null or post == pre or c == src:
		return
	var post_done := {}
	if post.tempo_on:
		BossModeTempo.shape(src.duplicate() as EnemyData, post, post_done)
	var inv := {}
	for o in pre_done:
		inv[pre_done[o]] = o
	var memo := {}
	var pats: Array[EnemyAttackData] = []
	for a in c.patterns:
		pats.append(_mark(a, inv, post_done, memo))
	c.patterns = pats
	var phases: Array[BossPhaseData] = []
	for ph in c.phases:
		if ph == null:
			phases.append(null)
			continue
		var pc := ph.duplicate() as BossPhaseData
		var pp: Array[EnemyAttackData] = []
		for a in ph.patterns:
			pp.append(_mark(a, inv, post_done, memo))
		pc.patterns = pp
		phases.append(pc)
	c.phases = phases
	c.set_meta(MOVE, post.speed_mult / maxf(pre.speed_mult if pre else 1.0, 0.01))


static func _mark(a: EnemyAttackData, inv: Dictionary, post_done: Dictionary, memo: Dictionary) -> EnemyAttackData:
	if a == null:
		return null
	if memo.has(a):
		return memo[a]
	var orig: EnemyAttackData = inv.get(a, a)
	var b := a if inv.has(a) else a.duplicate() as EnemyAttackData  # 원본(공유)이면 사본에 표시
	memo[a] = b
	b.set_meta(PRE, vals(a))
	b.set_meta(POST, vals(post_done.get(orig, orig)))
	b.follow_up = _mark(a.follow_up, inv, post_done, memo)
	return b


## 순수: 빠르기가 손대는 값.
static func vals(a: EnemyAttackData) -> Dictionary:
	return {"w": a.windup, "r": a.recovery, "c": a.cooldown, "l": a.late_hold, "f": a.frame_hp_frac}


## 광폭 공격 목록 (BossFrenzy.tuned_for 앞): 표시가 있는 공격을 광폭 후 빠르기로 옮긴 사본.
static func list_for(list: Array) -> Array:
	var out: Array = []
	for a in list:
		out.append(shift(a as EnemyAttackData))
	return out


## 순수: 표시(pre → post) 차이만큼 옮긴 사본 (표시는 뗀다 — 두 번 옮기지 않게). 쿨타임·회복은 비율, 예고·늦게 치기는 차이.
static func shift(a: EnemyAttackData) -> EnemyAttackData:
	if a == null or not a.has_meta(POST):
		return a
	var q: Dictionary = a.get_meta(PRE)
	var p: Dictionary = a.get_meta(POST)
	var b := a.duplicate() as EnemyAttackData
	b.remove_meta(PRE)
	b.remove_meta(POST)
	b.cooldown = a.cooldown * _ratio(p["c"], q["c"])
	b.recovery = a.recovery * _ratio(p["r"], q["r"])
	b.windup = maxf(a.windup + float(p["w"]) - float(q["w"]), 0.05)
	b.late_hold = maxf(a.late_hold + float(p["l"]) - float(q["l"]), 0.0)
	if is_equal_approx(a.frame_hp_frac, float(q["f"])):
		b.frame_hp_frac = float(p["f"])
	b.follow_up = shift(a.follow_up)
	return b


static func _ratio(p: float, q: float) -> float:
	return p / q if q > 0.0001 else 1.0


## 외침이 끝나 돌아옴 (BossFrenzyRoar.tick): 이동을 광폭 후 빠르기로.
static func on_return(e: Enemy) -> void:
	if e and e.data and e.data.has_meta(MOVE):
		e.move_speed *= float(e.data.get_meta(MOVE))
