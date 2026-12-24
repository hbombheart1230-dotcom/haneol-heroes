class_name FlingWind
extends RefCounted
## 던져지거나 튕겨 날아가는 몸 뒤의 바람 줄 넷 (갈다합 던짐·오이당 배 튕기기, 29). 한 덩이 흰 획은 칼로, 짧은 흰 줄 다발은 가시로 읽혀서
## 몸이 실제로 지나온 길에만 가는 줄로 남긴다 (12-24 처음 보는 눈). 있는 붓 줄 하나를 나눠 쓴다 — 그리기 하나.

const KEEP := 15  ## 남기는 자리 수 (틀)
const LINES := [[-26.0, 0.70, 13.0], [-9.0, 1.0, 17.0], [8.0, 0.82, 12.0], [25.0, 0.58, 15.0]]  ## [옆으로 비킨 px, 길이 몫, 굵기]

var path := PackedVector2Array()


func follow(at: Vector2) -> void:
	path.append(at)
	if path.size() > KEEP:
		path.remove_at(0)


## 내려선 뒤: 뒤에서부터 걷힌다.
func fade() -> void:
	if path.size() > 0:
		path.remove_at(0)


## c의 원점이 origin에 있을 때 (자리는 세계 px).
func draw(c: CanvasItem, col: Color, origin: Vector2 = Vector2.ZERO) -> void:
	if path.size() < 3:
		return
	var a := path[path.size() - 1] - origin
	var run := path[0] - origin - a
	if run.length() < 30.0:
		return
	var side := run.normalized().orthogonal()
	for l: Array in LINES:
		var from := a + side * float(l[0]) + run * 0.12
		InkPaint.along(c, InkPaint.STREAK, from, from + run * float(l[1]), l[2], col)
