class_name EdgeBank
extends Node2D
## 전장 끝 둑 (EdgeBankData): 걷는 영역(다각형) 테두리를 따라 안쪽 발치 그림자 띠 + 풀숲 둑. 지도 위·소품 아래.
## 정지 그림이라 setup 때 한 번만 그린다 (InkBatch 한 번 = 그리기 호출 하나). 다시 그리기 없음.

var data: EdgeBankData
var outline: PackedVector2Array = PackedVector2Array()
var _batch := InkBatch.new()
## 발치 그림자: 먹 번짐 그림 한 장으로 모아 (단색 덩어리 대신, 12-20).
var _wash := InkBatch.new()


## 무더기의 짙기 (순수, 시험용): 테두리를 따라 at px 간 자리에서 0 = 빈 데 · 1 = 한가운데.
static func clump_at(at: float, d: EdgeBankData) -> float:
	var s := at / d.clump_px + d.seed * 7.31
	var w := 0.5 + 0.3 * sin(s * TAU) + 0.2 * sin(s * TAU * 2.37 + 1.7)  # 두 물결이 엇갈려 크기가 저마다 다르다
	return clampf((w - d.clump_gap) / maxf(1.0 - d.clump_gap, 0.01), 0.0, 1.0)


## 포기가 설 몫 (순수, 시험용): 무더기 × 꺾이는 데서 멀리 × 세로 테두리는 성기게.
static func keep_at(clump: float, corner: float, out_dir: Vector2, d: EdgeBankData) -> float:
	return sqrt(clump) * lerpf(0.15, 1.0, smoothstep(0.0, d.corner_px, corner)) * (1.0 - d.side_thin * absf(out_dir.x)) * (1.0 - d.skip_chance)


## 무더기로 난 풀 (37): 그림자 띠는 고르게 다 깔고, 풀만 몰리고 비고 흩어진다. 그리기 호출은 예전과 같이 둘.
func _draw_clumps(rng: RandomNumberGenerator) -> void:
	var tufts: Array = []  # [자리, 바깥, 키 배]
	var gone := 0.0
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		var long := a.distance_to(b)
		for p in edge_points_of(a, b, data.tuft_spacing, turn_of(outline)):
			var at: Vector2 = p[0]
			var out_dir: Vector2 = p[1]
			_wash.stamp(Transform2D.IDENTITY, InkPaint.stain_rect(at - out_dir * data.shadow_width * 0.35, data.shadow_width * 0.6, 0.55), data.shadow_color)
			var along := a.distance_to(at)
			var corner := minf(along, long - along)
			var clump := clump_at(gone + along, data)
			if rng.randf() >= keep_at(clump, corner, out_dir, data):
				continue
			var loose := data.jitter * (1.0 + 1.6 * (1.0 - smoothstep(0.0, data.corner_px, corner)) + 1.2 * absf(out_dir.x))
			tufts.append([at + out_dir * (data.outset + rng.randf_range(-loose, loose)) + Vector2(rng.randf_range(-0.6, 0.6) * data.tuft_spacing, 0.0),
				out_dir, lerpf(0.45, 1.1, clump) * rng.randf_range(0.7, 1.15)])
		gone += long
	tufts.sort_custom(func(x: Array, y: Array) -> bool: return x[0].y < y[0].y)  # 앞(아래) 포기가 뒤 포기를 가린다
	for t in tufts:
		for k in data.blades * 2:
			var back := k < data.blades
			var ang := -PI * 0.5 + ((k % data.blades) - (data.blades - 1) * 0.5) * 0.3 + rng.randf_range(-0.2, 0.2) + (t[1] as Vector2).x * data.lean
			var h := rng.randf_range(data.blade_min, data.blade_max) * float(t[2]) * (1.0 if back else 0.62)
			var root := (t[0] as Vector2) + Vector2(rng.randf_range(-6.0, 6.0), 0.0)
			_batch.stroke(root, root + Vector2.from_angle(ang) * h, data.blade_width, data.back_color if back else data.front_color)
	_wash.flush(self, InkPaint.WASH)
	_batch.flush(self)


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
	var turn := turn_of(poly)
	for i in poly.size():
		out.append_array(edge_points_of(poly[i], poly[(i + 1) % poly.size()], spacing, turn))
	return out


## 다각형이 도는 쪽: 화면(y 아래)에서 시계 방향이면 1 (바깥 = orthogonal()), 반대면 −1.
static func turn_of(poly: PackedVector2Array) -> float:
	var area := 0.0
	for i in poly.size():
		area += poly[i].cross(poly[(i + 1) % poly.size()])
	return 1.0 if area > 0.0 else -1.0


## 변 하나의 점들 [자리, 바깥 방향].
static func edge_points_of(a: Vector2, b: Vector2, spacing: float, turn: float) -> Array:
	var out: Array = []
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
	if data.clump_px > 0.0:
		_draw_clumps(rng)
		return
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
