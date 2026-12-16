class_name SimDodge
extends RefCounted
## 시뮬 봇이 예고를 보고 피하는 대시 (BossSim에서 나눔, 파일 400줄): 맞을 예고면 옆이나 바깥으로.


static func dodge(sim: BossSim, list: Array) -> bool:
	if sim.player.is_dashing():
		return false
	if SimHabits.walking(sim):  # 사람 봇 버릇 2: 걸어서 피하는 중
		return true
	if SimDeflect.tick(sim):  # 가끔 화살 쪽으로 내닫아 튕김 (HH_BOT_DEFLECT, 기본 꺼짐)
		return true
	var p := sim.player.global_position
	for e in list:
		var a: EnemyAttack = e.attack
		if a == null or a.state != EnemyAttack.State.WINDUP:
			sim._missed.erase(a)
			SimHuman.forget(a)
			continue
		if SimHuman.ON and not sim._missed.has(a) and not SimHuman.visible(sim, e):
			continue  # 사람 닮은 봇: 화면 밖 예고는 아직 못 봄 (보이면 그때 처음 봄)
		if not sim._missed.has(a):
			sim._missed[a] = SimHuman.first_look(sim, a, list) if SimHuman.ON else randf() < sim.miss_rate
		var marks := _marks_of(sim, e) if LEARNED else []
		var react := SimHuman.react_at(a) if SimHuman.ON else BossSim.REACT
		if sim._missed[a] or a.windup_left() > react:
			continue
		var hit := SimHuman.threat(a, p) if SimHuman.ON else sees(a, p)  # 사람 닮은 봇: 바닥 예고가 없으면 몸짓으로 짐작
		if not (hit or _in_marks(marks, p)):
			continue
		if a.is_shoot() and SimDeflect.wants(sim, e):
			continue  # 피하지 않고 탄을 기다렸다 뚫고 내닫음 (SimDeflect.tick)
		var dir := side(a.aim_dir, p - a.aim_origin) if a.is_shoot() else escape_dir(a, p)
		if SimHuman.ON:
			dir = SimHuman.aim(dir)  # 한 방향 + 오차 (24방향 훑기 없음)
		elif LEARNED and not a.is_shoot():
			dir = clear_dir(a, marks, p, dir, sim.player.dash_distance)
		if not SimHabits.walk_out(sim, a, p, dir):  # 버릇 2: 걸어서 나갈 수 있으면 안 내닫음
			sim.player.request_dash(dir)
		return true
	return SimHabits.back_off(sim)  # 버릇 1: 긴 연타 뒤 물러서기 (피할 것 없을 때만)


## 배운 봇 (기본, 메인 결정 2026-12-02 — HH_LEARNED=0이면 예전 봇): 함께 깔린 표시(BossMark)도 보고, 내닫기 끝이 예고·표시 모두 밖인 방향을 고른다
## (기본 방향에서 가까운 쪽부터 24방향). 답이 있으면 다시 거의 안 맞아야 한다 = 길이 남아 있다는 증거.
static var LEARNED: bool = OS.get_environment("HH_LEARNED") != "0"


static func clear_dir(a: EnemyAttack, marks: Array, p: Vector2, first: Vector2, dist: float) -> Vector2:
	for i in 25:
		var k := int((i + 1) / 2.0) * (1 if i % 2 == 1 else -1)
		var d := first.rotated(TAU * k / 24.0)
		var end := p + d * dist
		if not a.contains(end) and not _in_marks(marks, end):
			return d
	return first


static func _marks_of(sim: BossSim, e: Enemy) -> Array:
	var out: Array = []
	var parent := e.get_parent()
	if parent:
		for c in parent.get_children():
			if c is BossMark and (c as BossMark).source == e and not (c as BossMark).struck:
				out.append(c)
	return out


static func _in_marks(marks: Array, p: Vector2) -> bool:
	for m in marks:
		if is_instance_valid(m) and (m as BossMark).contains(p):
			return true
	return false


## 봇이 이 예고를 맞을 것으로 보는지 (예고 중이고, 쏘기면 겨눈 줄 위, 아니면 예고 영역 안). B6 test_b6_bot_sees_draws도 이것을 쓴다.
static func sees(a: EnemyAttack, p: Vector2) -> bool:
	if a == null or a.state != EnemyAttack.State.WINDUP:
		return false
	if a.is_shoot():
		var off := p - a.aim_origin
		for d in SmartMoves.shot_dirs(a):  # 부채 화살이면 줄마다 (사람은 줄을 다 본다)
			if absf(off.dot(d.orthogonal())) < 50.0 and off.dot(d) > 0.0:
				return true
		return false
	return a.contains(p)


## 예고 영역 밖으로 나가는 대시 방향.
static func escape_dir(a: EnemyAttack, p: Vector2) -> Vector2:
	match a.data.kind:
		EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST, EnemyAttackData.Kind.PULL:
			return side(a.aim_dir, p - a.aim_origin)
		EnemyAttackData.Kind.SLAM:
			var o := p - a.target_point
			return o.normalized() if o.length_squared() > 1.0 else Vector2.RIGHT
	var off := p - a.aim_origin
	if a.data.kind == EnemyAttackData.Kind.SHOCKWAVE and a.data.ring_inner > 0.0 and off.length_squared() > 1.0 \
			and off.length() - a.data.ring_inner < a.data.radius - off.length():
		return -off.normalized()  # 속 빈 고리: 안쪽 테가 더 가까우면 품으로 (고리는 안으로)
	return off.normalized() if off.length_squared() > 1.0 else a.aim_dir.orthogonal()


static func side(dir: Vector2, off: Vector2) -> Vector2:
	var n := dir.orthogonal()
	return n if off.dot(n) >= 0.0 else -n
