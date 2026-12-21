class_name GiantAuraEdge
extends Node2D
## 거인 기운 C 마지막 (GiantAuraData.c): 화면 가장자리에만 — 소다 화약 연기, 모용희 눈발. 가운데(영웅·적)는 비운다.
## 화면 자리로 기억해 두고 그릴 때 카메라 역변환을 건다 (카메라가 움직여도 가장자리에 붙어 있다). 예고(21~22) 아래 z. 그리기 호출 1.

const Z := 18

var data: GiantAuraData
var strokes := AuraStrokes.new()
var level: float = 0.0


func _init() -> void:
	top_level = true
	z_as_relative = false
	z_index = Z


func _ready() -> void:
	material = AuraStrokes.material_of(data.c)


## 가장자리 자리에 획 n개 (화면 자리).
func spawn(n: int) -> void:
	var px := get_viewport_rect().size.x / AuraStrokes.REF_W
	for i in n:
		var slot := strokes.next_slot(data.c_slots)
		if slot:
			strokes.add(data.c, AuraStrokes.pick(slot) * px, slot.to * px, slot.bend, px)


func tick(delta: float) -> void:
	strokes.step(delta)
	queue_redraw()


func _draw() -> void:
	if strokes.items.is_empty() or level <= 0.0:
		return
	draw_set_transform_matrix(get_viewport().get_canvas_transform().affine_inverse())
	var b := BrushStrip.new()
	strokes.paint(b, level)
	b.flush(self, data.c.painted)
