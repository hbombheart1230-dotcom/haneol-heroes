class_name PilsalQuiet
extends RefCounted
## '가만히 있어라'인 필살 답(갈다합 숨죽이기) 동안 주변을 조용하게 (메인 12-23: 가만히 있으라 해 놓고 맞으면 억울하다).
## 1) 필살이 걸리면 (시작 전) 다른 적은 새 공격을 미루고 전장 사건도 새로 시작하지 않는다. 떠 있던 예고·돌진·화살·표시·사건이 다 끝난 뒤에 창을 연다.
## 2) 창 동안 다른 적은 제자리에 서고 새로 치지 않으며, 몸이 닿아도 다치지 않는다.
## 표시는 모두 시각이 지나면 저절로 풀린다 — 대장이 쓰러지거나 필살이 접혀도 남지 않는다.

const UNTIL := &"pilsal_quiet_until"  # 다른 적 meta: 이때까지 조용 (EnemyAttack.now_sec)
const ASK := &"pilsal_quiet_ask"  # 우두머리 meta: 이때까지 전장 사건을 미룬다
const WAITED := &"pilsal_quiet_waited"  # 우두머리 meta: 조용해지기를 기다린 (초, 마지막으로 물은 때)
const HOLD := 0.25
const WAIT_MAX := 8.0  ## 이만큼 기다려도 안 비면 그냥 연다 (필살이 영영 안 오지 않게)


## 이 필살이 조용한 창을 바라나.
static func wanted(e: Enemy) -> bool:
	var d := BossPilsalAnswer.data_of(e)
	return d != null and d.kind == PilsalAnswerData.Kind.STILL and BossPilsalAnswer.big_for(int(e.get_meta(BossBigBeat.COUNT, 0)) + 1,
		BossFrenzy.on(e), e.difficulty_level, d, e.has_meta(BossPilsalAnswer.BIG_FRENZY))  # 작은 필살엔 가만히 있는 창이 없다


## 필살을 시작해도 되나 (BossBigBeat._can_start, 걸려 있는 동안 매 틱). 바라지 않는 대장은 늘 참.
static func ready_to_open(e: Enemy) -> bool:
	if not wanted(e):
		return true
	var now := EnemyAttack.now_sec()
	var w: Vector2 = e.get_meta(WAITED, Vector2(0.0, now))  # (기다린 초, 마지막으로 물은 때) — 휘청·외침 동안 안 물은 시간은 안 센다
	w = Vector2(w.x + minf(maxf(now - w.y, 0.0), 0.1), now)
	calm(e)
	if w.x < WAIT_MAX and threatened(e):
		e.set_meta(WAITED, w)
		return false
	e.remove_meta(WAITED)
	return true


## 다른 적을 HOLD초 조용히 (매 틱 다시 부르면 이어짐), 전장 사건도 미룸.
static func calm(e: Enemy) -> void:
	var to := EnemyAttack.now_sec() + HOLD
	e.set_meta(ASK, to)
	var sp := e.get_parent()
	if sp == null:
		return
	for c in sp.get_children():
		var en := c as Enemy
		if en == null or en == e:
			continue
		en.set_meta(UNTIL, to)
		if en.attack and en.attack.state == EnemyAttack.State.READY:
			en.attack.hold(HOLD)


## 이 적이 지금 조용한 중인가 (걷지 않음·닿아도 안 다침).
static func quiet(e: Enemy) -> bool:
	return e.has_meta(UNTIL) and EnemyAttack.now_sec() < float(e.get_meta(UNTIL))


## 전장 사건을 미루나 (StageHazards.must_hold).
static func asking(tree: SceneTree) -> bool:
	for b in tree.get_nodes_in_group(Enemy.BOSS_GROUP):
		if b is Enemy and is_instance_valid(b) and b.has_meta(ASK) and EnemyAttack.now_sec() < float(b.get_meta(ASK)):
			return true
	return false


## 아직 영웅을 칠 것이 떠 있나: 다른 적의 예고·돌진 · 날아가는 화살 · 터질 표시 · 전장 사건의 예고와 남은 위험 · 광폭 고리.
static func threatened(e: Enemy) -> bool:
	var sp := e.get_parent()
	if sp == null:
		return false
	for c in sp.get_children():
		if c is EnemyArrow or (c is FuseBlast and not (c as FuseBlast).data.picture_only) or (c is BossMark and not (c as BossMark).struck):
			return true
		var en := c as Enemy
		if en and en != e and en.health and not en.health.is_dead() and (en.is_charging() or (en.attack and en.attack.state == EnemyAttack.State.WINDUP)):
			return true
	return e.is_inside_tree() and place_danger(e.get_tree())


## 전장 사건·장치의 예고나 남은 위험, 광폭 고리가 떠 있나 (대장전 협공도 묻는다, 12-29).
static func place_danger(tree: SceneTree) -> bool:
	for h in tree.get_nodes_in_group(StageHazards.GROUP):
		for k in h.get_children():
			var clock: Variant = k.get(&"clock")
			if clock is HazardClock and (clock as HazardClock).warning():
				return true
			if (k.has_method(&"lingering") and k.call(&"lingering")) or (k is FrenzyRing and not (k as FrenzyRing).pulses.is_empty()):
				return true
	return false
