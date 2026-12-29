class_name GwLiftPair
extends GwLiftPlan
## 짝패 '무너지는 땅'에서 들리는 조각들 (37): 갈라진 금의 조각마다 그 자리를 맡은 판정의 판(BrokenGround)이 때리는 때에 들리고, 다섯 판이 함께 꽂히는 때에
## 친 자리에서 먼 조각부터 내려앉는다. 칸은 땅이 기다리는 동안 미리 보고, 친 자리(aim)를 안 뒤에 짠다. 그림뿐, 판정은 SynergyBrokenGround.

const HIGHS: Array[float] = [46.0, 62.0, 84.0]  ## 박자마다 들리는 높이 (px)
const RIPPLE := 0.035  ## 한 판 안에서 가까운 조각과 먼 조각의 사이 (초)
const EARLY := 0.05    ## 다섯이 떨어지기 시작하는 때보다 가장 먼 조각이 이만큼 먼저 (초)
const SETTLE := 0.06
const NEAR := 45.0     ## 뛰어오른 동안 걸을 수 있는 거리 (px)

var plates: Array[BrokenGround.Plate] = []
var from := Vector2.INF
var _woven := Vector2.INF  # 이 자리에서 칠 것으로 보고 짰다


## 친 자리 (땅 가운데에서의 px)와 그때의 판. 미리 짠 뒤 자리가 조금 (NEAR 안) 달라졌으면 맡은 판의 박자가 바뀐 조각만 다시 짠다:
## 뛰어오른 동안 걸으면 내려찍는 틀에 모두 다시 짜던 것 (독립 검토). 나머지는 때가 몇 천분의 초 다를 뿐이다.
func aim(at: Vector2, p_plates: Array[BrokenGround.Plate]) -> void:
	var near := at.distance_to(_woven) <= NEAR
	from = at
	plates = p_plates
	for p in pieces:
		if near and p.beat >= 0 and not plates.is_empty() and p.beat == BrokenGround.owner(plates, p.at).beat:
			continue
		_fit(p)
		if not _order.has(p):
			_order.append(p)
	if not near:
		_woven = at


func _fit(p: Piece) -> void:
	if plates.is_empty():
		return
	var plate := BrokenGround.owner(plates, p.at)
	_lean(p, p.at - from)
	var along := clampf((p.at - plate.at).dot(plate.way) / plate.size, -1.0, 1.0)
	p.beat = plate.beat
	p.high = HIGHS[plate.beat] * (1.0 + 0.2 * p.odd)
	p.when = plate.when + RIPPLE * (0.5 + 0.5 * along)
	p.fall = BrokenGround.FALL_AT - EARLY + SETTLE * (1.0 - clampf(p.at.distance_to(from) / BrokenGround.REACH, 0.0, 1.0))


## 판정이 닿는 땅만 (친 자리에서 REACH 안).
func _stays(p: Piece) -> bool:
	return p.at.distance_to(from) < BrokenGround.REACH and not under(p.shape, hole)
