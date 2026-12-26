class_name ScrollBloomFx
extends Node2D
## 짝패 '피어난 그림' (32, 메인 12-26): 닫힌 화폭의 먹이 걷히며 그 자리에 큰 매화 한 송이가 붓으로 그려진다. 물 먹인 붓을 눌러 찍듯 꽃잎 다섯이 번지고 (몰골, sa_bloom 셰이더), 결을 따라 갈라지며 터져 가둔 적을 훑는다.
## 꽃은 하나뿐이고 몸 아래 층. 적에게는 작은 꽃잎 둘만, 짧은 분홍 획은 대장·중장과 가까운 넷까지만 (적마다 꽃을 붙이지 않는다: 떼에서 도장이 빽빽했다).
## 새 그림 없음, 늘인 그림도 없음: 꽃잎 다섯이 그리기 한 번, 꽃술 한 번, 적 위의 획·꽃잎이 둘.

const BLOOM := preload("res://shaders/sa_bloom.gdshader")  ## FxWarmupLayer가 미리 데운다
const WASH_ON := 0.14  ## 꽃잎 하나가 번지는 초
const STEP := 0.025    ## 찍는 차례(ORDER)마다 늦게 열리는 초 (함께 열리면 기계 같다, 그래픽 검토 12-26)
const LOOSE := 0.018   ## 터질 때도 차례마다 이만큼 늦게 떨어진다 (끝나는 때는 같다, 맞는 때와 상관없다)
const OPEN := 0.24     ## 꽃잎이 터지기 시작하는 초
const BURST := 0.36
const SIZE := 0.7      ## 꽃의 반지름 (화폭 반경의 몫)
const FLY := 0.62      ## 꽃잎이 날아가는 길이 (꽃 반지름의 몫)
const PALE := Color(1.0, 0.83, 0.88)
const VEIN := Color(0.86, 0.25, 0.47)
const GOLD := Color(0.98, 0.78, 0.26)
const FLAT := Rect2(0.045, 0.32, 0.08, 0.1)  ## 붓 결 그림에서 고르게 흰 자리 (점·획)
## 꽃잎 다섯 [각, 길이, 휨, 너비]와 찍는 차례: 크기와 기울기가 저마다 다르다.
const PETALS: Array[Vector4] = [Vector4(-1.62, 1.0, 0.05, 1.0), Vector4(-0.24, 0.86, -0.09, 1.14), Vector4(0.84, 1.08, 0.07, 0.9), Vector4(2.29, 0.81, -0.05, 1.14), Vector4(3.4, 1.03, 0.1, 0.95)]
const ORDER: Array[int] = [0, 3, 1, 4, 2]
const ROWS := 9
const COLS := 6
const STROKES := 4     ## 획을 긋는 졸병 (가까운 차례)
const MARK := 0.2      ## 적 위의 획이 머무는 초

var r := 200.0
var _t := 0.0
var _turn := 0.0
var _marks: Array[Dictionary] = []  ## {ref 적, at, late, cut 획을 긋나, dir, size, bits 꽃잎마다 [각, 거리]}
var _low: Node2D
var _core: Node2D
var _bits: Node2D
var _far := PackedFloat32Array()  ## 꽃잎마다 뻗을 수 있는 길이 (맞는 끝 340에서 함께 끝난다)
var _struck: Callable  ## (적) -> 맞았나


## late(적) = 그 적이 맞는 때 (꽃이 그려지기 시작하고부터의 초). home = 기술을 낸 영웅 자리, struck(적) = 그 타가 들어가나 (안 들어가면 획도 없다).
static func start(ctx: SkillContext, center: Vector2, canvas_r: float, foes: Array[Enemy], late: Callable, home: Vector2, struck: Callable) -> ScrollBloomFx:
	if ctx == null or not is_instance_valid(ctx.fx):
		return null
	var n := ScrollBloomFx.new()
	n.r = canvas_r * SIZE
	n.z_index = 6  # 획과 작은 꽃잎은 적 위 (꽃은 _low, 몸 아래)
	n._turn = VfxRng.range_f(-0.2, 0.2)
	n._struck = struck
	for p in PETALS:
		n._far.append(far_of(center, home, p.x + n._turn, n.r * 1.8))
	var near: Array[Enemy] = foes.duplicate()
	near.sort_custom(func(a: Enemy, b: Enemy) -> bool: return a.global_position.distance_squared_to(center) < b.global_position.distance_squared_to(center))
	var left := STROKES
	for en in near:
		var big := StrongestFoe.rank(en) >= 2
		if not big:
			left -= 1
		var away := en.global_position - center
		var dir := away.normalized() if away.length_squared() > 1.0 else Vector2.UP
		n._marks.append({"ref": weakref(en), "at": away, "late": float(late.call(en)), "cut": big or left >= 0, "dir": dir.rotated(VfxRng.range_f(-0.35, 0.35)),
			"size": 104.0 if big else VfxRng.range_f(54.0, 72.0),
			"bits": [[VfxRng.range_f(-0.7, -0.2), VfxRng.range_f(0.6, 1.0)], [VfxRng.range_f(0.2, 0.7), VfxRng.range_f(0.6, 1.0)]]})
	ctx.add_to_world(n, center)
	n._low = Node2D.new()
	n.add_child(n._low)
	SaBrushBatch.under(n._low)
	SaBrushBatch.above_pools(n)
	n._low.draw.connect(n._paint)
	var mat := ShaderMaterial.new()
	mat.shader = BLOOM
	mat.set_shader_parameter("noise_tex", InkNoise.texture())
	n._low.material = mat
	n._core = Node2D.new()  # 꽃술은 꽃잎 바로 위
	n._low.add_child(n._core)
	n._core.draw.connect(n._paint_core)
	n._bits = Node2D.new()
	n.add_child(n._bits)
	n._bits.draw.connect(n._paint_bits)
	return n


func life() -> float:
	var last := OPEN + BURST
	for m in _marks:
		last = maxf(last, float(m["late"]) + MARK + 0.15)
	return last


func _process(delta: float) -> void:
	_t += delta
	for m in _marks:  # 맞는 순간까지는 적을 따라간다
		var en := (m["ref"] as WeakRef).get_ref() as Enemy
		if en and _t <= float(m["late"]):
			m["at"] = en.global_position - global_position
			if not _struck.call(en):  # 그새 화면 밖으로 나갔거나 영웅이 쓰러졌다
				m["cut"] = false
				m["bits"] = []
	if _t >= life():
		queue_free()
	_low.queue_redraw()
	_core.queue_redraw()
	_bits.queue_redraw()
	queue_redraw()


## 꽃잎 하나의 자리: s = 밑동 0 → 끝 1, w = 옆 -1 → 1. 밑동은 좁고 끝은 둥글며, 휜 만큼 끝이 기운다. 순수 계산.
static func petal_at(big: float, p: Vector4, s: float, w: float) -> Vector2:
	var half := 0.435 * big * p.w * pow(maxf(sin(pow(s, 1.35) * PI * 0.76 + 0.1), 0.0), 0.8)
	return Vector2((0.05 + 0.95 * s * (1.0 - 0.22 * w * w + p.z * 1.3 * w)) * big * p.y, w * half + p.z * big * s * s).rotated(p.x)


## 꽃잎이 way 쪽으로 뻗고 날아갈 수 있는 길이: 끌어 펼친 화폭에서도 home에서 340 안 (넓은 옆과 도는 몫까지). 순수 계산.
static func far_of(center: Vector2, home: Vector2, way: float, want: float) -> float:
	var k := 1.0
	for turn: float in [-0.45, 0.0, 0.3, 0.75]:
		k = minf(k, CanvasForms.room(center, home, Vector2.from_angle(way + turn), want))
	return want * k


func gone() -> float:
	return clampf((_t - OPEN) / BURST, 0.0, 1.0)


func _paint() -> void:
	var off := gone()
	if off >= 1.0:
		return
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for turn in ORDER.size():
		var i := ORDER[turn]
		off = clampf((_t - OPEN - turn * LOOSE) / (BURST - turn * LOOSE), 0.0, 1.0)
		var out := 1.0 - (1.0 - off) * (1.0 - off)
		var p := PETALS[i]
		p.x += _turn
		var big := r * minf(1.0, _far[i] / (r * p.y * 1.1))
		var fly := Vector2.from_angle(p.x) * clampf(_far[i] - big * p.y * 1.1, 0.0, r * FLY) * out
		p.x += 0.3 * out  # 돌며 날아간다
		var c := Color((i + 1) / 8.0, clampf((_t - turn * STEP) / WASH_ON, 0.0, 1.0), off)
		var base := pts.size()
		for y in ROWS + 1:
			for x in COLS + 1:
				var uv := Vector2(float(y) / ROWS, float(x) / COLS)
				pts.append(petal_at(big, p, uv.x, (uv.y * 2.0 - 1.0) * (1.0 - 0.25 * out)) + fly)
				uvs.append(uv)
				cols.append(c)
				if y < ROWS and x < COLS:
					var q := base + y * (COLS + 1) + x
					idx.append_array([q, q + 1, q + COLS + 1, q + 1, q + COLS + 2, q + COLS + 1])
	RenderingServer.canvas_item_add_triangle_array(_low.get_canvas_item(), idx, pts, cols, uvs)


## 꽃술: 가는 먹 획 열하나와 그 끝에 톡 찍은 금빛 꽃가루, 한가운데의 먹 점 다섯.
func _paint_core() -> void:
	var off := gone()
	var k := clampf((_t - 0.12) / 0.08, 0.0, 1.0)
	var a := 1.0 - minf(off / 0.7, 1.0)
	if k <= 0.0 or a <= 0.0:
		return
	var b := SaBrushBatch.new()
	var ink := Color(SaBrushBatch.INK, a)
	for i in 11:
		var way := TAU * i / 11.0 + 0.25 * sin(i * 5.0) + _turn
		var far := r * (0.3 + 0.075 * sin(i * 3.3)) * k * (1.0 + 0.6 * off)
		var tip := Vector2.from_angle(way + 0.2 * sin(i * 2.1)) * far
		b.ribbon(PackedVector2Array([tip, Vector2.from_angle(way + 0.12 * sin(i * 2.1)) * far * 0.6, Vector2.from_angle(way) * far * 0.25]), r * 0.046, Color(ink, 0.9 * a))
		_dab(b, tip, way + 0.9 * sin(i * 4.1), r * (0.0145 + 0.0045 * sin(i * 2.7)), Color(GOLD, a), i)
	for i in 5:
		_dot(b, Vector2.from_angle(TAU * i / 5.0 + 0.5 + _turn) * r * 0.09, r * 0.022, Color(ink, a * k), i)
	b.flush(_core, SaBrushBatch.STREAK)


## 붓끝으로 찍은 점 (조금 고르지 않은 둥근 점).
static func _dot(b: SaBrushBatch, at: Vector2, size: float, c: Color, i: int) -> void:
	var base := b.pts.size()
	for j in 12:
		b.pts.append(at + Vector2.from_angle(TAU * j / 12.0) * size * (1.0 + 0.1 * sin(TAU * j / 6.0 + i * 1.7)))
		b.uvs.append(FLAT.get_center())
		b.cols.append(c)
		if j > 1:
			b.idx.append_array([base, base + j - 1, base + j])


## 붓 끝으로 톡 찍은 꽃가루: way 쪽은 뾰족하고 반대쪽은 눌린, 테 없는 고르지 않은 점.
static func _dab(b: SaBrushBatch, at: Vector2, way: float, size: float, c: Color, i: int) -> void:
	var base := b.pts.size()
	for j in 14:
		var u := TAU * j / 14.0
		var long := size * (1.0 + 0.95 * pow(maxf(cos(u), 0.0), 5.0) + 0.16 * sin(u * 3.0 + i * 2.3) + 0.1 * sin(u * 5.0 + i))
		b.pts.append(at + Vector2(cos(u) * long, sin(u) * long * 0.74).rotated(way))
		b.uvs.append(FLAT.get_center())
		b.cols.append(c)
		if j > 1:
			b.idx.append_array([base, base + j - 1, base + j])


## 적 위: 꽃잎이 훑고 간 짧은 분홍 획 (대장·중장과 가까운 넷).
func _draw() -> void:
	var b := SaBrushBatch.new()
	for m in _marks:
		var age := _t - float(m["late"])
		if not m["cut"] or age <= 0.0 or age >= MARK:
			continue
		var k := age / MARK
		var go: Vector2 = (m["dir"] as Vector2) * float(m["size"])
		var at: Vector2 = (m["at"] as Vector2) + Vector2(0.0, -26.0)
		var way := SaBrushBatch.arc(at - go * 0.6, at + go * 0.6, 0.14, 7)
		var from := clampf(k * 1.6 - 0.7, 0.0, 0.9)
		var to := minf(k * 4.0, 1.0)
		_slash(b, way, float(m["size"]) * 0.15, Color(VEIN, 1.0 - k * k), from, to)
		_slash(b, way, float(m["size"]) * 0.06, Color(PALE, 1.0 - k * k), from, to)
	b.flush(self, SaBrushBatch.STREAK)


## 두 끝이 뾰족한 획 (가운데가 가장 굵다).
static func _slash(b: SaBrushBatch, way: PackedVector2Array, wide: float, c: Color, from: float, to: float) -> void:
	var base := b.pts.size()
	for i in 9:
		var u := i / 8.0
		var at := SaBrushBatch.along(way, lerpf(from, to, u))
		var side := (SaBrushBatch.along(way, lerpf(from, to, minf(u + 0.06, 1.0))) - SaBrushBatch.along(way, lerpf(from, to, maxf(u - 0.06, 0.0)))).orthogonal().normalized()
		for w: float in [-0.5, 0.5]:
			b.pts.append(at + side * wide * w * pow(maxf(sin(u * PI), 0.0), 0.8))
			b.uvs.append(FLAT.get_center() + FLAT.size * Vector2(w, 0.0))
			b.cols.append(c)
		if i > 0:
			var j := base + i * 2
			b.idx.append_array([j - 2, j - 1, j, j - 1, j + 1, j])


func _paint_bits() -> void:
	var b := SaBrushBatch.new()
	for m in _marks:
		var k := (_t - float(m["late"])) / (MARK + 0.15)
		if k <= 0.0 or k >= 1.0:
			continue
		for q: Array in m["bits"]:
			var go: Vector2 = (m["dir"] as Vector2).rotated(q[0])
			b.piece((m["at"] as Vector2) + Vector2(0.0, -26.0) + go * float(m["size"]) * (0.2 + float(q[1]) * (1.0 - (1.0 - k) * (1.0 - k))),
				Vector2(30.0, 21.0), go.angle() + k * 3.0, Color(SaPlumBrush.PINK, 1.0 - k * k))
	b.flush(_bits, SaPlumBrush.PETAL)
