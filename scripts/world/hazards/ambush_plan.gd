class_name AmbushPlan
extends RefCounted
## 4군 숲 매복의 계획 (33, 순수 계산 — 시험이 직접 읽는다): 무리 수, 군사마다 무리 안 자리, 획을 따라간 때의 머리 자리.

static func groups(ev: BattleEventData) -> int:
	return ev.sweep.strokes.size()


## 군사 수 합.
static func total(d: AmbushSceneData) -> int:
	var n := 0
	for k in d.group_sizes:
		n += k
	return n


## 군사 i의 무리 번호.
static func group_of(d: AmbushSceneData, i: int) -> int:
	var acc := 0
	for g in d.group_sizes.size():
		acc += d.group_sizes[g]
		if i < acc:
			return g
	return maxi(d.group_sizes.size() - 1, 0)


## 군사 i가 제 무리 안에서 몇 번째인지.
static func index_in_group(d: AmbushSceneData, i: int) -> int:
	var acc := 0
	for g in d.group_sizes.size():
		if i < acc + d.group_sizes[g]:
			return i - acc
		acc += d.group_sizes[g]
	return 0


## 무리 안 k번째 군사의 자리: x = 옆(화면 폭 몫, 가운데 0), y = 머리 뒤(화면 높이 몫, 아래쪽 +).
static func slot(d: AmbushSceneData, k: int) -> Vector2:
	var c := k % d.cols
	var r := k / d.cols
	return Vector2((c - (d.cols - 1) * 0.5) * d.lane_gap, r * d.row_gap)


## 획 s의 머리가 때 u에 있는 자리(px, 화면 왼쪽 위 기준): 끝을 지나면 같은 방향으로 더 달린다 (곧은 길).
static func head(d: AmbushSceneData, s: SetPieceStroke, u: float, size: Vector2) -> Vector2:
	var a := s.at(0.0, size)
	var b := s.at(1.0, size)
	var p := (u - s.from_u) / maxf(s.to_u - s.from_u, 0.001)
	return a + (b - a) * clampf(p, 0.0, 1.0 + d.over_run)


## 달리는 방향 (단위).
static func dir_of(s: SetPieceStroke, size: Vector2) -> Vector2:
	return (s.at(1.0, size) - s.at(0.0, size)).normalized()


## 길이 수직에서 벗어난 각 (도): 뒷모습이 어색하지 않게 20도 안이어야 한다.
static func tilt_deg(s: SetPieceStroke, size: Vector2) -> float:
	var v := s.at(1.0, size) - s.at(0.0, size)
	return rad_to_deg(absf(atan2(v.x, -v.y)))
