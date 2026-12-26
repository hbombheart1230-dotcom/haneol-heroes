class_name StarTail
extends RefCounted
## 떠도는 별 그림 하나 (32): 꽂히는 별이 하늘로 솟을 때. 꼬리는 StarThread의 흰 붓빛.

const ART := preload("res://assets/vfx/brush_line.png")  # 머리가 굵고 끝이 가늘게 빠지는 한 획
const INK := Color(0.16, 0.07, 0.02, 0.75)


static func star(c: CanvasItem, art: Texture2D, at: Vector2, size: Vector2, color: Color) -> void:
	if art and color.a > 0.0:
		var rim := size * 1.16  # 얇은 먹 테: 금빛 바닥에서도 별 모양이 보이게
		c.draw_texture_rect(art, Rect2(at - rim * 0.5, rim), false, Color(INK, INK.a * color.a))
		c.draw_texture_rect(art, Rect2(at - size * 0.5, size), false, color)
