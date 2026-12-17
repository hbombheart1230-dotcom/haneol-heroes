class_name PilsalWhirl
extends Node2D
## 필살 답 소용돌이 (구루시마 '갈고리 걸기', 12-17): 울돌목 물살 소용돌이 하나. 피해 없음, 답 창 동안만 (PilsalHookAnswer).
## 붓 고리(InkPaint.BRUSH_RING) 두 겹이 돌고 안쪽에 붓 물결 — 물빛, 빨강·금 아님. 갈고리가 걸리면 caught가 켜져 크게 일렁인다.

var radius := 95.0
var color := Color(0.42, 0.66, 0.78, 0.8)
var caught := false
var _t := 0.0


func _process(delta: float) -> void:
	_t += delta * (3.0 if caught else 1.0)
	queue_redraw()


func _draw() -> void:
	var r := radius * (1.5 if caught else 1.0)  # Codex 12-17: 걸리는 순간을 크게
	InkPaint.stamp(self, InkPaint.BRUSH_RING, Vector2.ZERO, -_t * 2.4, Vector2.ONE * r * 2.3, Color(0.03, 0.05, 0.08, 0.45))
	InkPaint.stamp(self, InkPaint.BRUSH_RING, Vector2.ZERO, -_t * 2.4, Vector2.ONE * r * 2.0, color)
	InkPaint.stamp(self, InkPaint.BRUSH_RING, Vector2.ZERO, _t * 3.4, Vector2.ONE * r * 1.25, Color(color, color.a * 0.8))
	for i in 3:
		var a := _t * 2.0 + TAU * float(i) / 3.0
		InkPaint.stamp(self, InkPaint.WAVE, Vector2.from_angle(a) * r * 0.45, a + PI * 0.5, Vector2(r * 0.9, r * 0.28), Color(color, color.a * 0.7))
