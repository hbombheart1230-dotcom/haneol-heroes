class_name FlowLineFx
extends FlowRibbonFx
## 곧은 줄 쓸기 (12-23, 대장 평타 내려베기): FlowRibbonFx의 띠 그물을 부채 호 대신 판정 띠(THRUST)의 길을 따라 곧게 편다.
## 바깥 끝 = 판정 끝 (몸에서 length만큼). 그리기 한 번. 값은 FlowRibbonData 그대로.

const POINT := 0.08  ## 붓끝에 남는 굵기

var _len := 100.0
var _bow := 0.0  # 옆으로 휘는 px (FlowRibbonData.bow, 내려베기만)
var _tip := 0.0  # 끝에서 이만큼(길의 몫)부터 가늘어진다 (FlowRibbonData.tip, 내려베기만)


## origin = 몸(판정 띠 시작), aim = 겨눈 쪽, 길이 length·폭 width(판정 띠의 폭, 띠 두께는 그 몫).
static func line(parent: Node, d: FlowRibbonData, origin: Vector2, aim: Vector2, length: float, width: float, tier: int = 0, tip: float = 0.0) -> FlowLineFx:
	if parent == null or d == null or d.palette == null or length <= 1.0:
		return null
	var w := FxWeightData.data()
	d = w.thick(d, tier, ["thick"])
	if w.again(tier) > 0:  # 4단계: 옆에 가는 줄 하나 더
		line(parent, d, origin + aim.normalized().orthogonal() * width * w.SIDE_AGAIN, aim, length, width * w.THICK_AGAIN, 0, tip)
	var fx := FlowLineFx.new()
	fx.data = d
	fx._len = length
	if tip > 0.0:
		fx._len *= 1.0 + d.over
		fx._bow = width * d.bow
	fx._r = fx._len
	fx._tip = tip
	fx._w = maxf(width * d.thick, 6.0)
	fx.rotation = aim.angle()
	fx._dress(parent, origin, length)
	return fx


## 길 s (0 몸 쪽 ~ 1 바깥 끝), 폭 v (0 ~ 1): 바깥 가장자리가 v=1.
func at(s: float, v: float) -> Vector2:
	var k := lerpf(1.0, POINT, pow(clampf((s - 1.0 + _tip) / _tip, 0.0, 1.0), 1.5)) if _tip > 0.0 else 1.0
	return Vector2(s * _len, (v - 0.5) * _w * k + _bow * sin(PI * s))  # 두께 = _w 하나 (부채 띠처럼 안쪽 끝이 아니라 줄 가운데가 판정 길)
