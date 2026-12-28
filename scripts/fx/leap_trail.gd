class_name LeapTrail
extends RefCounted
## 이만주 도약이 지나온 길: 뛴 자리 → 내린 자리로 바닥이 얼음판이 되어 갈라진다 (12-23 얼음 붓 획 → 30: 푸른 불꽃으로 보여 먼 돌진과 같은 말로).

const ROAD := preload("res://data/vfx/road/limanju_leap.tres")
const FINALE := preload("res://data/vfx/road/limanju_finale.tres")  # 필살의 끝 (BossElementFx.burst)
const LAND := preload("res://data/vfx/road/limanju_land.tres")  # 평소 도약의 착지
const SLAM := preload("res://data/vfx/road/limanju_slam.tres")  # 뛰지 않고 겨눈 자리를 찍는 내려찍기
const WIDTH := 74.0


static func play(parent: Node, from: Vector2, to: Vector2) -> RoadFx:
	if parent == null or GameTime.clock.is_valid() or from.distance_to(to) < 60.0:
		return null
	return RoadFx.play(ROAD, from, to, WIDTH)
