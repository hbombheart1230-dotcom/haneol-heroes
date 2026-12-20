class_name GiantAuraGround
extends Node2D
## 거인 기운 바닥 조각 (GiantAuraData.ground): 발밑에 들쭉날쭉한 서리·그을림 조각이 번져 났다가 마른다.
## 바닥 자국 층(Feedback.decals, VfxGround 옆 — 바닥 다음·적과 영웅 앞에 그린다)에 붙어 영웅을 덮지 않는다. 그리기 호출 1.

var data: GiantAuraData
var strokes := AuraStrokes.new()
var level: float = 0.0


func _init() -> void:
	z_as_relative = false
	z_index = 0


## 적 둘레 타원에 조각 n개 (at = 적 전역 자리).
func spawn(at: Vector2, unit: float, n: int) -> void:
	for i in n:
		var ang := VfxRng.f() * TAU
		var r := sqrt(VfxRng.f()) * data.ground_spread * unit
		strokes.add(data.ground, at + Vector2(cos(ang) * r, sin(ang) * r * data.ground_squash), unit)  # 바닥 조각은 speed 0 = 제자리


func tick(delta: float) -> void:
	strokes.step(delta)
	queue_redraw()


func _draw() -> void:
	if strokes.items.is_empty() or level <= 0.0:
		return
	var b := InkBatch.new()
	strokes.blobs(b, level, data.ground_rough, data.ground_squash, to_local)
	b.flush(self)
