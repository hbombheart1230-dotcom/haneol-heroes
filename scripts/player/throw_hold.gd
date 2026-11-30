class_name ThrowHold
extends RefCounted
## 원거리 평타를 던지는 순간 몸을 탄 쪽으로 잠깐 붙잡아 두기 (Player._face_hold, 시험판 6 세종 "뒤로 쏘기", RangedAim.on_throw)와
## 그 붙잡음·걷기 느려짐을 끝내는 한 곳 (대시 PlayerDash, 구역 넘기 Player.halt, 기술 시전 SkillCaster.cast).


## seconds초 동안 몸을 dir 쪽으로 (그동안 걷는 쪽으로 돌아가지 않음). 대시 중이면 하지 않는다.
static func face(p: Player, dir: Vector2, seconds: float) -> void:
	if p == null or dir.length_squared() <= 0.0001 or seconds <= 0.0 or p.is_dashing():
		return
	p.facing = dir.normalized()
	p._face_hold = maxf(p._face_hold, seconds)


## 붙잡은 몸 방향과 걷기 느려짐(slow_for)을 끝낸다. 구역 넘기·기술 시전은 던지기로 붙잡은 중일 때만 (근접 영웅의 휘두름 느려짐은
## 예전처럼 그대로 — 한산 순신 sim이 갈리던 것, 2026-12-01). always면 늘 (대시: 예전에도 휘두름 느려짐을 끊었다).
static func clear(p: Player, always: bool = false) -> void:
	if p == null or (not always and p._face_hold <= 0.0):
		return
	p._face_hold = 0.0
	p._swing_left = 0.0
