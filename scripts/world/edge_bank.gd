class_name EdgeBank
extends Node2D
## 전장 끝 둑 (EdgeBankData): 걷는 영역(다각형) 테두리를 따라 안쪽 발치 그림자 띠 + 풀숲 둑. 지도 위·소품 아래.
## 정지 그림이라 setup 때 한 번만 그린다 (InkBatch 한 번 = 그리기 호출 하나). 다시 그리기 없음.

var data: EdgeBankData
var outline: PackedVector2Array = PackedVector2Array()
var _batch := InkBatch.new()
## 발치 그림자: 먹 번짐 그림 한 장으로 모아 (단색 덩어리 대신, 12-20).
var _wash := InkBatch.new()


## d가 없거나 테두리가 없으면 비운다.
func setup(d: EdgeBankData, walk_area: PackedVector2Array) -> void:
	data = d
	outline = walk_area
	visible = d != null and walk_area.size() >= 3
	queue_redraw()


## 순수 계산 (시험용): 테두리 점들 [자리, 바깥 방향]. 다각형 돌림 방향과 상관없이 바깥을 가리킨다.
static func edge_points(poly: PackedVector2Array, spacing: float) -> Array:
	var out: Array = []
	if poly.size() < 3 or spacing <= 0.0:
		return out
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	var turn := 1.0 if area > 0.0 else -1.0  # 화면(y 아래)에서 시계 방향이면 area > 0, 바깥 = orthogonal()
	for i in poly.size():
		var a := poly[i]
		var b := poly[(i + 1) % poly.size()]
		var seg := b - a
		var n := int(seg.length() / spacing)
		var outward := seg.normalized().orthogonal() * turn
		for k in n:
			out.append([a + seg * ((k + 0.5) / n), outward])
	return out


func _draw() -> void:
	if data == null or not visible:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = data.seed
	var pts: Array = []
	for p in edge_points(outline, data.tuft_spacing):  # 건너뛰기·안팎 흩기 (같은 씨앗이라 늘 같은 모양)
		if rng.randf() < data.skip_chance:
			continue
		pts.append([(p[0] as Vector2) + (p[1] as Vector2) * rng.randf_range(-data.jitter, data.jitter), p[1]])
	for p in pts:  # 발치 그림자: 안쪽으로 납작한 먹 덩어리를 겹친다
		var at: Vector2 = p[0] - (p[1] as Vector2) * data.shadow_width * 0.35
		rng.randf()  # 예전 덩어리 씨앗 자리 (풀잎 모양이 그대로이게 같은 차례로 뽑는다)
		_wash.stamp(Transform2D.IDENTITY, InkPaint.stain_rect(at, data.shadow_width * 0.6, 0.55), data.shadow_color)  # 먹 번짐 (12-20)
	for row in 2:  # 뒤 줄(어둡고 길게) → 앞 줄(밝고 짧게)
		var col := data.back_color if row == 0 else data.front_color
		var len_mul := 1.0 if row == 0 else 0.62
		for p in pts:
			var out_dir: Vector2 = p[1]
			var base: Vector2 = p[0] + out_dir * data.outset + Vector2(rng.randf_range(-0.4, 0.4) * data.tuft_spacing, 0)
			for k in data.blades:
				var spread := (k - (data.blades - 1) * 0.5) * 0.28 + rng.randf_range(-0.12, 0.12)
				var ang := -PI * 0.5 + spread + out_dir.x * data.lean
				var h := rng.randf_range(data.blade_min, data.blade_max) * len_mul
				_batch.stroke(base, base + Vector2.from_angle(ang) * h, data.blade_width, col)
	_wash.flush(self, InkPaint.WASH)
	_batch.flush(self)
