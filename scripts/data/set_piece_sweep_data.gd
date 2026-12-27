class_name SetPieceSweepData
extends Resource
## 화면을 쓰는 역사 장면의 판정 (33 사용자 12-26 "아군 지원도 잡몹은 다 쓸정도로"): 치는 순간의 화면 안 졸병은 모두 쓰러진다 (난이도와 상관없이).
## strokes가 있으면 예고 동안 획이 닿는 때에 그 자리의 졸병이, 비어 있으면 (한산) 왼쪽 끝 → 오른쪽 끝으로 차례로 (first_u → last_u) 쓰러지고,
## 남은 자리는 큰 타(u = 0)에. 정예·중장은 지금 몫(commander_scale), 우두머리 0.

@export var strokes: Array[SetPieceStroke] = []

@export_group("양옆 먼저 (strokes가 비었을 때)")
@export var first_u: float = -0.85  ## 왼쪽 끝이 맞는 때
@export var last_u: float = -0.2  ## 오른쪽 끝이 맞는 때
@export_range(0.05, 0.5) var side_part: float = 0.333  ## 양옆에서 먼저 쓸리는 폭 (화면 폭 대비, 한쪽)


## 화면 자리 p(px, 왼쪽 위 기준)가 맞는 때 (늦어도 큰 타 0).
func land_u(p: Vector2, size: Vector2) -> float:
	if strokes.is_empty():
		return _sides(p.x / size.x)
	var u := 0.0
	for s in strokes:
		u = minf(u, s.land_u(p, size))
	return u


func _sides(x: float) -> float:
	var mid := (first_u + last_u) * 0.5
	if x < side_part:
		return lerpf(first_u, mid, clampf(x / side_part, 0.0, 1.0))
	if x > 1.0 - side_part:
		return lerpf(mid, last_u, clampf((x - 1.0 + side_part) / side_part, 0.0, 1.0))
	return 0.0
