class_name SimDodge
extends RefCounted
## 시뮬 봇이 예고를 보고 피하는 대시 (BossSim에서 나눔, 파일 400줄): 맞을 예고면 옆이나 바깥으로.


static func dodge(sim: BossSim, list: Array) -> bool:
	if sim.player.is_dashing():
		return false
	var p := sim.player.global_position
	for e in list:
		var a: EnemyAttack = e.attack
		if a == null or a.state != EnemyAttack.State.WINDUP:
			sim._missed.erase(a)
			_seen_at.erase(a)
			continue
		if not sim._missed.has(a):
			sim._missed[a] = randf() < sim.miss_rate
		var marks := _marks_of(sim, e) if LEARNED else []
		var in_marks := _in_marks(marks, p)
		if sim._missed[a] or a.windup_left() > BossSim.REACT or not (sees(a, p) or in_marks):
			continue
		if LEARNED and not in_marks and not noticed(sim, a):  # 보이는 것만 (표시 BossMark는 늘 그려짐)
			var key := "%s %s %.2f" % [e.data.id, EnemyAttackData.Kind.find_key(a.data.kind), a._windup_total]  # 탐침: 늦춘 예고
			delayed[key] = int(delayed.get(key, 0)) + 1
			continue
		var dir := side(a.aim_dir, p - a.aim_origin) if a.is_shoot() else escape_dir(a, p)
		if LEARNED and not a.is_shoot():
			dir = clear_dir(a, marks, p, dir, sim.player.dash_distance)
		sim.player.request_dash(dir)
		return true
	return false


## 배운 봇 (기본, 메인 결정 2026-12-02 — HH_LEARNED=0이면 예전 봇): 함께 깔린 표시(BossMark)도 보고, 내닫기 끝이 예고·표시 모두 밖인 방향을 고른다
## (기본 방향에서 가까운 쪽부터 24방향). 답이 있으면 다시 거의 안 맞아야 한다 = 길이 남아 있다는 증거.
static var LEARNED: bool = OS.get_environment("HH_LEARNED") != "0"
## 예고마다 알아챈 시각 (판 시계 sim._t). INF = 못 알아챔 (몸짓만인데 굴림 실패, 또는 아직 안 보임).
static var _seen_at := {}
## 탐침: 눈 때문에 피하기를 미룬 틱 수 (적 id 종류 예고길이 → 수).
static var delayed := {}


## 배우는 봇이 이 예고를 알아챘나 (SimEyesData): min(바닥 예고가 켜진 때 + 반응, 예고 시작 + 반응 + 몸짓 몫 — 몸짓은 확률
## body_notice로 예고마다 한 번 굴림). 바닥 켜짐은 TellShowData와 같은 규칙 (지금·나: 처음부터, 다: 끝 late_window초 전, 가: 없음,
## 남기는 공격 keeps_floor는 늘). 눈 끔이면 늘 true (예전 봇).
static func noticed(sim: BossSim, a: EnemyAttack) -> bool:
	var eyes := SimEyesData.get_default()
	if eyes == null or not eyes.on:
		return true
	if _seen_at.size() > 4000:
		_seen_at.clear()
	var ts := TellShowData.get_default()
	var end := sim._t + a.windup_left()
	var started := end - a._windup_total
	var floor_from := started
	if not ts.keeps_floor(a.data):
		match ts.mode_for(a.tell_level):
			TellShowData.Mode.LATE:
				floor_from = maxf(started, end - ts.late_window)
			TellShowData.Mode.NONE:
				floor_from = INF
	if floor_from <= started:  # 처음부터 바닥이 보임 (보통): 굴림 없이 (무작위 차례를 바꾸지 않게)
		return sim._t >= started + eyes.react
	if not _seen_at.has(a):  # 바닥이 늦거나 없음: 몸짓·소리로 알아채나 한 번 굴림 (다·가 둘 다 몸짓은 처음부터 있다)
		_seen_at[a] = started + eyes.react + eyes.body_extra if randf() < eyes.body_notice else INF
	return sim._t >= minf(floor_from + eyes.react, float(_seen_at[a]))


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
		return absf(off.dot(a.aim_dir.orthogonal())) < 50.0 and off.dot(a.aim_dir) > 0.0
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
	return off.normalized() if off.length_squared() > 1.0 else a.aim_dir.orthogonal()


static func side(dir: Vector2, off: Vector2) -> Vector2:
	var n := dir.orthogonal()
	return n if off.dot(n) >= 0.0 else -n
