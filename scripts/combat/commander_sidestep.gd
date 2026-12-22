class_name CommanderSidestep
extends RefCounted
## 비켜설 방향 셈 (적장 행동 A 피하기가 쓴다, CommanderMovesActs._a). 예전 어려움 비켜서기(지금)는 12-22 적장 행동 새로로 굳히며 지움.


## 순수: 기술 자리(center, reach) 안이면 바깥으로 나갈 방향 (영웅 반대쪽), 밖이면 ZERO.
static func step_dir(me: Vector2, center: Vector2, reach: float, hero: Vector2) -> Vector2:
	if me.distance_to(center) > reach:
		return Vector2.ZERO
	var away := me - hero if me.distance_squared_to(hero) > 1.0 else me - center
	if away.length_squared() < 1.0:
		away = Vector2.RIGHT
	return away.normalized()
