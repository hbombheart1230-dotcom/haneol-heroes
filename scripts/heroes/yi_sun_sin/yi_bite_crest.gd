class_name YiBiteCrest
extends Node2D
## 해룡참 완성의 문 자리 물마루 (YiBraidData.finish_crest): 이빨 앞마다 흰 물마루 하나가 짧게 터져 나가 마른다.
## 그림은 용 등의 물마루(몸 띠의 위쪽)만 잘라 쓴다 — 쪽빛 물 몸통이 없다. 그리기 1.

var braid: YiBraidData
var tex: Texture2D
var spots: Array[Transform2D] = []  ## 이빨 끝 자리 (x축 = 무는 쪽)
var size: float = 90.0  ## 물마루 너비(px)
var _t: float = 0.0


func _ready() -> void:
	z_index = 5  # 기술 그림 층
	StrokeReveal.attach(self)


func _process(delta: float) -> void:
	_t += delta
	if _t >= braid.crest_time:
		queue_free()
		return
	StrokeReveal.update(self, _t, braid.crest_time)
	if material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("reveal", 1.0)
	queue_redraw()


func _draw() -> void:
	var k := 1.0 - pow(1.0 - clampf(_t / braid.crest_time, 0.0, 1.0), 2.0)
	var ts := tex.get_size()
	for i in spots.size():
		var from := braid.crest_from + braid.crest_step * (i % 3)
		var src := Rect2(ts.x * from, 0.0, ts.x * braid.crest_span, ts.y * braid.crest_top)
		var s := Vector2(size, size * src.size.y / src.size.x) * lerpf(0.7, 1.15, k)
		var at := spots[i]
		draw_set_transform(at.origin + at.x * braid.crest_px * k, at.x.angle() + PI * 0.5, Vector2.ONE)
		draw_texture_rect_region(tex, Rect2(-s * 0.5, s), src)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
