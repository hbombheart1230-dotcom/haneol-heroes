class_name HitImpactLayer
extends Node2D
## 무기가 닿는 자리의 한 타 충격 그림 (HitImpactData): 밝은 심(빛 번짐은 어두운 바닥에서 읽히는 만큼만) → 먹 외곽선을
## 두른 붓 줄기·먹 튐이 주. 3타·큰 기술은 영웅마다 다른 줄기 (물보라·번개와 흙·금빛 획·먹과 꽃잎, HeroData.impact_style).
## 닿기 직전 칼끝의 작은 흰 불꽃(spark)도 여기서. 고정 크기 고리 버퍼를 돌려 쓴다 (타격마다·프레임마다 할당 없음).

enum Style { INK, WATER, THUNDER, GOLD, PETAL }
const BOLT_PTS := 6  ## 번개 줄기 점 수 (마디 다섯)
const SPARK := 0  ## _step 값: 칼끝 불꽃 (충격이 아님)
const GLOW_SEGMENTS := 64  ## 빛 번짐 원은 크므로 draw_circle과 같은 64각 (둘레 선이 달라 보이지 않게)

var data: HitImpactData
var _pos := PackedVector2Array()
var _dir := PackedVector2Array()
var _t := PackedFloat32Array()
var _step := PackedInt32Array()
var _style := PackedInt32Array()
var _color := PackedColorArray()
var _seed := PackedFloat32Array()
var _bp := PackedVector2Array()  # 번개 마디 점 (돌려 씀)
var _quad := PackedVector2Array([Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO])
var _next: int = 0
var _active: int = 0
var _glow: Node2D
var _lite := false  ## 지금 그리는 충격이 붐빌 때의 간단한 모양인가 (_draw_one이 정한다)


func _init(p_data: HitImpactData = null) -> void:
	data = p_data if p_data else HitImpactData.new()
	var n := maxi(data.max_active, 1)
	_pos.resize(n)
	_dir.resize(n)
	_t.resize(n)
	_seed.resize(n)
	_step.resize(n)
	_style.resize(n)
	_color.resize(n)
	for i in n:
		_t[i] = -1.0
	_bp.resize(BOLT_PTS)
	z_as_relative = false
	z_index = data.draw_z  # 검기(영웅 쪽) 위에 그린다
	_glow = Node2D.new()  # 심의 빛 번짐만 더하기 섞기로 (줄기·먹은 보통 섞기)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glow.material = m
	_glow.draw.connect(_draw_glow)
	add_child(_glow)


## 충격 하나 (dir = 맞은 쪽으로 밀리는 방향, step = 1~3타, style = 3타·큰 기술 줄기 모양).
func add(pos: Vector2, dir: Vector2, step: int, color: Color, style: int = Style.INK) -> void:
	_put(pos, dir, clampi(step, 1, 3), color, style)


## 닿기 직전 칼끝의 작은 흰 불꽃.
func add_spark(pos: Vector2) -> void:
	_put(pos, Vector2.RIGHT, SPARK, Color.WHITE, Style.INK)


func _put(pos: Vector2, dir: Vector2, step: int, color: Color, style: int) -> void:
	var i := _next
	_next = (_next + 1) % _t.size()
	if _t[i] < 0.0:
		_active += 1
	_pos[i] = pos
	_dir[i] = dir.normalized() if dir.length_squared() > 0.0001 else Vector2.RIGHT
	_t[i] = 0.0
	_step[i] = step
	_style[i] = style
	_color[i] = color
	_seed[i] = VfxRng.f() * TAU
	queue_redraw()
	_glow.queue_redraw()


func active_count() -> int:
	return _active


## 가장 최근 crowd_full개만 온전히, 한 번에 그 이상 떠 있으면 더 오래된 것은 간단히 (맞은 적이 많아도 호출이 늘지 않게).
func _is_crowded(i: int) -> bool:
	if _active <= data.crowd_full or _step[i] == SPARK:
		return false
	var n := _t.size()
	return (_next - 1 - i + n) % n >= data.crowd_full


func _life(i: int) -> float:
	return data.spark_time if _step[i] == SPARK else data.duration


func _process(delta: float) -> void:
	if _active <= 0:
		return
	for i in _t.size():
		if _t[i] < 0.0:
			continue
		_t[i] += delta
		if _t[i] >= _life(i):
			_t[i] = -1.0
			_active -= 1
	queue_redraw()
	_glow.queue_redraw()


## 모든 충격을 겹별로 모아 겹마다 한 번에 그린다 (InkBatch, 모양·색 그대로): 번짐 → 붓 획(먹 테·색) → 물결 획 →
## 단색 도형(번개 줄기·방울·별·튐) → 고리 → 심. 충격 사이 겹침만 달라진다 (한 충격 안에서도 도형은 모든 획 위에 온다).
## 맞은 자리마다 수십 번이던 그리기 호출 (2026-11-26 광개토 벼락 끊김, 2026-12-02 순신 4단계 기술 +110~200호출).
var _wash := InkBatch.new()
var _streak := InkBatch.new()
var _wave := InkBatch.new()
var _b := InkBatch.new()
var _ring := InkBatch.new()
var _core := InkBatch.new()
var _glow_b := InkBatch.new()


func _draw() -> void:
	for i in _t.size():
		if _t[i] >= 0.0:
			if _step[i] == SPARK:
				_draw_spark(i)
			else:
				_draw_one(i)
	_wash.flush(self, InkPaint.WASH)
	_streak.flush(self, InkPaint.STREAK)
	_wave.flush(self, InkPaint.WAVE)
	_b.flush(self)
	_ring.flush(self, InkPaint.RING)
	_core.flush(self)


## 빛 번짐 (더하기): 심 둘레 옅은 빛, 앞 core_share 동안만.
func _draw_glow() -> void:
	for i in _t.size():
		if _t[i] < 0.0 or _step[i] == SPARK:
			continue
		var k := clampf(_t[i] / maxf(data.duration * data.core_share, 0.001), 0.0, 1.0)
		if k < 1.0 and not _is_crowded(i):  # 붐비면 빛 번짐 없이 (흰 원이 겹쳐 적 떼를 덮지 않게)
			var r := HitImpactData.at_f(data.core_radius, _step[i], 24.0) * data.glow_mult
			_glow_b.circle(_pos[i], r * (0.7 + 0.3 * k), Color(_color[i].lightened(0.5), data.glow_alpha * (1.0 - k)), GLOW_SEGMENTS)
	_glow_b.flush(_glow)


func _draw_spark(i: int) -> void:
	var k := clampf(_t[i] / maxf(data.spark_time, 0.001), 0.0, 1.0)
	var r := data.spark_size * (1.0 - 0.5 * k)
	var c := Color(1, 1, 1, 1.0 - k)
	_b.line(_pos[i] + Vector2(-r, 0), _pos[i] + Vector2(r, 0), 2.0, c)
	_b.line(_pos[i] + Vector2(0, -r), _pos[i] + Vector2(0, r), 2.0, c)
	_b.circle(_pos[i], r * 0.3, c)


func _draw_one(i: int) -> void:
	var k := clampf(_t[i] / maxf(data.duration, 0.001), 0.0, 1.0)
	var s := _step[i]
	var p := _pos[i]
	var d := _dir[i]
	var core := HitImpactData.at_f(data.core_radius, s, 24.0)
	var style := _style[i]  # 영웅별 모양은 1·2타부터 (3타는 같은 모양이 더 굵고 크다)
	var n := HitImpactData.at_i(data.streak_count, s, 5)
	_lite = _is_crowded(i)  # 한 번에 많이 맞을 때 오래된 충격은 간단히 (그리기 호출 급증 상한, 2026-12-02)
	var lite_k := data.crowd_scale if _lite else 1.0  # 붐비면 줄기도 작게
	if _lite:
		n = mini(n, data.crowd_streaks)
	if style == Style.THUNDER:  # 번개는 이어진 줄기 한두 가닥 (3타 셋)
		n = mini(n, 3 if s >= 3 else 2)
	var length := HitImpactData.at_f(data.streak_length, s, 40.0) * (0.55 + 0.45 * sqrt(k)) * lite_k
	var w := data.streak_width * (1.0 - k) * (1.3 if style == Style.GOLD else 1.0) * lite_k
	var spread := deg_to_rad(data.streak_spread_deg)
	var fade := 1.0 - k
	var col := _stroke_color(style, _color[i])
	var ink := Color(data.ink_color, data.ink_color.a * fade)
	for j in n:
		var a := -spread * 0.5 + spread * (j + 0.5 + 0.3 * sin(_seed[i] + j * 1.7)) / n
		var v := d.rotated(a)
		var from := p + v * core * (0.4 if s < 3 else 0.7)  # 3타는 뿌리를 벌려 겹쳐 뭉치지 않게
		var to := p + v * (core * 0.4 + length * (0.8 + 0.2 * cos(_seed[i] * 2.0 + j)))
		var thick := w * (data.brush_thick_heavy if s >= 3 else data.brush_thick_mult)
		match style:
			Style.THUNDER:  # 번개: 끊기지 않고 이어지는 지그재그 줄기, 3타는 곁가지 하나
				_draw_bolt(from, to, v, length, thick, col, ink, fade, j, s >= 3)
			Style.WATER:  # 물결: 획 전체가 S자로 굽이치고 끝에 물마루·물방울 (획마다 뒤집어 섞는다)
				_brush(from, to, thick * 2.6, col, ink, fade, InkPaint.WAVE, j % 2 == 1)
				_draw_drop_at(to + v * w * 1.5, w * 0.5, fade, data.water_drop_color)
			Style.PETAL:  # 붓: 뿌리에 먹 번짐 + 획 + 삐침
				_wash.stamp(Transform2D.IDENTITY, _around(from, thick * 0.9), Color(data.ink_color, 0.35 * fade))
				_brush(from, to, thick, col, ink, fade)
				var fp := from.lerp(to, 0.8)
				_brush(fp, fp + v.rotated(0.65 * (1.0 if j % 2 == 0 else -1.0)) * length * 0.2, thick * 0.5, col, ink, fade)
			Style.GOLD:  # 금빛 획 + 끝의 작은 별빛
				_brush(from, to, thick, col, ink, fade)
				_draw_star(to, w * 1.4 + 3.0, Color(data.thunder_color, fade))
			_:
				_brush(from, to, thick, col, ink, fade)
		if s >= 3:
			_draw_bits(style, to, v, w, fade, j)
	if not _lite:
		_draw_drops(i, p, d, w, fade, col)
	# 고리 (먹 + 영웅색)와 밝은 심
	var ring_r := core * (1.0 + (data.ring_mult - 1.0) * k)
	if not _lite:
		_ring.stamp(Transform2D.IDENTITY, _around(p, ring_r + 1.0), Color(data.ink_color, 0.5 * fade))  # 붓 고리: 먹 테 위에 영웅색
		_ring.stamp(Transform2D.IDENTITY, _around(p, ring_r), Color(col, 0.75 * fade))
	var ck := clampf(k / maxf(data.core_share, 0.001), 0.0, 1.0)
	if ck < 1.0:
		_core.circle(p, core * (1.0 - 0.6 * ck) * lite_k, Color(data.core_color.lerp(_color[i], data.core_tint), 1.0 - ck))


static func _around(center: Vector2, radius: float) -> Rect2:
	return Rect2(center - Vector2(radius, radius), Vector2(radius, radius) * 2.0)


## 붓 획 하나: 먹 테(조금 더 굵게) 위에 영웅색 획. 시작(맞은 자리 쪽)이 굵고 끝이 갈필로 가늘게 빠진다.
func _brush(from: Vector2, to: Vector2, thick: float, col: Color, ink: Color, fade: float,
		tex: Texture2D = InkPaint.STREAK, flip: bool = false) -> void:
	var len := from.distance_to(to)
	if len < 1.0 or thick < 0.5:
		return
	var ob := data.outline * 2.0
	var into := _wave if tex == InkPaint.WAVE else _streak
	var xf := Transform2D((to - from).angle(), from)
	var sg := -1.0 if flip else 1.0
	if not _lite:  # 먹 테는 붐비면 생략
		into.stamp(xf, Rect2(-ob * 0.5, -(thick + ob) * 0.5 * sg, len + ob, (thick + ob) * sg), ink)
	into.stamp(xf, Rect2(0.0, -thick * 0.5 * sg, len, thick * sg), Color(col, minf(fade * 1.5, 1.0)))


## 번개 줄기: from→to를 옆으로 어긋난 마디 다섯으로 이어 꺾고, 끝으로 갈수록 가늘다. 금빛 겉에 흰노랑 심, 얇은 먹 테.
func _draw_bolt(from: Vector2, to: Vector2, v: Vector2, length: float, thick: float, col: Color, ink: Color,
		fade: float, j: int, branch: bool) -> void:
	var o := v.orthogonal() * length * 0.06
	var sg := 1.0 if j % 2 == 0 else -1.0
	for q in BOLT_PTS:
		var t := float(q) / (BOLT_PTS - 1)
		var side := 0.0 if q == 0 or q == BOLT_PTS - 1 else (1.0 if q % 2 == 1 else -1.0) * sg
		_bp[q] = from.lerp(to, t) + o * side
	_ribbon(thick * 0.38 + data.outline, ink)
	_ribbon(thick * 0.38, Color(data.gold_color, minf(fade * 1.5, 1.0)))
	_ribbon(thick * 0.16, Color(col, minf(fade * 1.5, 1.0)))
	if branch:
		var b0 := _bp[2]
		var b1 := b0 + v.rotated(0.8 * sg) * length * 0.3
		_bp[0] = b0
		_bp[1] = b0.lerp(b1, 0.5) + v.orthogonal() * length * 0.04
		_bp[2] = b1
		_ribbon(thick * 0.3 + data.outline * 0.6, ink, 3)
		_ribbon(thick * 0.3, Color(data.gold_color, minf(fade * 1.5, 1.0)), 3)


## _bp의 앞 count개 점을 이은 줄기: 마디마다 끝으로 갈수록 가는 사각형 + 이음 원 (오목 다각형을 쓰지 않아 꺾여도 안 깨진다).
func _ribbon(half: float, color: Color, count: int = BOLT_PTS) -> void:
	for q in count - 1:
		var h0 := half * (1.0 - float(q) / (count - 1)) + 0.4
		var h1 := half * (1.0 - float(q + 1) / (count - 1)) + 0.4
		var nrm := (_bp[q + 1] - _bp[q]).normalized().orthogonal()
		_quad[0] = _bp[q] + nrm * h0
		_quad[1] = _bp[q + 1] + nrm * h1
		_quad[2] = _bp[q + 1] - nrm * h1
		_quad[3] = _bp[q] - nrm * h0
		_b.quad(_quad, color)
		_b.circle(_bp[q + 1], h1, color)


func _draw_drop_at(at: Vector2, r: float, fade: float, c: Color) -> void:
	if r < 0.4:
		return
	_b.circle(at, r + data.outline * 0.5, Color(data.ink_color, data.ink_color.a * fade))
	_b.circle(at, r, Color(c, fade))


## 네 갈래 별 (세종 견본).
func _draw_star(at: Vector2, r: float, c: Color) -> void:
	_b.line(at + Vector2(-r, 0), at + Vector2(r, 0), 1.5, c)
	_b.line(at + Vector2(0, -r), at + Vector2(0, r), 1.5, c)
	_b.circle(at, r * 0.25, c)


## 맞은 방향으로 튀는 같은 색 작은 방울 (타마다 drop_count개, 씨앗으로 흩는다).
func _draw_drops(i: int, p: Vector2, d: Vector2, w: float, fade: float, col: Color) -> void:
	var n := HitImpactData.at_i(data.drop_count, _step[i], 3)
	var reach := HitImpactData.at_f(data.streak_length, _step[i], 40.0) * data.drop_reach
	for j in n:
		var a := sin(_seed[i] * 2.3 + j * 2.1) * deg_to_rad(data.streak_spread_deg) * 0.5
		var at := p + d.rotated(a) * reach * (0.55 + 0.45 * fmod(absf(sin(_seed[i] + j * 3.1)) * 1.7, 1.0)) * (0.6 + 0.4 * sqrt(clampf(_t[i] / data.duration, 0.0, 1.0)))
		var r := maxf(w * data.drop_size * (0.6 + 0.4 * absf(cos(_seed[i] + j))), 0.0)
		if r < 0.4:
			continue
		_b.circle(at, r + data.outline * 0.5, Color(data.ink_color, data.ink_color.a * fade))
		_b.circle(at, r, Color(col, fade))


## 줄기 색: 물결·물보라는 밝은 물빛, 금빛 획은 금색, 먹·꽃잎은 먹, 번개는 흰노랑, 그 밖은 영웅색을 밝게.
func _stroke_color(style: int, hero: Color) -> Color:
	match style:
		Style.WATER:
			return data.water_color
		Style.GOLD:
			return data.gold_color
		Style.PETAL:
			return data.petal_stroke_color
		Style.THUNDER:
			return data.thunder_color
	return hero.lightened(data.color_lighten)


## 줄기 끝 장식: 물방울·흙덩이·꽃잎 (3타·큰 기술만).
func _draw_bits(style: int, at: Vector2, v: Vector2, w: float, fade: float, j: int) -> void:
	match style:
		Style.WATER:
			_b.circle(at + v * w * 1.2, w * 0.55, Color(data.water_drop_color, fade))
		Style.THUNDER:
			if j % 2 == 0:
				_b.circle(at + v * w, w * 0.6, Color(data.earth_color, fade))  # 흙덩이
		Style.PETAL:
			_b.circle(at + v * w * 1.4, w * 0.6, Color(data.petal_color, fade))  # 매화 꽃잎
