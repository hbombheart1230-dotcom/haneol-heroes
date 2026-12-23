class_name LeapTrail
extends RefCounted
## 이만주 도약이 지나온 길: 뛴 자리 → 내린 자리로 얼음 붓 한 획 (12-23, 바위 화환 그림 대신). 덮치기와 같은 붓.

const STROKE := preload("res://data/vfx/element/limanju_leap_trail.tres")


static func play(parent: Node, from: Vector2, to: Vector2) -> ElementStrokeFx:
	if parent == null or GameTime.clock.is_valid() or from.distance_to(to) < 60.0:
		return null
	return ElementStrokeFx.band(parent, STROKE, from, to - from, from.distance_to(to), 74.0)
