class_name PilsalFarSpot
extends RefCounted
## 필살 답 물체를 대장에게서 멀리 놓을 자리 (순수 계산, 12-22 사용자 "그냥 뚜까패다보면 얻어걸림" → 답 물체는 대장 곁에 두지 않는다).
## from에서 dir 쪽 px에 가장 가까운 자리: 걸을 수 있는 곳 · 단단한 소품 밖 · 대장에게서 min_boss 넘게 · (view가 있으면) 보이는 화면 안.

const TURN := 15.0
const SCALES: Array[float] = [1.0, 0.85, 1.15, 0.7]


## 자리가 없으면 화면 조건을 풀고, 그래도 없으면 Vector2.INF.
static func pick(from: Vector2, dir: Vector2, px: float, min_boss: float, view: Rect2, s: PilsalPushPlan.Space) -> Vector2:
	var at := _scan(from, dir, px, min_boss, view, s)
	return at if at.is_finite() or not view.has_area() else _scan(from, dir, px, min_boss, Rect2(), s)


static func _scan(from: Vector2, dir: Vector2, px: float, min_boss: float, view: Rect2, s: PilsalPushPlan.Space) -> Vector2:
	var face := dir.normalized() if dir.length_squared() > 0.0001 else Vector2.DOWN
	for i in int(180.0 / TURN) + 1:  # 바라던 쪽에서 가까운 것부터, 좌우 번갈아
		for side: float in ([1.0] if i == 0 else [1.0, -1.0]):
			for k in SCALES:
				var at := from + face.rotated(deg_to_rad(i * TURN * side)) * px * k
				if at.distance_to(s.boss) >= min_boss and WalkArea.contains(s.area, at) and not s.bumps(from, at) \
						and (not view.has_area() or view.has_point(at)):
					return at
	return Vector2.INF
