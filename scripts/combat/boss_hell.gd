class_name BossHell
extends RefCounted
## 우두머리 '지옥 수' (EnemyTraitData min_mode 2 — build/plan/boss_difficulty_tools_12-04.md "지옥 = 함께 싸운다").
## 예고 길이·피해·체력은 그대로 — 언제·어디로 치는지만 바뀐다. 예고는 늘 읽힌다 (늦춤은 고리가 찬 채 번쩍, 틀기는 새 줄이 남은 예고 동안 보임).
##  - FEINT_LATE 반 박자 늦춤: 쉬는 중에 다음 공격을 정할 때 feint_every번에 한 번 late_hold를 건다 (정예 늦게 치기와 같은 길).
##  - FEINT_TURN 방향 틀기: 예고 중(windup_tick, Enemy가 우두머리 예고 동안 부름) 한 번 영웅 쪽으로 꺾는다. 함께 깐 표시도 같이 돈다.
##  - ESCORT_PIN 호위 합: 부하가 영웅 뒤(우두머리 반대쪽)에서 퇴로를 막으면 남은 쉬는 시간을 줄인다.
##  - LOW_HP_PRESS 약점 노리기: 영웅 체력이 낮으면 쉬는 틈을 줄이고 버릇 읽기 쿨도 줄인다 (BossReads가 read_cd_mult를 본다).
## 판단은 순수 함수(want_* / turn_angle)로 나눠 시험에서 직접 부른다. 한 공격에 한 번만 — '지난 타격 시각'(strike_key)으로 센다.


## 쉬는 중 (EnemyTraits.adjust → 켜진 성질마다).
static func tick(e: Enemy, t: EnemyTraitData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if e.attack == null or p == null or not is_instance_valid(p) or p.is_dead():
		return
	var a := e.attack
	var key := strike_key(a)
	match t.kind:
		EnemyTraitData.Kind.FEINT_LATE:
			if _once(e, &"hell_feint", key):
				var n: int = int(e.get_meta(&"hell_feint_n", 0)) + 1
				e.set_meta(&"hell_feint_n", n)
				a.late_hold = t.feint_hold if want_feint(a, t, n) else 0.0
		EnemyTraitData.Kind.FEINT_TURN:
			if _once(e, &"hell_turn", key):  # 다음 예고가 꺾을 차례인지 (꼴은 예고 때 본다)
				var m: int = int(e.get_meta(&"hell_turn_n", 0)) + 1
				e.set_meta(&"hell_turn_n", m)
				e.set_meta(&"hell_turn_armed", m % maxi(t.turn_every, 1) == 0)
		EnemyTraitData.Kind.ESCORT_PIN:
			if a.state == EnemyAttack.State.READY and not a.is_chaining() and e.get_meta(&"hell_pin", -1.0) != key \
					and pinned(e.global_position, p.global_position, _escorts(e), t):
				a.hurry(t.pin_wait)
				e.set_meta(&"hell_pin", key)
		EnemyTraitData.Kind.LOW_HP_PRESS:
			var low := low_hp(p, t)
			e.set_meta(&"read_cd_mult", t.low_read_mult if low else 1.0)
			if low and a.state == EnemyAttack.State.READY and not a.is_chaining() and _once(e, &"hell_low", key):
				a.hurry(a.cooldown_left() * t.low_rest_mult)


## 예고 중 (Enemy: 우두머리가 바쁠 때). 방향 틀기만 — 쉬는 중에 이번 차례로 정해 둔 예고가 turn_at만큼 차면 한 번.
static func windup_tick(e: Enemy) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or e.data == null or not bool(e.get_meta(&"hell_turn_armed", false)):
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or not is_instance_valid(p):
		return
	for t in e.data.active_traits(e.difficulty_level, e.wave_number, e.difficulty_mode):
		if t.kind != EnemyTraitData.Kind.FEINT_TURN or a.windup_ratio() < t.turn_at:
			continue
		e.set_meta(&"hell_turn_armed", false)
		if t.turn_kinds.has(int(a.data.kind)) and not a.is_shoot():
			var ang := turn_angle(a.aim_dir, p.global_position - a.aim_origin, a.windup_left(), t)
			if ang != 0.0:
				_turn(e, a, ang)
		return


static func _turn(e: Enemy, a: EnemyAttack, ang: float) -> void:
	var dist := a.aim_origin.distance_to(a.target_point)
	a.aim_dir = a.aim_dir.rotated(ang)
	a.target_point = a.aim_origin + a.aim_dir * dist
	var parent := e.get_parent()
	if parent == null:
		return
	for c in parent.get_children():  # 함께 깐 표시(줄 양옆 띠)도 같은 점을 축으로 돈다
		var m := c as BossMark
		if m and m.source == e:
			m.global_position = a.aim_origin + (m.global_position - a.aim_origin).rotated(ang)
			m.dir = m.dir.rotated(ang)
			m.queue_redraw()
	e.queue_redraw()


## 지난 타격 시각 (age − 타격 뒤 흐른 시간: 둘 다 같은 틱에 늘어 한 타격 동안 그대로).
static func strike_key(a: EnemyAttack) -> float:
	return snappedf(a.age - a.since_strike(), 0.01)


## 이 열쇠(타격)에 처음이면 참 (그 뒤로는 거짓).
static func _once(e: Enemy, meta: StringName, key: float) -> bool:
	if e.get_meta(meta, -1.0) == key:
		return false
	e.set_meta(meta, key)
	return true


static func _escorts(e: Enemy) -> Array[Vector2]:
	var out: Array[Vector2] = []
	if not e.is_inside_tree():
		return out
	for n in e.get_tree().get_nodes_in_group(Enemy.GROUP):
		var o := n as Enemy
		if o and o != e and not (o.data and o.data.is_boss):
			out.append(o.global_position)
	return out


## n번째 다음 공격이 늦출 차례이고 꼴이 맞으면 (이어치기 둘째 타·사격은 EnemyAttack이 늦추지 않는다).
static func want_feint(a: EnemyAttack, t: EnemyTraitData, n: int) -> bool:
	return a.data != null and t.feint_kinds.has(int(a.data.kind)) and n % maxi(t.feint_every, 1) == 0


## 꺾을 각(라디안, 0 = 안 꺾음): 영웅 쪽으로 turn_max_deg까지, 남은 예고가 짧거나 조금만 틀어졌으면 0.
static func turn_angle(aim: Vector2, to_hero: Vector2, left: float, t: EnemyTraitData) -> float:
	if left < t.turn_min_left or to_hero.length_squared() < 1.0 or aim.length_squared() < 0.01:
		return 0.0
	var d := aim.angle_to(to_hero)
	if absf(d) < deg_to_rad(t.turn_min_deg):
		return 0.0
	var lim := deg_to_rad(t.turn_max_deg)
	return clampf(d, -lim, lim)


## 부하 하나라도 영웅 뒤(우두머리 반대쪽 pin_cos 이상, pin_back px 안)에 있으면 퇴로가 막힘.
static func pinned(boss: Vector2, hero: Vector2, escorts: Array[Vector2], t: EnemyTraitData) -> bool:
	var away := hero - boss
	if away.length_squared() < 1.0:
		return false
	away = away.normalized()
	for q in escorts:
		var d := q - hero
		if d.length() <= t.pin_back and d.length_squared() > 1.0 and d.normalized().dot(away) >= t.pin_cos:
			return true
	return false


static func low_hp(p: Player, t: EnemyTraitData) -> bool:
	return p.health != null and p.health.max > 0 and float(p.health.current) / float(p.health.max) < t.low_hp_frac
