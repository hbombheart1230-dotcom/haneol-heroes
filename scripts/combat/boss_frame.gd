class_name BossFrame
extends RefCounted
## 보스 틀 (BossFrameData, BossFeelData.frame): 틀이 걸린 우두머리의 받는 피해 배율·필살 피해·막는 상태·광폭 돌아옴.
## 틀이 없으면(null) 여기 함수는 모두 지금 규칙을 돌려준다 — 다른 우두머리는 그대로.
##   받는 피해: 그로기 groggy_mult / 휘청 1 / 체크 check_armor / 평소 armor, 그로기가 아니면 세운 것이 살아 있는 동안 × guard_mult
##   (guard_radius > 0이면 우두머리가 그 거리 안에 서 있을 때만).
##   필살 사슬(BossBigBeat.in_chain)은 영웅 최대 체력 × pilsal_hit_frac, 큰 수(BigHit.is_big)는 × big_hit_frac, 작은 수는 데이터 피해 그대로.

## 세운 것들 (WeakRef 배열, EnemyActions.plant).
const PLANTS := &"boss_frame_plants"
## 무력화가 그로기인가 (체크 안에 깸, BossBreak.open).
const GROGGY := &"boss_frame_groggy"
## 그로기가 열릴 때 체력 (groggy_cap).
const HP0 := &"boss_frame_hp0"
## 광폭 무적이 끝나 돌아왔다 (BossFrenzyShove가 한 번 민다).
const RETURNED := &"boss_frame_returned"
## 마지막으로 건 받는 피해 배율 (바뀌면 EnemyDamage.update_mult).
const LAST_MULT := &"boss_frame_mult"
const DATA := preload("res://data/combat/boss_frame.tres")


static func of(e: Enemy) -> BossFrameData:
	if e == null or not is_instance_valid(e) or e.data == null or e.data.boss_feel == null:
		return null
	return e.data.boss_feel.frame


## 받는 체력 피해 배율 (BossBreak.mult가 틀이 있을 때 부른다).
static func hp_mult(e: Enemy, f: BossFrameData) -> float:
	if BossBreak.broken(e):
		if e.has_meta(GROGGY):
			return f.groggy_mult
		return guard(e, f)
	return (f.check_armor if BossBreakCheck.checking(e) else f.armor) * guard(e, f)


## 막는 상태 배율 (세운 것이 살아 있으면 guard_mult, 아니면 1).
static func guard(e: Enemy, f: BossFrameData) -> float:
	return f.guard_mult if f.guard_mult < 1.0 and guarded(e) else 1.0


## 이 우두머리를 지금 막고 있는 세운 것이 있나 (guards).
static func guarded(e: Enemy) -> bool:
	return not guards(e).is_empty()


## 지금 막고 있는 세운 것들: 살아 있고, guard_radius > 0이면 우두머리가 그 거리 안에 서 있는 것만. 죽은 것은 지운다.
static func guards(e: Enemy) -> Array[Enemy]:
	var out: Array[Enemy] = []
	if e == null or not e.has_meta(PLANTS):
		return out
	var f := of(e)
	var r := f.guard_radius if f else 0.0
	var live: Array = []
	for w: WeakRef in e.get_meta(PLANTS):
		var p := w.get_ref() as Enemy
		if p and is_instance_valid(p) and p.health and not p.health.is_dead():
			live.append(w)
			if r <= 0.0 or e.global_position.distance_to(p.global_position) <= r:
				out.append(p)
	e.set_meta(PLANTS, live)
	return out


## 우두머리가 w를 세웠다 (EnemyActions.plant). guard_ids가 있으면 그 id만 (매복 졸병 같은 부르기는 막지 않음).
static func note_plant(e: Enemy, w: Enemy) -> void:
	var f := of(e)
	if f == null or w == null or f.guard_mult >= 1.0:
		return
	if not f.guard_ids.is_empty() and (w.data == null or not f.guard_ids.has(w.data.id)):
		return
	var list: Array = e.get_meta(PLANTS, [])
	list.append(weakref(w))
	e.set_meta(PLANTS, list)
	EnemyDamage.update_mult(e)


## 우두머리 공격이 영웅 p에게 줄 피해 (EnemySetup이 EnemyAttack.hit_damage에 건다). 틀이 없으면 큰 한 방(BigHit) 그대로.
static func hit_damage(e: Enemy, d: EnemyAttackData, p: Player) -> int:
	var f := of(e)
	if f == null:
		return BigHit.damage(e, d, p)
	if d == null:
		return 0
	var b := BossBigBeat.of(e)
	if b and p and p.health and b.in_chain(d):
		return maxi(d.damage, roundi(p.health.max * f.pilsal_hit_frac))
	if f.big_hit_frac > 0.0 and p and p.health and BigHit.is_big(d):  # 큰 수: 영웅 최대 체력 대비 (빠른 작은 수는 데이터 피해)
		return maxi(d.damage, roundi(p.health.max * f.big_hit_frac * float(d.get_meta(&"band_damage", 1.0))))
	return d.damage


## 체크 동안 게이지 깎기 배율 (상대하는 영웅 id).
static func check_k(e: Enemy, f: BossFrameData) -> float:
	var p := MetaRef.valid(e.target) as Player if e else null
	var id: StringName = p.hero.id if p and p.hero else &""
	return f.check_k.get(id, f.check_k_default)


## 무력화 길이 (BossBreak.open, 틀이 있을 때): 체크 안이면 그로기, 아니면 휘청.
static func open_break(e: Enemy, f: BossFrameData) -> float:
	if BossBreakCheck.checking(e):
		e.set_meta(GROGGY, true)
		e.set_meta(HP0, e.health.current)
		return f.groggy_time
	e.remove_meta(GROGGY)
	return f.plain_break_time


## 받은 피해 뒤 (BossBreak.on_damage): 그로기가 최대 체력의 groggy_cap만큼 깎였으면 일찍 끝낸다.
static func on_damage(e: Enemy, f: BossFrameData) -> void:
	if not e.has_meta(GROGGY) or not BossBreak.broken(e):
		return
	if float(e.get_meta(HP0, e.health.current)) - e.health.current >= f.groggy_cap * e.health.max:
		e.set_meta(BossBreak.UNTIL, EnemyAttack.now_sec())  # BossBreak.tick이 끝을 처리
		e._stun_left = minf(e._stun_left, 0.05)


## 무력화가 끝났다 (BossBreak.tick).
static func end_break(e: Enemy) -> void:
	e.remove_meta(GROGGY)
	e.remove_meta(HP0)


## 매 물리 틱 (BossBreak.tick): 배율이 바뀌었으면 (군기가 쓰러짐·체크 끝) 받는 피해 배율을 새로.
static func tick(e: Enemy, f: BossFrameData) -> void:
	var g := guards(e)
	if not g.is_empty():
		BossGuardTether.tick(e, g)  # 막는 것 → 우두머리 먹 줄 (막는 원인, 실제로 막는 것만)
	BossFrenzyMark.tick(e)  # 광폭 외침 동안 먹 고리
	var m := hp_mult(e, f)
	if not is_equal_approx(m, float(e.get_meta(LAST_MULT, -1.0))):
		e.set_meta(LAST_MULT, m)
		EnemyDamage.update_mult(e)


## 맞음 (EnemyDamage): 막는 상태면 '막힘' (BossArmorFx, 틈마다 한 번).
static func on_hit(e: Enemy) -> void:
	var f := of(e)
	if f and not BossBreak.broken(e) and guard(e, f) < 1.0:
		BossArmorFx.on_blocked_hit(e)


## 광폭 무적이 끝났다 (BossFrenzyRoar.tick): 빨라지고, 밀고 당기기 한 번.
static func on_frenzy_return(e: Enemy, f: BossFrameData) -> void:
	e.move_speed *= f.frenzy_speed_mult
	e.set_meta(RETURNED, true)
