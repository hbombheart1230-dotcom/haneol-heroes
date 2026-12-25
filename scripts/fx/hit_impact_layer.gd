class_name HitImpactLayer
extends Node2D
## 무기가 닿는 자리의 한 타 충격 그림 (HitImpactData): 밝은 심(빛 번짐은 어두운 바닥에서 읽히는 만큼만) → 먹 외곽선을
## 두른 붓 줄기·먹 튐이 주. 3타·큰 기술은 영웅마다 다른 줄기 (물보라·번개와 흙·금빛 획·먹과 꽃잎, HeroData.impact_style).
## 닿기 직전 칼끝의 작은 흰 불꽃(spark)도 여기서. 고정 크기 고리 버퍼를 돌려 쓴다 (타격마다·프레임마다 할당 없음).

enum Style { INK, WATER, THUNDER, GOLD, PETAL }
const SPARK := 0  ## _step 값: 칼끝 불꽃 (충격이 아님)
## 원 대신 붓 그림 (2026-12-03 Codex 2차, 그림 검사 '기본 도형'): 심·방울·튐 = 먹 방울, 빛 번짐 = 먹 번짐, 번개 = 붓 번개 마디.
const FLAME_LONG := 2.2  ## 붓 불꽃 길이 (둥근 심 반지름의 몇 배)
const DOT_K := 1.12  ## 먹 방울 그림은 판의 약 89%를 채우므로 반지름 r 원과 같은 크기가 되게 넓힌다

var data: HitImpactData
var _pos := PackedVector2Array()
var _dir := PackedVector2Array()
var _t := PackedFloat32Array()
var _step := PackedInt32Array()
var _style := PackedInt32Array()
var _color := PackedColorArray()
var _seed := PackedFloat32Array()
var _next: int = 0
var _active: int = 0
var _glow: Node2D
var _clear := PackedVector3Array()  ## 이번 그리기의 우두머리 몸 원 (BossClearView, 우두머리 싸움에만)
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
## 번개 마디 → 고리 → 먹 방울(방울·튐·별·심). 충격 사이 겹침만 달라진다 (한 충격 안에서도 방울은 모든 획 위에 온다).
## 맞은 자리마다 수십 번이던 그리기 호출 (2026-11-26 광개토 벼락 끊김, 2026-12-02 순신 4단계 기술 +110~200호출).
var _wash := InkBatch.new()
var _streak := InkBatch.new()
var _wave := InkBatch.new()
var _bolt := InkBatch.new()
var _ring := InkBatch.new()
var _dot := InkBatch.new()
var _glow_b := InkBatch.new()


func _draw() -> void:
	_clear = BossClearView.bodies(self)
	for i in _t.size():
		if _t[i] >= 0.0:
			if _step[i] == SPARK:
				_draw_spark(i)
			else:
				_draw_one(i)
	_wash.flush(self, InkPaint.WASH)
	_streak.flush(self, InkPaint.STREAK)
	_wave.flush(self, InkPaint.WAVE)
	_bolt.flush(self, InkPaint.BOLT)
	_ring.flush(self, InkPaint.RING)
	_dot.flush(self, InkPaint.DOT)


## 빛 번짐 (더하기): 심 둘레 옅은 빛, 앞 core_share 동안만.
func _draw_glow() -> void:
	_clear = BossClearView.bodies(self)
	for i in _t.size():
		if _t[i] < 0.0 or _step[i] == SPARK:
			continue
		var k := clampf(_t[i] / maxf(data.duration * data.core_share, 0.001), 0.0, 1.0)
		if k < 1.0 and not _is_crowded(i):  # 붐비면 빛 번짐 없이 (흰 원이 겹쳐 적 떼를 덮지 않게)
			var r := HitImpactData.at_f(data.core_radius, _step[i], 24.0) * data.glow_mult * HitImpactData.style_k(data.style_glow_scale, _style[i])
			if r < 1.0:
				continue  # 불꽃만 (31): 번짐 그림은 테가 또렷한 원판이라 적마다 유리 공으로 읽혔다
			_glow_b.stamp(Transform2D.IDENTITY, _around(_pos[i], r * (0.7 + 0.3 * k)), Color(_color[i].lightened(0.5), data.glow_alpha * (1.0 - k) * _clear_k(i)))
	_glow_b.flush(_glow, InkPaint.WASH)


func _draw_spark(i: int) -> void:
	var k := clampf(_t[i] / maxf(data.spark_time, 0.001), 0.0, 1.0)
	var r := data.spark_size * (1.0 - 0.5 * k)
	var c := Color(1, 1, 1, 1.0 - k)
	_cross(_pos[i], r, 4.0, c)
	_put_dot(_pos[i], r * 0.3, c)


func _draw_one(i: int) -> void:
	var k := clampf(_t[i] / maxf(data.duration, 0.001), 0.0, 1.0)
	var s := _step[i]
	var p := _pos[i]
	var d := _dir[i]
	var style := _style[i]
	if s >= 3 and style < data.burst_edges.size() and data.burst_edges[style].a > 0.0:
		if _t[i] < data.burst_time:
			_draw_burst(i, _t[i] / data.burst_time, style)
		return
	var core := HitImpactData.at_f(data.core_radius, s, 24.0) * HitImpactData.style_k(data.style_core_scale, style)  # 영웅별 모양은 1·2타부터 (3타는 같은 모양이 더 굵고 크다)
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
	var m := _clear_k(i)  # 우두머리 몸을 덮으면 옅게 (BossClearView)
	var fade := (1.0 - k) * m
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
				_brush(from, to, thick * data.water_thick, col, ink, fade, InkPaint.WAVE, j % 2 == 1)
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
	var core_a := HitImpactData.style_k(data.style_core_alpha, style)  # 번개는 0: 둥근 고리·흰 점 없이 줄기만 (12-24)
	var ring_r := core * (1.0 + (data.ring_mult - 1.0) * k)
	if not _lite and core_a > 0.0:
		var rx := Transform2D(_seed[i], p)  # 충격마다 돌려 붓 시작 자리가 같은 데 몰리지 않게
		_ring.stamp(rx, _around(Vector2.ZERO, ring_r + 1.0), Color(data.ink_color, data.ring_ink_alpha * fade * core_a))  # 붓 고리: 먹 테 위에 영웅색 (마른 붓 끊김이 보이게 진하게, 12-03)
		_ring.stamp(rx, _around(Vector2.ZERO, ring_r), Color(col, data.ring_color_alpha * fade * core_a))
	var ck := clampf(k / maxf(data.core_share, 0.001), 0.0, 1.0)
	if ck < 1.0 and core_a > 0.0 and not (s >= 3 and style in data.heavy_no_flame):
		var fa := (1.0 - ck) * m * core_a
		_flame(p, d, core * lite_k, ck, Color(data.flame_colors[style] if style < data.flame_colors.size() else _color[i], fa),
			Color(data.core_color.lerp(_color[i], data.core_tint), fa), _seed[i])


## 3타·기술 명중 (31, 메인 12-25 '볏짚 다발'): 가는 줄기 아홉 대신 짧고 굵은 붓 획 burst_strokes개가 맞은 쪽으로 확 터지고, 뿌리부터 떨어져 나가며 바로 사라진다.
## 획마다 짙은 끝 색 → 영웅 색 → (앞 두 획만) 밝은 속. 공·고리·방울 없음. 붐비면 두 획, 속 없이. 줄기와 같은 겹 하나.
func _draw_burst(i: int, k: float, style: int) -> void:
	_lite = _is_crowded(i)
	var d := _dir[i]
	var grow := 1.0 - pow(1.0 - clampf(k / 0.35, 0.0, 1.0), 3.0)
	var go := clampf((k - 0.35) / 0.65, 0.0, 1.0)
	var a := (1.0 - go * go) * _clear_k(i)
	var n := 2 if _lite else data.burst_strokes
	for j in n:
		var side := (j + 0.5) / n * 2.0 - 1.0  # -1 → 1
		var v := d.rotated(side * deg_to_rad(data.burst_spread_deg) * 0.5 + 0.16 * sin(_seed[i] * 2.0 + j * 2.4))
		var long := data.burst_len * (1.0 - 0.35 * absf(side)) * (0.85 + 0.15 * sin(_seed[i] + j * 1.9)) * grow * (0.7 if _lite else 1.0)
		var thick := data.burst_thick * (1.0 - 0.7 * go) * (0.75 if _lite else 1.0)
		var xf := Transform2D(v.angle(), _pos[i] + v * (6.0 + long * 0.55 * go))
		var left := long * (1.0 - 0.45 * go)
		_streak.stamp(xf, Rect2(-3.0, -thick * 0.5, left + 8.0, thick), Color(data.burst_edges[style], a))
		_streak.stamp(xf, Rect2(0.0, -thick * 0.34, left * 0.86, thick * 0.68), Color(data.flame_colors[style], a))
		if not _lite and absf(side) < 0.6:
			_streak.stamp(xf, Rect2(0.0, -thick * 0.17, left * 0.55, thick * 0.34), Color(data.core_color, a * (1.0 - go)))


## 우두머리 몸 원과 겹친 충격의 진하기 배율 (고리 지름 기준). 우두머리 없으면 1.
func _clear_k(i: int) -> float:
	if _clear.is_empty():
		return 1.0
	var r := HitImpactData.at_f(data.core_radius, _step[i], 24.0) * data.ring_mult
	return BossClearView.body_alpha(_pos[i], r * 2.0, _t[i], _clear, BossInk.data())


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
		into.stamp(xf, _flip_rect(-ob * 0.5, len + ob, thick + ob, sg), ink)
	into.stamp(xf, _flip_rect(0.0, len, thick, sg), Color(col, minf(fade * 1.5, 1.0)))


## 번개 줄기: 붓 번개 마디 그림 한 장을 from→to로 (꺾임은 그림 안에), 얇은 먹 테 → 금빛 → 흰노랑 심. 3타는 곁가지 하나.
func _draw_bolt(from: Vector2, to: Vector2, v: Vector2, length: float, thick: float, col: Color, ink: Color,
		fade: float, j: int, branch: bool) -> void:
	var sg := 1.0 if j % 2 == 0 else -1.0  # 가닥마다 뒤집어 같은 꺾임이 겹치지 않게
	_bolt_piece(from, to, maxf(length * 0.22, thick * 0.9) * sg, col, ink, fade)
	if branch:
		var b0 := from.lerp(to, 0.4)
		_bolt_piece(b0, b0 + v.rotated(0.8 * sg) * length * 0.3, maxf(length * 0.08, thick * 0.6) * -sg, col, ink, fade)


## 번개 마디 그림 한 장 (h < 0이면 위아래 뒤집음): 먹 테 → 금빛 → 가운데 흰노랑.
func _bolt_piece(from: Vector2, to: Vector2, h: float, col: Color, ink: Color, fade: float) -> void:
	var len := from.distance_to(to)
	if len < 1.0:
		return
	var xf := Transform2D((to - from).angle(), from)
	var ob := data.outline * 2.0
	var sg := signf(h)
	var a := absf(h)
	_bolt.stamp(xf, _flip_rect(-ob * 0.5, len + ob, a + ob, sg), ink)
	_bolt.stamp(xf, _flip_rect(0.0, len, a, sg), Color(data.gold_color, minf(fade * 1.5, 1.0)))
	_bolt.stamp(xf, _flip_rect(0.0, len, a * 0.5, sg), Color(col, minf(fade * 1.5, 1.0) * 0.8))


## 줄기 가운데(y 0)에 걸친 높이 hh 사각형, sg < 0이면 그림만 위아래 뒤집음 (InkBatch.stamp: 음수 크기는 자리 그대로, 검토).
static func _flip_rect(x: float, w: float, hh: float, sg: float) -> Rect2:
	return Rect2(x, -hh * 0.5, w, hh if sg >= 0.0 else -hh)


## 먹 방울 하나 (원 대신). seed로 돌려 같은 모양이 줄지어 보이지 않게.
func _put_dot(at: Vector2, r: float, c: Color, seed: float = 0.0) -> void:
	if r <= 0.0:
		return
	var s := r * DOT_K
	_dot.stamp(Transform2D(seed, at), Rect2(-s, -s, s * 2.0, s * 2.0), c)


## 밝은 심 = 짧은 붓 불꽃 (31, 광개토 28 견본을 모든 영웅에게: 둥근 심은 맞은 적마다 뜬 흰 공으로 읽혔다). 맞은 쪽으로 솟는 혀 셋, 혀마다 끝이 둘로
## 갈라진다. 몸은 영웅 색, 가운데 혀 속만 가는 밝은 심 (떼를 때려도 화면이 하얘지지 않게). r = 둥근 심이 차지하던 반지름, k = 0 → 1 (길어지며 가늘어짐). 붐비면 가운데 혀만. 줄기와 같은 겹이라 그리기 수는 그대로.
func _flame(at: Vector2, d: Vector2, r: float, k: float, c: Color, heart: Color, seed: float) -> void:
	if r <= 1.0:
		return
	for j in (1 if _lite else 3):
		var main := j == 0
		var v := d.rotated((0.0 if main else (0.75 if j == 1 else -0.75)) + 0.18 * sin(seed * 3.0 + j * 2.0))
		var long := r * FLAME_LONG * (1.0 if main else 0.72) * (0.8 + 0.35 * k)
		var thick := r * (0.95 if main else 0.62) * (1.0 - 0.75 * k)
		var root := at - v * r * 0.5
		_streak.stamp(Transform2D(v.angle(), root), Rect2(0.0, -thick * 0.5, long, thick), c)
		for side: float in [-1.0, 1.0]:  # 갈라진 끝
			var tip := v.rotated(0.34 * side)
			_streak.stamp(Transform2D(tip.angle(), root + v * long * 0.45), Rect2(0.0, -thick * 0.22, long * 0.62, thick * 0.44), c)
		if main and not _lite:
			_streak.stamp(Transform2D(v.angle(), root), Rect2(0.0, -thick * 0.2, long * 0.7, thick * 0.4), heart)


## 열십자 불꽃 (곧은 선 대신 붓 줄기 두 획).
func _cross(at: Vector2, r: float, w: float, c: Color) -> void:
	_streak.stamp(Transform2D(0.0, at - Vector2(r, 0)), Rect2(0.0, -w * 0.5, r * 2.0, w), c)
	_streak.stamp(Transform2D(PI * 0.5, at - Vector2(0, r)), Rect2(0.0, -w * 0.5, r * 2.0, w), c)


func _draw_drop_at(at: Vector2, r: float, fade: float, c: Color) -> void:
	if r < 0.4:
		return
	_put_dot(at, r + data.outline * 0.5, Color(data.ink_color, data.ink_color.a * fade), r)
	_put_dot(at, r, Color(c, fade), r)


## 네 갈래 별 (세종 견본).
func _draw_star(at: Vector2, r: float, c: Color) -> void:
	_cross(at, r, 3.0, c)
	_put_dot(at, r * 0.25, c)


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
		_put_dot(at, r + data.outline * 0.5, Color(data.ink_color, data.ink_color.a * fade), j)
		_put_dot(at, r, Color(col, fade), j)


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
			_put_dot(at + v * w * 1.2, w * 0.55, Color(data.water_drop_color, fade), j)
		Style.THUNDER:
			if j % 2 == 0:
				_put_dot(at + v * w, w * 0.6, Color(data.earth_color, fade), j)  # 흙덩이
		Style.PETAL:
			_streak.stamp(Transform2D(v.angle() + 0.8 + j, at + v * w * 1.4), Rect2(0.0, -w * 0.45, w * 2.2, w * 0.9), Color(data.petal_color, fade))  # 매화 꽃잎 (붓 한 점, 둥근 점이던 것)
