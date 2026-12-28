class_name InfantryWallPlan
extends RefCounted
## 신라 보병 벽의 걸음 곡선·자리·물 (33·35, 순수 계산 — 시험이 직접 읽는다).


## 머리 진행 0~1: 한 걸음마다 wait_share 몫은 선 채 기다리고 나머지는 가속(ease_pow)해 확 나아간다. 북(도착)은 p = k/steps에서 진행과 같다.
## late = 이 군사가 발을 늦게 떼는 몫 (한 걸음 대비): 앞사람이 닿은 뒤 그만큼 늦게 닿는다.
static func stepped(d: InfantryWallSceneData, p: float, late: float = 0.0) -> float:
	var s := maxf(p * d.steps - late, 0.0)
	if late <= 0.0:
		s = minf(s, d.steps)
	var k := floorf(s) if s < d.steps else maxf(d.steps - 1.0, 0.0)
	var f := minf(s - k, 1.0)
	var e := 0.0 if f < d.wait_share else pow((f - d.wait_share) / (1.0 - d.wait_share), d.ease_pow)
	return (k + e) / d.steps


## 군사마다 줄 안 자리 (x = 화면 폭 몫, y = 앞줄 뒤 화면 높이 몫). 줄마다 수가 달라 칸이 엇갈린다.
static func slots(d: InfantryWallSceneData) -> PackedVector2Array:
	var out := PackedVector2Array()
	var span := 1.0 + d.margin * 2.0
	for r in d.line_counts.size():
		var n := d.line_counts[r]
		for c in n:
			out.append(Vector2(-d.margin + (c + 0.5 + d.stagger * 0.5 * (1.0 if r % 2 else -1.0) * (0.5 if r else 0.0)) / n * span, r * d.row_gap))
	return out


## 군사마다 발을 늦게 떼는 몫 (0~lag): 이웃끼리 고르게 어긋남. 가운데 첫 군사 하나는 0 (판정과 같은 때).
static func late(d: InfantryWallSceneData, i: int) -> float:
	return fposmod(i * 0.618034, 1.0) * d.lag


## 이 바닥 그림(경로)에서 at이 물 위인가.
static func wet(d: InfantryWallSceneData, floor_path: String, at: Vector2) -> bool:
	var i := d.water_floors.find(floor_path)
	return i >= 0 and i < d.water_areas.size() and Geometry2D.is_point_in_polygon(at, d.water_areas[i])
