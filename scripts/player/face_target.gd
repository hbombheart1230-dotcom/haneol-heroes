class_name FaceTarget
extends RefCounted
## 칠 때 몸을 적 쪽으로 (2026-12-02 사용자 시험판 11: "다른 영웅도 세종처럼 때릴 때 몹을 보게"). 영웅 공통.
## 세종의 던질 때 몸 돌리기(RangedAim.on_throw → ThrowHold.face)와 같은 붙잡기를 근접 한 타와 기술에도 쓴다.
## 값은 영웅마다 BasicAttackData (strike_face_time·skill_face_time·face_turn_speed, 0이면 끔 = 예전 그대로).
## 내닫기 중에는 하지 않는다 (ThrowHold.face가 막는다) — 몸은 내닫는 쪽.


## 근접 한 타: 휘두르는 쪽(겨눈 적)으로 strike_face_time초.
static func on_strike(p: Player, swing_dir: Vector2, d: BasicAttackData) -> void:
	if p == null or d == null or d.strike_face_time <= 0.0:
		return
	ThrowHold.face(p, swing_dir, d.strike_face_time)


## 기술 시전 직후: 모으기 기술은 겨눈 쪽, 그 밖은 face_range 안 가장 가까운 적 쪽 (없으면 그대로).
## 시전이 쓴 방향은 바꾸지 않는다 (몸만 돌림 — 기술이 이미 나간 뒤에 부른다).
static func on_skill(p: Player, aim: Vector2, enemies: Array, d: BasicAttackData) -> void:
	if p == null or d == null or d.skill_face_time <= 0.0:
		return
	var dir := aim
	if dir.length_squared() <= 0.0001:
		var n := Targeting.nearest(enemies, p.global_position, d.face_range) as Node2D
		if n == null:
			return
		dir = n.global_position - p.global_position
	ThrowHold.face(p, dir, d.skill_face_time)


## 그림이 보는 쪽을 want로 돌리기 (초당 deg_per_s도까지, 0이면 바로). 내닫기 중엔 바로 (내닫는 쪽).
static func turn(shown: Vector2, want: Vector2, deg_per_s: float, delta: float, snap: bool) -> Vector2:
	if want.length_squared() <= 0.0001:
		return shown
	if snap or deg_per_s <= 0.0 or shown.length_squared() <= 0.0001:
		return want.normalized()
	var a := shown.angle_to(want)
	var step := deg_to_rad(deg_per_s) * delta
	if absf(a) <= step:
		return want.normalized()
	return shown.normalized().rotated(signf(a) * step)
