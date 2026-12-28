class_name BrushHead
extends RefCounted
## 휜 붓 화살촉과 뒤따르는 마른 붓줄 (35, DashCue): 그림 한 장(InkPaint.ARROW_HEAD)을 곧은 V 그대로 찍는 대신 두 팔만 휘어 그린다.
## 끝은 그림 그대로라 한 붓으로 꺾인 듯 이어지고 뾰족하다 (팔을 따로 떼어 그으면 끝이 벌어져 잎 두 장으로 읽혔다). 새 그림 없이 그리기 하나.

const COLS := 12  ## 끝 → 꼬리 칸
const LINE_STEPS := 8
const SLOPE := 0.44  ## 그림 속 팔의 가운데 줄: 끝에서 d만큼 뒤면 옆으로 d의 이만큼
const STRAIGHT := 0.45  ## 끝에서 여기까지에 걸쳐 휨·굵기가 든다 (끝은 그대로)
const RIM := 1.32  ## 먹 테의 크기 배
## 팔마다 [쪽, 길이 배, 휨 (크기의 몫), 굵기 배]: 서로 달라야 찍어 낸 V로 안 보인다.
## 휨은 안쪽(음수): 끝이 좁고 꼬리가 벌어져 더 뾰족하다. 바깥쪽이면 끝이 무뎌진다
const ARMS := [[-1.0, 1.0, -0.05, 1.15], [1.0, 0.9, -0.035, 0.95]]
## 붓줄: 그림의 위 팔 하나를 곧게 편 것 (꼬리 = 갈라진 털, 앞 = 모인 붓끝)
const LINE_BACK := Vector2(0.10, 0.0)
const LINE_FRONT := Vector2(0.80, 0.40)
const LINE_HALF := 0.115

var _ink := InkBatch.new()


## 순수: 그림에서 끝부터 d (0 끝 → 1 꼬리), 가운데 줄부터 y (0 → 0.5)인 점이 놓일 자리 (크기 1, 오른쪽이 앞).
static func bend(d: float, y: float, arm: Array) -> Vector2:
	var g := smoothstep(0.0, STRAIGHT, d)
	var x := 0.5 - d * lerpf(1.0, arm[1], g)
	if y <= 0.0:
		return Vector2(x, 0.0)
	var mid := SLOPE * d
	return Vector2(x, float(arm[0]) * (mid + float(arm[2]) * sin(PI * d) + (y - mid) * lerpf(1.0, arm[3], g)))


## 순수: 붓줄의 굵기 몫 (u = 0 꼬리 → 1 앞).
static func line_thick(u: float) -> float:
	return 1.0 - 0.8 * pow(maxf(0.0, (u - 0.3) / 0.7), 1.6)


## 화살촉 하나: 먹 테, 그 위에 몸.
func put(pos: Vector2, ang: float, size: Vector2, rim: Color, core: Color) -> void:
	for look: Array in [[size * RIM, rim], [size, core]]:
		if (look[1] as Color).a > 0.0:
			var xf := Transform2D(ang, pos) * Transform2D.IDENTITY.scaled(look[0])
			for arm: Array in ARMS:
				_arm(xf, arm, look[1])


func _arm(xf: Transform2D, arm: Array, col: Color) -> void:
	for i in COLS + 1:
		var d := float(i) / COLS
		var j := _ink.points.size()
		for y: float in [0.0, SLOPE * d * 0.4, 0.5]:
			_ink.points.append(xf * bend(d, y, arm))
			_ink.uvs.append(Vector2(1.0 - d, 0.5 + float(arm[0]) * y))
			_ink.colors.append(col)
		if i < COLS:
			_ink.indices.append_array(PackedInt32Array([j, j + 3, j + 4, j, j + 4, j + 1, j + 1, j + 4, j + 5, j + 1, j + 5, j + 2]))


## 뒤따르는 붓줄 (back 꼬리 → front 앞, 굵기 wide): 테는 사방 4px 밖, 앞은 조금 더.
func line(back: Vector2, front: Vector2, wide: float, rim: Color, core: Color) -> void:
	var way := (front - back).normalized()
	_strip(back - way * 4.0, front + way * 8.0, wide + 13.0, rim)
	_strip(back, front, wide, core)


func _strip(back: Vector2, front: Vector2, wide: float, col: Color) -> void:
	if col.a <= 0.0:
		return
	var n := (front - back).normalized().orthogonal() * -wide * 0.5
	var side := (LINE_FRONT - LINE_BACK).normalized().orthogonal() * -LINE_HALF
	for i in LINE_STEPS + 1:
		var u := float(i) / LINE_STEPS
		var j := _ink.points.size()
		for s: float in [-1.0, 1.0]:
			_ink.points.append(back.lerp(front, u) + n * line_thick(u) * s)
			_ink.uvs.append(LINE_BACK.lerp(LINE_FRONT, u) + side * s)
			_ink.colors.append(col)
		if i < LINE_STEPS:
			_ink.indices.append_array(InkBatch.ribbon_idx(j))


func flush(c: CanvasItem) -> void:
	_ink.flush(c, InkPaint.ARROW_HEAD)
