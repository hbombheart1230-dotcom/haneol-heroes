class_name FlowLineFx
extends FlowRibbonFx
## 곧은 줄 쓸기 (12-23, 대장 평타 내려베기): FlowRibbonFx의 띠 그물을 부채 호 대신 판정 띠(THRUST)의 길을 따라 곧게 편다.
## 바깥 끝 = 판정 끝 (몸에서 length만큼). 그리기 한 번. 값은 FlowRibbonData 그대로.

## 휜 획의 양 끝 굵기 (가운데의 몫): 꼬리는 가늘고 앞머리로 갈수록 두꺼워져 끝에서 조금만 준다.
const TAIL_W := 0.28
const TIP_W := 0.78

var _len := 100.0
var _band := 0.0  # 휜 획이면 판정 띠의 폭, 곧은 줄이면 0
var _out := 1.0  # 바깥(겨눈 쪽)이 +y인가
var _fire: FlowTongue  # 위로 솟는 불 혀 (화면 위쪽 가장자리)


## origin = 몸(판정 띠 시작), aim = 겨눈 쪽, 길이 length·폭 width(판정 띠의 폭, 띠 두께는 그 몫).
static func line(parent: Node, d: FlowRibbonData, origin: Vector2, aim: Vector2, length: float, width: float) -> FlowLineFx:
	if parent == null or d == null or d.palette == null or length <= 1.0:
		return null
	var fx := FlowLineFx.new()
	fx.data = d
	fx._len = length
	fx._r = length
	fx._w = maxf(width * d.thick, 6.0)
	fx.rotation = aim.angle()
	fx._dress(parent, origin, length)
	return fx


## 가로·비스듬한 띠를 쓰는 휜 획 (33, FlowRibbonData.bow): from → to = 칼이 가는 길(띠의 가운데 줄), 바깥 끝 = 겨눈 쪽 띠 가장자리. 무기가 멈추는 끝에서 조각이 튄다.
static func sweep(parent: Node, d: FlowRibbonData, from: Vector2, to: Vector2, width: float, aim: Vector2) -> FlowLineFx:
	if parent == null or d == null or d.palette == null or from.distance_to(to) <= 1.0:
		return null
	var way := (to - from).normalized()
	var fx := FlowLineFx.new()
	fx.data = d
	fx._len = from.distance_to(to)
	fx._r = fx._len
	fx._band = width
	fx._w = maxf(width * d.thick, 6.0)
	fx._out = 1.0 if way.rotated(PI * 0.5).dot(aim) >= 0.0 else -1.0
	fx.rotation = way.angle()
	fx._dress(parent, from, fx._len)
	if d.tongue_px > 0.0:
		var up := Node2D.new()  # 불은 획이 어디로 가든 화면 위로 선다
		up.rotation = -fx.rotation
		fx.add_child(up)
		fx._fire = FlowTongue.make(up, d.palette, d.draw + d.dry, 0.03)
		fx._fire.fine = d.tongue_fine
		fx._lay_fire()
	if d.debris:
		var s := FlowShards.make(d.debris, way - aim.normalized() * 0.5, width * 0.72)
		s.position = fx.at(0.94, 0.62)
		s.rotation = -fx.rotation
		s.wait = 0.09
		fx.add_child(s)
	return fx


func _step() -> void:
	super()
	_lay_fire()


## 불 혀의 밑줄: 획의 화면 위쪽 가장자리 조금 안, 꼬리 쪽 → 지금 앞머리. 앞머리와 같이 자란다.
func _lay_fire() -> void:
	if not is_instance_valid(_fire):
		return
	var head := at_time(data, _t).x
	var v := data.tongue_in if (at(0.5, 0.0).rotated(rotation)).y < (at(0.5, 1.0).rotated(rotation)).y else 1.0 - data.tongue_in
	_fire.lay(at(head * 0.2, v).rotated(rotation), at(head * 0.96, v).rotated(rotation), data.tongue_px)


## 길 s (0 몸 쪽 ~ 1 바깥 끝), 폭 v (0 ~ 1): 바깥 가장자리가 v=1.
func at(s: float, v: float) -> Vector2:
	if _band > 0.0:
		var u := clampf(2.0 * s - 1.0, -1.0, 1.0)
		var w := _w * lerpf(TAIL_W, 1.0, smoothstep(0.0, 0.62, s)) * lerpf(1.0, TIP_W, smoothstep(0.86, 1.0, s))  # 네모로 잘린 끝이 아니라 붓이 닿고 떨어지는 끝
		return Vector2(s * _len, _out * (_band * (0.5 - data.bow * u * u) - w * (1.0 - v)))
	return Vector2(s * _len, (v - 0.5) * _w)  # 두께 = _w 하나 (부채 띠처럼 안쪽 끝이 아니라 줄 가운데가 판정 길)
