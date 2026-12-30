class_name DrawnMoveDue
extends RefCounted
## 오래 안 나온 뽑힌 기술 먼저 (지옥 대장만, 메인 12-28): 뽑히고도 60초 열 번 가운데 6~9번은 한 번도 안 나왔다 —
## 닿는 거리가 200~300px로 짧고 바탕 공격과 같은 종류라 고르기에서 빠지기 때문. 골라 둔 공격이 시작하려는 바로 그때(EnemyAttackPhase.may_start) 닿으면
## 그것 대신 먼저 낸다 (아직 걸어가는 중에 끼우면 공격이 하나 더 생긴다: 지옥 받는 피해 +23%, 12-28 셈) — 미리 골라 두면 영웅이 물러났을 때 그것만 기다리며 쫓아다닌다 (검토 12-28).
## 필살·광폭 공격·무력화처럼 고르기 밖에서 끼운 것과 칼질·이어치기는 바꾸지 않는다. 피해·예고는 그대로.
## 열두 씨앗 셈 (12-28, 뽑기와 시각을 씨앗에 고정): 지옥은 받는 피해 +7%, 첫 타 -0.8%, 이어치기 +2.3%, 붙은 판에서 한 번도 안 나온 칸 66 → 17 (256칸). 어려움은 켜지 않는다 (옛 시작 문과 88만 번 견줘 다른 답 0).

const META := &"drawn_due"  ## {기술 이름: 마지막으로 예고가 나온 때 (EnemyAttack.age)}
const PUT := &"drawn_put"  ## 앞세워 끼운 기술. 바로 앞 기술이 이것이면 쉰다 (칼질은 세지 않는다). 저절로 골라진 뽑힌 기술은 막지 않는다 —
## 모용희처럼 거의 모든 기술이 뽑힌 것이면 막힌 채 차례가 안 왔다 (12-28 셈)
const WAS := &"drawn_was"  ## 앞세우기 전에 골라 둔 것 (예고가 시작되면 지운다)
const HOLD := &"drawn_hold"  ## 앞세울 것이 시작 문을 기다리기 시작한 [때, 그때 골라 둔 것 (null = 그만 기다림), 앞세울 것]
const FORCED := &"drawn_forced"  ## 고르기 밖에서 끼운 공격 (AttackSwap.to·BossFlag: 군기 꽂기·광폭 밀고 당기기·버릇 읽기): 목록에 있는 기술이어도 밀어내지 않는다
const HOLD_MAX := 0.6  ## 큰 한 방은 앞에 잠깐 숨죽인다 (BossHush 0.25초): 그동안 골라 둔 작은 기술이 먼저 나가지 않게
const WAIT := 20.0  ## 12초는 받는 피해가 선(±10%)에 걸쳤다 (+10.0%, 12-28)
const REACH := 1.3  ## 다가서며 치는 기술(돌진·뛰어들기)은 닿는 거리의 이만큼까지. 제자리 기술은 닿는 거리 안에서만


## 싸움 시작 (BossStaging): 보통·어려움과 중장은 켜지 않는다 — 고르기가 전과 똑같다.
static func setup(e: Enemy) -> void:
	if e == null or e.attack == null or e.data == null or not e.data.is_boss or e.difficulty_mode < 2:
		return
	var seen := {}
	for d in BossDraw.picks_of(e.data):
		seen[d.draw_name] = e.attack.age
	if not seen.is_empty():
		e.attack.set_meta(META, seen)


## 예고가 나왔다 (EnemyAttackPhase.begin).
static func note(a: EnemyAttack) -> void:
	if not a.has_meta(META):
		return
	a.remove_meta(WAS)
	a.remove_meta(HOLD)
	a.remove_meta(FORCED)
	var head: EnemyAttackData = a.get_meta(BossPatternPicker.HEAD) if a.has_meta(BossPatternPicker.HEAD) else null
	if head != null and not CommanderBasic.is_basic(head) and _held(a, PUT) != head:
		a.remove_meta(PUT)
	if a.data.draw_name != "":
		(a.get_meta(META) as Dictionary)[a.data.draw_name] = a.age


## 고르기 밖에서 d를 끼웠다 (AttackSwap.to). 지옥 대장만 적어 둔다.
static func forced(a: EnemyAttack, d: EnemyAttackData) -> void:
	if a.has_meta(META):
		a.set_meta(FORCED, d)
		a.remove_meta(WAS)
		if _held(a, PUT) == d:  # 앞세웠던 그것을 끼웠다: 이제 끼운 것이다 (되돌리지 않는다)
			a.remove_meta(PUT)


## 앞 틱에 앞세웠지만 예고가 시작되지 않았으면 골라 둔 것으로 되돌린다. 그사이 단계·광폭이 바뀌었거나 다른 것이 끼었으면 그것을 그대로 둔다.
static func settle(a: EnemyAttack) -> void:
	if not a.has_meta(WAS):
		return
	var was: EnemyAttackData = a.get_meta(WAS)
	if a.data == _held(a, PUT) and a.patterns.has(was):
		AttackSwap.undue(a, was)
	a.remove_meta(WAS)
	a.remove_meta(PUT)


## 골라 둔 공격이 시작할 수 있을 때: 앞세울 것이 있고 시작 문이 열렸으면 바꿔 끼우고 true. 아니면 골라 둔 것 그대로.
static func take(a: EnemyAttack, self_pos: Vector2, dist: float) -> bool:
	if not a.has_meta(META) or a._chained or a.has_meta(BossBigBeat.LOCK) or not a.patterns.has(a.data) \
			or _held(a, FORCED) == a.data or BossFrenzySkill.is_move(a.data):  # 광폭 기술은 목록 안에 있어도 밀어내지 않는다 (시마즈·갈다합·묵포공, 검토 12-28)
		return false
	var due := pick(a, dist)
	if due == null or due == a.data:
		if a.has_meta(HOLD):  # 영웅이 물러났다: 그만 기다린다 (예고가 하나 나올 때까지 다시 기다리지 않는다)
			a.set_meta(HOLD, [a.age, null, null])
		return false
	var was := a.data
	var kept := _held(a, FORCED)
	if not AttackSwap.due(a, due, EnemyAttackPhase.gates_open.bind(a, self_pos)):
		if kept == null:  # 문이 앞세울 것을 다른 것으로 바꿔 끼웠다가 닫혔다 (적장 사냥): 그 표시가 남으면 헛기다린다
			a.remove_meta(FORCED)
		else:
			a.set_meta(FORCED, kept)
		if not a.has_meta(HOLD):
			a.set_meta(HOLD, [a.age, was, due])
		return false
	a.set_meta(WAS, was)
	a.set_meta(PUT, due)
	return true


## 앞세울 것이 시작 문을 기다리는 짧은 동안인가 (골라 둔 것도 함께 기다린다). HOLD_MAX가 지나거나 다른 공격으로 바뀌면 그만둔다.
static func waiting(a: EnemyAttack) -> bool:
	if not a.has_meta(HOLD) or a.has_meta(BossBigBeat.LOCK):
		return false
	var h: Array = a.get_meta(HOLD)
	return h[1] == a.data and a.age - float(h[0]) < HOLD_MAX


## 앞세울 것이 기다리다 곧 버려지나 (문 안에서 묻는다: 그때 a.data는 앞세울 것이라 waiting으로는 모른다).
static func running_out(a: EnemyAttack) -> bool:
	var h: Array = a.get_meta(HOLD) if a.has_meta(HOLD) else []
	return not h.is_empty() and h[2] != null and h[2] == a.data and a.age - float(h[0]) > HOLD_MAX - 0.15


## 시작 문을 기다리는 앞세울 것이 큰 한 방인가 (BossHush.big_tell: 저절로 골라진 큰 한 방처럼 주변이 먼저 숨죽인다).
static func waiting_big(a: EnemyAttack) -> bool:
	return waiting(a) and BigHit.is_big((a.get_meta(HOLD) as Array)[2])


## 지금 앞세울 뽑힌 기술 (없으면 null): 가장 오래 안 나온 것. 바로 앞이 앞세운 것이었으면 쉰다 (연달아 둘은 없음).
static func pick(a: EnemyAttack, dist: float) -> EnemyAttackData:
	if not a.has_meta(META):
		return null
	var seen: Dictionary = a.get_meta(META)
	if a.has_meta(PUT):
		return null
	var out: EnemyAttackData = null
	for d: EnemyAttackData in FoeHuntControl.pool(a):  # 적장 사냥: 제어 뒤엔 제어를 뺀다
		if not seen.has(d.draw_name) or a.age - float(seen[d.draw_name]) <= WAIT:
			continue
		if dist < d.min_range or dist > d.trigger_range * (REACH if steps_in(d) else 1.0) or not BossPatternPicker._ready(d, a.used_at, a.age):
			continue
		if out == null or float(seen[d.draw_name]) < float(seen[out.draw_name]):
			out = d
	return out


## 다가서며 치는 기술인가: 돌진·뛰어들기, 또는 그것으로 이어지는 기술 (쓸고 돌진).
static func steps_in(d: EnemyAttackData) -> bool:
	var x := d
	for i in 8:
		if x == null:
			return false
		if x.kind == EnemyAttackData.Kind.CHARGE or x.leap:
			return true
		x = x.follow_up
	return false


## 표시가 없으면 null (get_meta는 기본값 null을 오류로 적는다).
static func _held(a: EnemyAttack, key: StringName) -> EnemyAttackData:
	return a.get_meta(key) if a.has_meta(key) else null
