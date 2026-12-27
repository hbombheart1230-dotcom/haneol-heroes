class_name SetPieceFan
extends SetPieceStroke
## 부채꼴로 도는 쓸기 (33): points[0]에서 본 방향이 from_deg → to_deg로 돌며 (0 = 오른쪽, -90 = 위) 지나는 때에 맞는다.
## spread는 가운데에서 멀수록 늦어지는 시간 (초 / 화면 폭 하나: 날아가는 시간).

@export var from_deg: float = -170.0
@export var to_deg: float = -10.0


## 머리 방향 (라디안).
func angle(u: float) -> float:
	return deg_to_rad(lerpf(from_deg, to_deg, ratio(u)))


func land_u(p: Vector2, size: Vector2) -> float:
	var v := p - points[0] * size
	var far := v.length() / size.x
	if reach > 0.0 and far > reach:
		return INF
	var mid := deg_to_rad((from_deg + to_deg) * 0.5)
	var a := rad_to_deg(mid + angle_difference(mid, v.angle()))
	return lerpf(from_u, to_u, clampf((a - from_deg) / (to_deg - from_deg), 0.0, 1.0)) + far * spread
