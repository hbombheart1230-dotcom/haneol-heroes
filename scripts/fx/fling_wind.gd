class_name FlingWind
extends RefCounted
## 던져지거나 튕겨 날아가는 몸 뒤의 바람 (갈다합 던짐·오이당 배 튕기기, 29 → 32). 한 덩이 흰 획은 칼로, 짧은 흰 줄 다발은 가시로,
## 곧고 납작한 줄 넷은 막대로 읽혔다 (12-25): 구루시마 바람과 같은 붓털 다발(WindHairs)이 몸이 지나온 길을 따라 휘어 남는다. 그리기 하나.

const KEEP := 24  ## 남기는 자리 수 (틀)
const LOOK := preload("res://data/vfx/fling_wind.tres")
const LANES := [[-15.0, 0.80, 0.55], [1.0, 1.0, 0.8], [16.0, 0.66, 1.0]]  ## 다발: [옆으로 비킨 px, 길이 몫, 휘는 몫 (LOOK.bend의 배)]. 모두 한쪽으로: 양옆으로 벌리면 날개로 보였다
const GAP := 40.0  ## 몸과 다발 머리 사이 (px): 몸을 안 덮게. 틀 수로 재면 끝에서 느려질 때 몸에 달라붙는다
const FULL := 150.0  ## 길이 이만큼(px) 되어야 다 진하다
const BENT := 320.0  ## 이만큼 되어야 다 휜다 (짧은 길에서 말려 올라가지 않게)
const DARK := 0.7  ## 가운데 다발은 같은 빛의 먹색: 모래·눈 위에서도 보이게

var path := PackedVector2Array()
var _ink := WindHairs.new()


func follow(at: Vector2) -> void:
	path.append(at)
	if path.size() > KEEP:
		path.remove_at(0)


## 내려선 뒤: 뒤에서부터 걷힌다.
func fade(delta: float = 1.0 / 60.0) -> void:
	for i in mini(maxi(roundi(delta * 60.0), 1), path.size()):  # 느린 화면에서도 같은 시간에 걷힌다
		path.remove_at(0)


## 순수: 길을 따라 처음에서 px만큼 간 자리.
func _along(px: float) -> Vector2:
	for i in range(1, path.size()):
		var step := path[i - 1].distance_to(path[i])
		if px <= step and step > 0.0:
			return path[i - 1].lerp(path[i], maxf(px, 0.0) / step)
		px -= step
	return path[path.size() - 1]


## 순수: 다발 lane의 가운데 길 (꼬리 → 머리, 세계 px). 길이 짧으면 빈 것.
func line(lane: Array) -> PackedVector2Array:
	var out := PackedVector2Array()
	if path.size() < 3:
		return out
	var run := path[path.size() - 1] - path[0]
	var full := -GAP
	for i in range(1, path.size()):
		full += path[i - 1].distance_to(path[i])
	if run.length() < 30.0 or full < 30.0:
		return out
	var side := run.normalized().orthogonal()
	var k := minf(run.length() / BENT, 1.0)
	for n in WindHairs.POINTS:
		var u := float(n) / float(WindHairs.POINTS - 1)
		out.append(_along(full * lerpf(1.0 - float(lane[1]), 1.0, u)) + side * (float(lane[0]) * lerpf(1.0, 0.6, u) + sin(u * PI) * LOOK.bend * k * float(lane[2])))
	return out


## c의 원점이 origin에 있을 때 (자리는 세계 px).
func draw(c: CanvasItem, col: Color, origin: Vector2 = Vector2.ZERO) -> void:
	_ink.clear()
	for i in LANES.size():
		var mid := line(LANES[i])
		if mid.is_empty():
			return
		var side := (mid[mid.size() - 1] - mid[0]).normalized().orthogonal()
		var k := minf(path[0].distance_to(path[path.size() - 1]) / FULL, 1.0)
		var fade_to := PackedFloat32Array()
		for n in mid.size():
			mid[n] -= origin
			fade_to.append(col.a * k * WindHairs.ends(float(n) / float(mid.size() - 1)))
		_ink.bundle(LOOK, mid, fade_to, side, Color(col.darkened(DARK) if i == 1 else col, 1.0), i)
	_ink.flush(c)
