class_name ShotInk
extends RefCounted
## 적 탄 보이기 붓 그림 모음 (ShotTrailLayer·LaneStrike 포탄): 그림 한 장마다 InkBatch 하나 — 번짐(WASH), 꼬리(TAIL), 화살 밑획(STROKE), 방울(DOT).
## 차례는 번짐 → 꼬리 → 밑획 → 방울 (그림자·테두리 위에 자취, 그 위에 포탄). flush 한 번에 그리기 호출 최대 넷.

var _wash := InkBatch.new()
var _tail := InkBatch.new()
var _dot := InkBatch.new()
var _stroke := InkBatch.new()


## 둥근 먹·종이 번짐: center에 반지름 size(가로·세로), angle만큼 돌림.
func wash(center: Vector2, size: Vector2, angle: float, color: Color) -> void:
	_wash.stamp(Transform2D(angle, center), Rect2(-size, size * 2.0), color)


## 먹 꼬리: from(굵음)에서 to로 가늘게 (InkPaint.tail과 같은 그림).
func tail(from: Vector2, to: Vector2, thick: float, color: Color) -> void:
	var d := to - from
	var len := d.length()
	if len < 0.5:
		return
	_tail.stamp(Transform2D(d.angle(), from), Rect2(0.0, -thick * 0.5, len, thick), color)


## 먹 방울 하나 (InkPaint.DOT, 원 대신).
func dot(center: Vector2, radius: float, color: Color) -> void:
	_dot.stamp(Transform2D(0.0, center), Rect2(-Vector2.ONE * radius, Vector2.ONE * radius * 2.0), color)


## 곧은 한 획 (InkPaint.STROKE): from의 갈라진 털에서 to의 뾰족한 붓끝으로.
func stroke(from: Vector2, to: Vector2, thick: float, color: Color) -> void:
	var d := to - from
	_stroke.stamp(Transform2D(d.angle(), from), Rect2(0.0, -thick * 0.5, d.length(), thick), color)


func flush(c: CanvasItem) -> void:
	_wash.flush(c, InkPaint.WASH)
	_tail.flush(c, InkPaint.TAIL)
	_stroke.flush(c, InkPaint.STROKE)
	_dot.flush(c, InkPaint.DOT)
