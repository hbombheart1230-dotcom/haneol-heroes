class_name VineSweepData
extends SetPieceSweepData
## 묵포도 넝쿨의 판정 (33): 넝쿨이 닿으면 감기고, grip초 뒤 그 자리의 송이가 터질 때 쓰러진다.
## 넝쿨은 부를 때마다 적 떼 쪽으로 뻗으므로 (VinePlan.aim) 그 길을 live에 받는다. 비어 있으면 자료의 획 그대로.

@export var grip: float = 0.4  ## 감긴 뒤 송이가 터지기까지 (초)

var live: Array[SetPieceStroke] = []
var drift := Vector2.ZERO  ## 넝쿨이 뿌리박은 화면 왼쪽 위 - 지금 화면 왼쪽 위 (영웅이 달려도 땅에 붙어 있다)

var px := Vector2.ZERO  ## 넝쿨을 짠 화면 크기 (0 = 지금 크기): 줌이 바뀌어도 판정이 땅에 붙은 그림과 같은 자리


func arms() -> Array[SetPieceStroke]:
	return strokes if live.is_empty() else live


## 넝쿨이 닿는 때 (안 닿는 자리 = INF).
func touch_u(p: Vector2, size: Vector2) -> float:
	var u := INF
	for s in arms():
		u = minf(u, s.land_u(p - drift, _px(size)))
	return u


func land_u(p: Vector2, size: Vector2) -> float:
	return minf(touch_u(p, size) + grip, 0.0)


func blow(p: Vector2, size: Vector2) -> Vector2:
	var best: SetPieceStroke = null
	var at := INF
	for s in arms():
		var u := s.land_u(p - drift, _px(size))
		if best == null or u < at:
			best = s
			at = u
	return best.away(p - drift, _px(size)) if best and fell_out else fell_dir.normalized()


func _px(now: Vector2) -> Vector2:
	return now if px == Vector2.ZERO else px
