class_name BossHell
extends RefCounted
## 우두머리 '지옥 수' (EnemyTraitData min_mode 2 — build/plan/boss_difficulty_tools_12-04.md "지옥 = 함께 싸운다").
## 예고 길이·피해·체력은 그대로 — 언제·어디로 치는지만 바뀐다. 예고는 늘 읽힌다 (늦춤은 고리가 찬 채 번쩍, 틀기는 새 줄이 남은 예고 동안 보임).
##  - FEINT_LATE 반 박자 늦춤: 예고가 시작될 때 그 꼴 공격 feint_every번에 한 번 late_hold를 건다 (정예 늦게 치기와 같은 길).
##  - FEINT_TURN 방향 틀기: 그 꼴 줄 공격 turn_every번에 한 번, 예고가 turn_at만큼 찬 뒤 영웅이 줄에서 비껴난 순간 영웅 쪽으로 꺾는다 (남은 예고 turn_min_left까지 기다림,
##    대장 하나에 turn_max번까지). 함께 깐 표시도 같이 돈다. 33 전에는 turn_at 한 틱에만 봐서, 아직 안 움직인 영웅에게는 거의 안 꺾였다 (지옥 대장전에서 차례 114번에 13번).
##    이미 대시로 빠져나간 예고(_evaded)는 안 꺾고, 꺾어서 빠질 길이 없어지면(BossMark.leaves_way) 되돌린다 (독립 검토).
##  - ESCORT_PIN 호위 합: 걷는 부하가 영웅 뒤(우두머리 반대쪽)에서 퇴로를 막으면 남은 쉬는 시간을 줄인다 (목책 같은 서 있는 것은 셈 안 함).
##  - LOW_HP_PRESS 약점 노리기: 영웅 체력이 낮으면 쉬는 틈을 줄이고 버릇 읽기 쿨도 줄인다 (BossReads가 read_cd_mult를 본다).
## 판단은 순수 함수(want_* / turn_angle / pinned)로 나눠 시험에서 직접 부른다. 한 공격에 한 번만 — '지난 타격 시각'(strike_key)으로 센다.


## 쉬는 중 (EnemyTraits.adjust → 켜진 성질마다). 늦춤·틀기는 예고 시작 때(on_windup) 정한다.
static func tick(e: Enemy, t: EnemyTraitData) -> void:
	var p := MetaRef.valid(e.target) as Player
	if e.attack == null or p == null or not is_instance_valid(p) or p.is_dead():
		return
	var a := e.attack
	var key := strike_key(a)
	match t.kind:
		EnemyTraitData.Kind.ESCORT_PIN:
			if a.state == EnemyAttack.State.READY and not a.is_chaining() and e.get_meta(&"hell_pin", -1.0) != key 					and pinned(e.global_position, p.global_position, _escorts(e), t):
				a.hurry(t.pin_wait)
				e.set_meta(&"hell_pin", key)
		EnemyTraitData.Kind.LOW_HP_PRESS:
			var low := low_hp(p, t)
			e.set_meta(&"read_cd_mult", t.low_read_mult if low else 1.0)
			if low and a.state == EnemyAttack.State.READY and not a.is_chaining() and _once(e, &"hell_low", key):
				a.hurry(a.cooldown_left() * t.low_rest_mult)


## 예고 시작 (Enemy: 준비 → 예고로 바뀐 그 틱, 휘청·기절로 끊긴 뒤 다시 겨눌 때도). 실제로 겨누는 공격을 보고 늦춤·틀기 차례를 새로 정한다
## (독립 검토: 쉬는 틱에서 지우면 기절 뒤 첫 틱에 바로 다시 겨눌 때 옛 결정이 남았다). 이어치기 둘째 타·사격은 늦추지도 꺾지도 않아 세지 않는다.
static func on_windup(e: Enemy) -> void:
	var a := e.attack
	if a == null or e.data == null or not DifficultyGate.hell(e.difficulty_mode):  # 지옥 수는 min_mode 2
		return
	e.set_meta(&"hell_turn_armed", false)
	var own := a.data != null and not a._chain_hit and not a.is_shoot() and not BossFrenzySkill.is_move(a.data)  # 광폭 새 기술은 늦추지도 꺾지도 않음
	for t in e.data.active_traits(e.difficulty_level, e.wave_number, e.difficulty_mode):
		if t.kind == EnemyTraitData.Kind.FEINT_LATE:
			var hit := own and t.feint_kinds.has(int(a.data.kind)) and not (t.feint_skip_root and a.data.root_time > 0.0)  # 그 꼴만 센다 (다른 꼴이 차례를 먹지 않게)
			a.late_hold = t.feint_hold if hit and want_feint(a, t, _count(e, &"hell_feint_n")) else 0.0
		elif t.kind == EnemyTraitData.Kind.FEINT_TURN:
			var line := own and t.turn_kinds.has(int(a.data.kind))
			e.set_meta(&"hell_turn_armed", line and int(e.get_meta(&"hell_turns", 0)) < t.turn_max and _count(e, &"hell_turn_n") % maxi(t.turn_every, 1) == 0)


## 예고 중 (Enemy: 우두머리가 바쁠 때). 방향 틀기만 — 시작 때 차례로 정한 예고가 turn_at만큼 차면 한 번.
static func windup_tick(e: Enemy) -> void:
	var a := e.attack
	if a == null or a.state != EnemyAttack.State.WINDUP or e.data == null or e.difficulty_mode < 2 			or not bool(e.get_meta(&"hell_turn_armed", false)):  # 아래 난이도·차례 아님은 매 프레임 일 없이
		return
	var p := MetaRef.valid(e.target) as Player
	if p == null or not is_instance_valid(p):
		return
	var list := e.data.active_traits(e.difficulty_level, e.wave_number, e.difficulty_mode)
	if not bool(e.get_meta(&"hell_turn_armed", false)):
		return
	for t in list:
		if t.kind != EnemyTraitData.Kind.FEINT_TURN or a.windup_ratio() < t.turn_at:
			continue
		if not may_turn(a, t) or a.windup_left() < t.turn_min_left:
			e.set_meta(&"hell_turn_armed", false)
			return
		var ang := turn_angle(a.aim_dir, p.global_position - a.aim_origin, a.windup_left(), t)
		if ang == 0.0 or p.is_dashing() or a.contains(p.global_position):  # 영웅이 아직 맞는 자리거나 내닫는 중: 비껴날 때까지 기다린다 (남은 예고 turn_min_left까지, 내달아 나가면 피한 것이라 안 꺾음)
			return
		e.set_meta(&"hell_turn_armed", false)
		if _turn(e, a, ang, p):
			_count(e, &"hell_turns")
			a.set_meta(TellShowData.RINGED, a.data)  # 꺾인 줄은 바닥 예고가 없는 지옥에서도 칠 때까지 보인다 (메인 12-28)
			e.set_meta(&"hell_turn_flash", a.age + t.turn_flash)  # 게임 시간 (공격 틱 delta 누적)
			e.set_meta(&"hell_turn_stamp", Vector3(a.age + t.turn_stamp, t.turn_stamp_scale, e.body_radius * e.size_mult + t.turn_stamp_ahead))  # 끝 시각, 크기, 몸 앞 거리
			e.set_meta(&"hell_turn_stamp_alpha", t.turn_stamp_alpha)
		return


static func _count(e: Enemy, meta: StringName) -> int:
	var n: int = int(e.get_meta(meta, 0)) + 1
	e.set_meta(meta, n)
	return n


## 지금 몸 자리를 축으로 줄·겨눈 점·함께 깐 표시를 돌린다 (남은 걸음도 새 방향으로 걸어 줄 시작에 닿는다). 빠질 길이 없어지면 되돌린다.
static func _turn(e: Enemy, a: EnemyAttack, ang: float, p: Player) -> bool:
	var pivot := e.global_position
	var marks: Array = []
	var sp := e.get_parent() as EnemySpawner
	if e.get_parent():
		for c in e.get_parent().get_children():
			var m := c as BossMark
			if m and m.source == e and not m.struck:
				marks.append(m)
	_rotate(a, marks, pivot, ang)
	if not BossMark.leaves_way(a, marks, p, sp):
		_rotate(a, marks, pivot, -ang)  # 벽·가장자리·다른 예고 때문에 꺾인 줄과 띠 사이에 빠질 곳이 없음
		return false
	a._was_inside = a.contains(p.global_position)  # 꺾인 줄 기준으로 다시 (빠져나감 판정)
	for m: BossMark in marks:
		m._was_inside = m.contains(p.global_position)
	e.queue_redraw()
	return true


## 방향 틀기 도장 크기 (0 = 지금 안 찍음): 꺾인 뒤 turn_stamp초 동안 EnemyArt가 몸 앞 새 방향에 찍는다.
static func turn_stamp_scale(e: Enemy) -> float:
	if e.attack == null or not e.has_meta(&"hell_turn_stamp"):
		return 0.0
	var v: Vector3 = e.get_meta(&"hell_turn_stamp")
	return v.y if e.attack.age < v.x else 0.0


## 방향 틀기 도장 진하기 (EnemyTraitData.turn_stamp_alpha).
static func turn_stamp_alpha(e: Enemy) -> float:
	return float(e.get_meta(&"hell_turn_stamp_alpha", 0.95))


## 방향 틀기 도장을 찍을 몸 앞 거리(px, 몸 반지름 + turn_stamp_ahead).
static func turn_stamp_ahead(e: Enemy) -> float:
	return (e.get_meta(&"hell_turn_stamp") as Vector3).z if e.has_meta(&"hell_turn_stamp") else 0.0


## 방향 틀기 직후 번쩍이는 중인지 (EnemyArt가 예고 번쩍임에 더한다).
static func turn_flashing(e: Enemy) -> bool:
	return e.attack != null and e.has_meta(&"hell_turn_flash") and e.attack.age < float(e.get_meta(&"hell_turn_flash"))


static func _rotate(a: EnemyAttack, marks: Array, pivot: Vector2, ang: float) -> void:
	a.aim_dir = a.aim_dir.rotated(ang)
	a.aim_origin = pivot + (a.aim_origin - pivot).rotated(ang)
	a.target_point = pivot + (a.target_point - pivot).rotated(ang)
	for m: BossMark in marks:
		m.global_position = pivot + (m.global_position - pivot).rotated(ang)
		m.dir = m.dir.rotated(ang)
		m.queue_redraw()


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
		if o and o != e and o.data and not o.data.is_boss and o.data.move_speed > 0.0:  # 걷는 부하만 (목책·불배 같은 서 있는 것 빼고)
			out.append(o.global_position)
	return out


## 꺾어도 되는 예고인가: 빠져나간 예고·짧은 예고(전체 < turn_min_total, 난이도 예고 줄이기 뒤 포함)·이어 둘째 타·사격·다른 꼴은 안 꺾음.
## 꼴 검사는 on_windup과 겹치지만 일부러 다시 (차례 표가 남은 채 다른 길로 예고가 열려도 안전하게, 통합 검토).
static func may_turn(a: EnemyAttack, t: EnemyTraitData) -> bool:
	return a.data != null and not a._evaded and a._windup_total >= t.turn_min_total and not a._chain_hit and not a.is_shoot() 		and t.turn_kinds.has(int(a.data.kind))


## n번째 그 꼴 공격이 늦출 차례이면 (꼴이 다르면 거짓).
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
