class_name LandmarkLayer
extends Node2D
## 구역 표지 층 (ZoneLandmarkData): 흩뿌림 소품과 같은 높이(적·영웅 아래)에 구역마다 정한 큰 소품을 그린다.
## 구역이 바뀔 때만 다시 그린다 (ZoneLook.apply·Arena.apply_theme) — 표지 하나 = 그림 하나 + 그림자 하나.

var items: Array[ZoneLandmarkData] = []


func setup(list: Array[ZoneLandmarkData]) -> void:
	items = list.duplicate()
	queue_redraw()


func _draw() -> void:
	for l in items:
		if l == null or l.texture == null:
			continue
		var r := l.rect()
		if l.shadow > 0.0 and not PropShadow.draw(self, l.texture, r, l.shadow):
			InkPaint.stain(self, l.position + Vector2(0, -4), r.size.x * 0.42, Color(Ink.INK, 0.18 * l.shadow), 0.4)  # 먹 번짐 그림자 (12-20)
		draw_texture_rect(l.texture, r, false)
