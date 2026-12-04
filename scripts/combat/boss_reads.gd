class_name BossReads
extends RefCounted
## 우두머리 '읽는 수' (어려움부터, EnemyTraitData.min_mode 1 — build/plan/boss_difficulty_tools_12-04.md "어려움 = 영웅을 읽는다").
## 예고 길이·피해·체력은 그대로 — 언제·무엇을 치는지만 바뀐다. EnemyTraits.adjust가 켜진 성질마다 부른다.
##  - DASH_PUNISH 내닫기 직후 노리기: 영웅 내닫기가 끝나면 남은 쉬는 시간을 punish_wait초로 줄인다 (재충전 틈).
##  - HABIT 버릇 읽기: 오래 붙어 있으면 habit_near_attack(밀어내기), 오래 멀면 habit_far_attack(끌어오기)으로 다음 공격을 바꾼다.
##  - LOW_HP_PRESS 약점 노리기 (지옥): 영웅 체력이 low_hp_frac 아래면 low_hp_every초에 한 번 남은 쉬는 시간을 punish_wait초로.
## 판단은 순수 함수(want_*)로 나눠 시험에서 직접 부른다.


static func tick(e: Enemy, t: EnemyTraitData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if e.attack == null or p == null or not is_instance_valid(p) or p.is_dead():
		return
	match t.kind:
		EnemyTraitData.Kind.DASH_PUNISH:
			# 성질은 쉬는 중에만 불린다 (Enemy: 바쁠 땐 안 봄) — 끝난 순간을 못 볼 수 있어 '막 끝남'을 시간으로 잰다 (독립 검토)
			var now0 := EnemyAttack.now_sec()
			var last: float = e.get_meta(&"read_punished", -INF)
			if want_dash_punish(p.is_dashing(), p.dashed_within(t.dash_window), now0 - last > t.dash_window, e.attack):
				e.attack.hurry(t.punish_wait)
				e.set_meta(&"read_punished", now0)
		EnemyTraitData.Kind.LOW_HP_PRESS:
			var hp := p.health
			var now1 := EnemyAttack.now_sec()
			if hp and want_low_hp_press(float(hp.current) / maxf(float(hp.max), 1.0), t.low_hp_frac, now1 - float(e.get_meta(&"read_low", -INF)) >= t.low_hp_every, e.attack):
				e.attack.hurry(t.punish_wait)
				e.set_meta(&"read_low", now1)
		EnemyTraitData.Kind.HABIT:
			var now := EnemyAttack.now_sec()
			if now - float(e.get_meta(&"read_seen", now)) > SEEN_GAP:  # 바빴던 사이는 못 봤다 — 이어진 시간을 처음부터
				e.remove_meta(&"read_near")
				e.remove_meta(&"read_far")
			e.set_meta(&"read_seen", now)
			var dist := e.global_position.distance_to(p.global_position)
			var near_since := _since(e, &"read_near", dist <= t.habit_near, now)
			var far_since := _since(e, &"read_far", dist >= t.habit_far, now)
			var next_ok: float = e.get_meta(&"read_next", -INF)
			var d := want_habit(e.attack, t, now - near_since if near_since >= 0.0 else 0.0,
				now - far_since if far_since >= 0.0 else 0.0, now >= next_ok)
			if d:
				e.attack.data = _live(e.data, d)
				e.set_meta(&"read_next", now + t.habit_cooldown)
				e.remove_meta(&"read_near")
				e.remove_meta(&"read_far")


## 이 틈보다 오래 안 불렸으면(우두머리가 공격 중이었음) 붙음·멂 시간을 다시 센다.
const SEEN_GAP := 0.25


## 데이터 사본(난이도 배율·간판 기술 어려움판이 입혀진 e.data) 안에서 ref와 같은 이름(resource_name)의 공격 — 없으면 ref 그대로.
## 성질은 원본 .tres 공격을 가리키므로 그대로 쓰면 어려움 배율·장판이 빠진다 (독립 검토).
static func _live(d: EnemyData, ref: EnemyAttackData) -> EnemyAttackData:
	if d == null or ref.resource_name == "":
		return ref
	var lists: Array = [d.patterns]
	for ph in d.phases:
		if ph:
			lists.append(ph.patterns)
	for l in lists:
		for a: EnemyAttackData in l:
			var x := a
			var n := 0
			while x and n < 8:
				if x.resource_name == ref.resource_name:
					return x
				x = x.follow_up
				n += 1
	return ref


## 그 조건이 이어진 시작 시각 (-1 = 지금 아님). 조건이 끊기면 지운다.
static func _since(e: Enemy, key: StringName, on: bool, now: float) -> float:
	if not on:
		if e.has_meta(key):
			e.remove_meta(key)
		return -1.0
	if not e.has_meta(key):
		e.set_meta(key, now)
	return e.get_meta(key)


## 내닫기가 막 끝났고(지금 아님, 시작한 지 dash_window초 안) 이번 내닫기를 아직 안 노렸고 쉬는 중이며 이어치기 차례가 아니면 노린다.
static func want_dash_punish(dashing: bool, recent: bool, fresh: bool, a: EnemyAttack) -> bool:
	return not dashing and recent and fresh and a.state == EnemyAttack.State.READY and not a.is_chaining()


## 영웅 체력 비율이 문턱 아래이고, 지난 몰아붙이기에서 충분히 지났고, 쉬는 중·이어치기 차례가 아니면 몰아붙인다.
static func want_low_hp_press(ratio: float, frac: float, ready: bool, a: EnemyAttack) -> bool:
	return ratio < frac and ready and a.state == EnemyAttack.State.READY and not a.is_chaining()


## 버릇 읽기로 바꿀 공격 (없으면 null): 쉬는 중·이어치기 아님·읽기 쿨 끝, 붙은 시간/먼 시간이 넘었을 때. 붙음이 먼저.
static func want_habit(a: EnemyAttack, t: EnemyTraitData, near_secs: float, far_secs: float, ready: bool) -> EnemyAttackData:
	if not ready or a.state != EnemyAttack.State.READY or a.is_chaining():
		return null
	if t.habit_near_attack and near_secs >= t.habit_near_secs and not same(a.data, t.habit_near_attack):
		return t.habit_near_attack
	if t.habit_far_attack and far_secs >= t.habit_far_secs and not same(a.data, t.habit_far_attack):
		return t.habit_far_attack
	return null


## 같은 공격인지 (사본이면 이름으로).
static func same(a: EnemyAttackData, ref: EnemyAttackData) -> bool:
	return a == ref or (a != null and ref.resource_name != "" and a.resource_name == ref.resource_name)
