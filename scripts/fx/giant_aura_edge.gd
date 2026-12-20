class_name GiantAuraEdge
extends Node2D
## 거인 기운 C 마지막 (GiantAuraData.c): 화면 가장자리에만 옅게 — 소다 화약 연기, 모용희 눈보라. 가운데(영웅·적)는 비운다.
## 화면 자리로 기억해 두고 그릴 때 카메라 역변환을 건다 (카메라가 움직여도 가장자리에 붙어 있다). 예고(21~22) 아래 z. 그리기 호출 1.

const Z := 18

var data: GiantAuraData
var strokes := AuraStrokes.new()
var level: float = 0.0


func _init() -> void:
	top_level = true
	z_as_relative = false
	z_index = Z


## 가장자리 한 곳에 획 n개 (화면 자리, 둘레 길이에 고르게).
func spawn(n: int) -> void:
	var vs := get_viewport_rect().size
	var short := minf(vs.x, vs.y)
	for i in n:
		var t := VfxRng.f() * 2.0 * (vs.x + vs.y)
		var depth := VfxRng.f() * VfxRng.f() * data.c_depth * short  # 가장자리 쪽에 몰림
		var at: Vector2
		if t < vs.x:
			at = Vector2(t, depth)
		elif t < vs.x + vs.y:
			at = Vector2(vs.x - depth, t - vs.x)
		elif t < 2.0 * vs.x + vs.y:
			at = Vector2(t - vs.x - vs.y, vs.y - depth)
		else:
			at = Vector2(depth, t - 2.0 * vs.x - vs.y)
		strokes.add(data.c, at, short)


func tick(delta: float) -> void:
	strokes.step(delta)
	queue_redraw()


func _draw() -> void:
	if strokes.items.is_empty() or level <= 0.0:
		return
	draw_set_transform_matrix(get_viewport().get_canvas_transform().affine_inverse())
	var b := BrushStrip.new()
	strokes.paint(b, level)
	b.flush(self, AuraStrokes.tex_of(data.c))
