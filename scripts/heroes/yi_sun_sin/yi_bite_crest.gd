class_name YiBiteCrest
extends Node2D
## 해룡참 완성의 문 자리 물마루 (YiBraidData.finish_crest): 이빨 앞마다 흰 물마루 하나가 짧게 터져 나가 마른다.
## 그림은 용 등의 물마루(몸 띠의 위쪽)만 잘라 쓴다 — 쪽빛 물 몸통이 없다. 그리기 1.

const COLS := 8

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


## 초승달로 휜 띠: 양 끝과 아래(물 몸통 쪽)는 옅어져 잘린 자리가 안 보인다.
func _draw() -> void:
	var k := 1.0 - pow(1.0 - clampf(_t / braid.crest_time, 0.0, 1.0), 2.0)
	var ts := tex.get_size()
	var wide := size * lerpf(0.7, 1.15, k)
	var tall := wide * ts.y * braid.crest_top / (ts.x * braid.crest_span)
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for i in spots.size():
		var out := spots[i].x
		var along := out.orthogonal()
		var from := braid.crest_from + braid.crest_step * (i % 3)
		for c in COLS + 1:
			var x := float(c) / COLS * 2.0 - 1.0
			var at := spots[i].origin + out * (braid.crest_px * k - wide * braid.crest_bend * x * x) - along * wide * 0.5 * x
			var side := 1.0 - x * x
			for r in 3:
				pts.append(at + out * tall * (0.5 - r * 0.5))
				uvs.append(Vector2(from + braid.crest_span * (x + 1.0) * 0.5, braid.crest_top * r * 0.5))
				cols.append(Color(1, 1, 1, 0.0 if r == 2 else side))
			if c > 0:
				var a := pts.size() - 6
				idx.append_array([a, a + 1, a + 3, a + 1, a + 4, a + 3, a + 1, a + 2, a + 4, a + 2, a + 5, a + 4])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), tex.get_rid())
