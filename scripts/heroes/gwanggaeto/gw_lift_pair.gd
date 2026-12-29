class_name GwLiftPair
extends GwLiftPlan
## 짝패 '무너지는 땅'에서 들리는 조각들 (37): 갈라진 금의 조각마다 그 자리를 맡은 판정의 판(BrokenGround)이 때리는 때에 들리고, 다섯 판이 함께 꽂히는 때에
## 친 자리에서 먼 조각부터 내려앉는다. 칸은 땅이 기다리는 동안 미리 보고, 친 자리(aim)를 안 뒤에 짠다. 그림뿐, 판정은 SynergyBrokenGround.

const HIGHS: Array[float] = [46.0, 62.0, 84.0]  ## 박자마다 들리는 높이 (px)
const RIPPLE := 0.035  ## 한 판 안에서 가까운 조각과 먼 조각의 사이 (초)
const EARLY := 0.05    ## 다섯이 떨어지기 시작하는 때보다 가장 먼 조각이 이만큼 먼저 (초)
const SETTLE := 0.06

var plates: Array[BrokenGround.Plate] = []
var from := Vector2.INF


## 친 자리 (땅 가운데에서의 px)와 그때의 판. 자리가 바뀌었으면 때가 달라진 조각만 다시 짠다.
func aim(at: Vector2, p_plates: Array[BrokenGround.Plate]) -> void:
	if at.is_equal_approx(from):
		return
	from = at
	plates = p_plates
	for p in pieces:
		var was := p.when
		_fit(p)
		if (p.parts.is_empty() or not is_equal_approx(was, p.when)) and not _order.has(p):
			_order.append(p)


func _fit(p: Piece) -> void:
	if plates.is_empty():
		return
	var plate := BrokenGround.owner(plates, p.at)
	_lean(p, p.at - from)
	var along := clampf((p.at - plate.at).dot(plate.way) / plate.size, -1.0, 1.0)
	p.high = HIGHS[plate.beat] * (1.0 + 0.2 * p.odd)
	p.when = plate.when + RIPPLE * (0.5 + 0.5 * along)
	p.fall = BrokenGround.FALL_AT - EARLY + SETTLE * (1.0 - clampf(p.at.distance_to(from) / BrokenGround.REACH, 0.0, 1.0))


## 판정이 닿는 땅만 (친 자리에서 REACH 안).
func _stays(p: Piece) -> bool:
	return p.at.distance_to(from) < BrokenGround.REACH and not under(p.shape, hole)
