class_name BrushHead
extends RefCounted
## 붓 획 둘로 긋는 화살촉 (34, DashCue): 그림 한 장(InkPaint.ARROW_HEAD)을 돌려 찍은 곧은 V 대신, 그 그림의 위아래 획을 하나씩 떼어
## 휘게 긋는다. 위 획이 굵고 끝까지 가며, 아래 획은 가늘고 조금 못 미쳐 멎는다. 꼬리는 갈라진 털, 끝은 모여 뾰족하다. 그리기 하나.

const STEPS := 10  ## 획 하나의 마디
const HALF_UV := 0.10  ## 그림에서 획 가운데부터 가장자리까지
## 획마다 [꼬리, 굽는 점, 끝 (크기 1, 오른쪽이 앞), 굵기, 그림 속 꼬리, 그림 속 끝]
const STROKES := [
	[Vector2(-0.54, 0.56), Vector2(0.15, 0.40), Vector2(0.50, 0.05), 0.26, Vector2(0.06, 1.0), Vector2(0.90, 0.555)],
	[Vector2(-0.58, -0.54), Vector2(0.14, -0.36), Vector2(0.58, 0.02), 0.32, Vector2(0.13, 0.02), Vector2(0.93, 0.475)]]
const RIM := 0.065  ## 테가 획 밖으로 나온 폭 (크기의 몫)

var _ink := InkBatch.new()


## 순수: 획의 굵기 몫 (u = 0 꼬리 → 1 끝). 앞 4할에서 모인다 (다 모으면 끝의 흰 살이 사라져 잎 두 장으로 읽혔다).
static func thick(u: float) -> float:
	return 1.1 * (1.0 - pow(maxf(0.0, (u - 0.6) / 0.4), 1.7) * 0.78)


## 순수: 획 s의 가운데 줄에서 u 자리 [점, 앞 방향] (크기 size).
static func at(s: Array, u: float, size: Vector2) -> Array:
	var a: Vector2 = s[0] * size
	var b: Vector2 = s[1] * size
	var c: Vector2 = s[2] * size
	return [a.lerp(b, u).lerp(b.lerp(c, u), u), ((b - a) * (1.0 - u) + (c - b) * u).normalized()]


## 화살촉 하나: 테 두 획을 먼저, 그 위에 몸 두 획.
func put(pos: Vector2, ang: float, size: Vector2, rim: Color, core: Color) -> void:
	var xf := Transform2D(ang, pos)
	for s: Array in STROKES:
		_stroke(xf, s, size, size.x * RIM, rim)
	for s: Array in STROKES:
		_stroke(xf, s, size, 0.0, core)


func _stroke(xf: Transform2D, s: Array, size: Vector2, grow: float, col: Color) -> void:
	if col.a <= 0.0:
		return
	var ua: Vector2 = s[4]
	var uc: Vector2 = s[5]
	var side_uv := (uc - ua).normalized().orthogonal() * -HALF_UV
	for i in STEPS + 1:
		var u := float(i) / STEPS
		var p := at(s, u, size)
		var t: Vector2 = p[1]
		var mid: Vector2 = p[0] + t * grow * (2.0 * u - 1.0) + Vector2(0.7 * u, signf(s[0].y) * (1.15 - 0.75 * u)) * grow  # 테는 바깥쪽으로 비켜 (안쪽에만 보이면 흰 물거품에 묻힌다)
		var n := t.orthogonal() * -(float(s[3]) * size.y * thick(u) * 0.5 + grow * (1.0 - 0.7 * maxf(0.0, (u - 0.8) / 0.2)))
		var j := _ink.points.size()
		_ink.points.append(xf * (mid - n))
		_ink.points.append(xf * (mid + n))
		_ink.uvs.append(ua.lerp(uc, u) - side_uv)
		_ink.uvs.append(ua.lerp(uc, u) + side_uv)
		_ink.colors.append(col)
		_ink.colors.append(col)
		if i < STEPS:
			_ink.indices.append_array(InkBatch.ribbon_idx(j))


func flush(c: CanvasItem) -> void:
	_ink.flush(c, InkPaint.ARROW_HEAD)
