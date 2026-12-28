class_name BossSpeedAfter
extends RefCounted
## 광폭 뒤 빠르기 (사용자 12-20 '광폭 전 보통 · 광폭 뒤 아주 빠르게', 12-22 스위치로 · "광폭 기존에 빨라지는 게 곱해지지 않게"):
## 판 시작 (BossSpeed.apply)에 우두머리 데이터 사본의 공격마다 광폭 전 단계 값(PRE)과 광폭 뒤 단계 값(POST)을 표시로 붙인다 —
## 둘 다 같은 '본디 × 대장 맞추기'에서 단계만 바꿔 셈한 값. 광폭이 공격 목록을 갈아 끼울 때 (BossFrenzy.tuned_for) 그 차이만큼
## 옮기고, 틀·광폭 자료의 빠르기 곱은 1로 둔다 — 광폭 뒤 빠르기 = 본디 × 맞추기 × 뒤 단계 하나뿐.
## 난이도·능력치 띠처럼 단계 밖 손질은 비율로 그대로 남는다. 이동은 외침이 끝나 돌아올 때 뒤/전 걷기 배.
## c2bbda290 (12-20 묶음)의 같은 이름 파일을 다시 씀 (빗나간 회복·이어치기 틈 더함, 늦게 치기·몫은 단계가 안 건드려 뺌).

const PRE := &"speed_pre_vals"
const POST := &"speed_post_vals"
## 데이터 사본에: 광폭 뒤 걷기 배율 (뒤 move_mult / 전 move_mult).
const MOVE := &"speed_after_move"
## 옮긴 공격에: 예고가 몇 배로 짧아졌나 (앞 예고 / 뒤 예고) — 휘두르는 몸 동작 빠르기가 읽는다 (CommanderBasic.swing_speed).
const TELL_CUT := &"speed_tell_cut"


## 묶음에 광폭 뒤 단계(pick_after)가 있으면 광폭 빠르기는 이 길만 (없으면 예전 틀·광폭 자료 곱 길 — 옛 시험).
static func active() -> bool:
	var s := BossSpeed.speed_set()
	return s != null and s.pick_after != null


## 시험용: 광폭 뒤 단계 없는 묶음 (예전 길을 시험하는 묶음에서 BossSpeed.set_override로).
static func legacy_set() -> BossSpeedSet:
	var s := (load(BossSpeed.PATH) as BossSpeedSet).duplicate() as BossSpeedSet
	s.pick_after = null
	s.toggle_id = &""
	s.toggle_after = &""
	return s


## c = 광폭 전 단계를 건 사본, pre_done·post_done = 맞추기 사본의 공격 → 전/뒤 단계 사본.
static func mark(c: EnemyData, pre_done: Dictionary, post_done: Dictionary, move: float) -> void:
	for src in pre_done:
		var a := pre_done[src] as EnemyAttackData
		var b := post_done.get(src) as EnemyAttackData
		if a and b:
			a.set_meta(PRE, vals(a))
			a.set_meta(POST, vals(b))
	c.set_meta(MOVE, move)


## 순수: 빠르기 단계가 손대는 값.
static func vals(a: EnemyAttackData) -> Dictionary:
	return {"w": a.windup, "r": a.recovery, "m": a.miss_recovery, "c": a.cooldown, "g": a.follow_gap}


## 광폭 공격 목록 (BossFrenzy.tuned_for 앞): 표시가 있는 공격을 뒤 단계로 옮긴 사본.
static func list_for(list: Array, level: int = -1) -> Array:
	var memo := {}
	var out: Array = []
	for a in list:
		out.append(shift(a as EnemyAttackData, memo, level))
	return out


## 순수: 표시(전 → 뒤) 차이만큼 옮긴 사본 (표시는 뗀다 — 두 번 옮기지 않게). 기다림은 비율, 예고는 차이.
## level = 고른 난이도 (공격 자료의 광폭 뒤 예고 바닥 frenzy_tell_by_level, -1 = 바닥 없음).
static func shift(a: EnemyAttackData, memo: Dictionary = {}, level: int = -1) -> EnemyAttackData:
	if a == null or not a.has_meta(POST):
		return a
	if memo.has(a):
		return memo[a]
	var q: Dictionary = a.get_meta(PRE)
	var p: Dictionary = a.get_meta(POST)
	var b := a.duplicate() as EnemyAttackData
	memo[a] = b
	b.remove_meta(PRE)
	b.remove_meta(POST)
	b.windup = maxf(a.windup + float(p["w"]) - float(q["w"]), 0.05)
	b.windup = maxf(b.windup, minf(a.windup, a.frenzy_tell(level)))
	b.set_meta(TELL_CUT, a.windup / b.windup)
	b.recovery = a.recovery * _ratio(p["r"], q["r"])
	b.miss_recovery = a.miss_recovery * _ratio(p["m"], q["m"])
	b.cooldown = a.cooldown * _ratio(p["c"], q["c"])
	b.follow_gap = a.follow_gap * _ratio(p["g"], q["g"])
	b.follow_up = shift(a.follow_up, memo, level)
	return b


static func _ratio(p: float, q: float) -> float:
	return p / q if q > 0.0001 else 1.0


## 외침이 끝나 돌아옴 (BossFrame.on_frenzy_return): 걷기 배율 (표시 없으면 1).
static func move_ratio(e: Enemy) -> float:
	var b := CommanderBasic.of(e) if e else null
	if b and b.data.frenzy_move > 0.0:
		return b.data.frenzy_move  # 이 대장 제 값이 뒤 단계 걷기를 갈음한다 (곱하지 않음)
	return float(e.data.get_meta(MOVE, 1.0)) if e and e.data else 1.0


## 틀 없는 우두머리 광폭 자료에서 빠르기 곱(쿨·회복·예고, 보통 쿨)만 1로 한 사본 — 이어치기·새 기술·피해는 그대로.
static func speed_free(d: BossFrenzyData) -> BossFrenzyData:
	if d == null:
		return d
	var c := d.duplicate() as BossFrenzyData
	c.cooldown_mult = 1.0
	c.cooldown_mult_normal = -1.0
	c.recovery_mult = 1.0
	c.windup_mult = 1.0
	return c
