class_name SaInkPathFx
extends Node2D
## 발묵 '긴 먹'(1장부터)의 붓길 (32, 사용자 12-26 "너무 두꺼워지면 멋이 없더라", 12-27 "길게는 해도"): 지나간 길에 남는 가는 한 획. 두께는 그대로고 장마다 길어진다.
## 획의 몸이 폭을 거의 채우고 (붓털 몇 줄이 겹친 옅은 먹, 가장자리와 끝은 마른 결), 가운데 CORE만 짙다. 끝은 가늘어지며 몇 가닥으로 갈라져 스친다.
## 획 안은 짙기가 다른 가는 붓결 (_comb): 가운데는 0장 꽃과 같은 먹빛, 바깥은 옅게, 붓끝 3분의 1은 마른 붓 (메인 12-26 "고른 보라로 납작하다").
## 그림은 있는 붓 획 한 장 (SaBrushBatch.LINE), 그리기 한 번, 몸 아래 층. 띠와 붓결은 한 번만 셈하고 (_build), 그어지는 동안은 어디까지 갔나만 넘긴다 (GROW). 다 그은 뒤로는 옅어지기만 한다. 맞는 자리는 InkBleedSkill의 웅덩이.

const CORE := 0.3           ## 짙은 먹의 폭 (그림의 빈 가장자리를 빼면 25%)
const DRAW := 0.18          ## 붓이 끝까지 가는 초
const FLICK := 0.28         ## 끝의 가는 획까지 다 긋는 때
const DARK := 0.9
const PALE := Color(0.29, 0.18, 0.38)     ## 옅은 먹 (채도를 조금 낮춘 남보라)
const WET := Color(0.1, 0.05, 0.145)      ## 젖은 먹
const BLACK := Color(0.05, 0.03, 0.08)    ## 0장 먹 꽃의 짙은 곳
const GLINT := Color(0.4, 0.33, 0.47)     ## 붓이 마른 가는 결
## 붓털 줄: 가운데에서 옆으로 (폭의 몫), 굵기, 시작을 늦춤, 끝이 더 나감, 진하기
const HAIRS := [[-0.36, 0.26, 0.22, -0.3, 0.5], [0.37, 0.24, 0.3, -0.12, 0.46], [-0.2, 0.36, 0.05, 0.12, 0.5],
	[0.2, 0.36, 0.1, 0.28, 0.5], [0.0, 0.42, 0.0, 0.1, 0.4]]
const RIM := 0.45          ## 어두운 바닥에서만: 획의 붓털 줄마다 밑에 까는 한지빛의 진하기 (39: 노량의 보랏빛 갑판에 보라 먹이 묻혔다)
const RIM_EDGE := 14.0     ## 그 한지빛이 획 밖으로 비치는 폭 (양쪽 합 px)
const TAILS: Array[int] = [2, 2, 3, 3]  ## 넓게 1~4장: 끝에서 갈라지는 가는 획
const FAN: Array[float] = [-0.07, 0.08, 0.0]
const OUT: Array[float] = [0.35, 0.2, 0.6]     ## 길 끝에서 더 스치는 거리 (폭의 몫): 맞는 끝(웅덩이의 끝 반경 0.8) 안
const FORK := 1.9                              ## 갈라지기 시작하는 자리 (길 끝에서 폭의 몫 앞)
const TAIL_WIDE: Array[float] = [0.34, 0.28, 0.36]
const GROW := preload("res://shaders/sa_ink_grow.gdshader")
const TIP := 0.1            ## 끝의 획은 이때 셈한다 (자라기 시작하는 DRAW × 0.7 전): 처음 한 틀에 몰리지 않게
const MOST := 64            ## 띠 수의 끝 (GROW의 배열)
enum { BODY, TAIL }  ## 띠가 따라 자라는 것 (grown의 칸)
const GONE := 0.16          ## 다음 번짐이 오면 걷히는 초

var way := PackedVector2Array()
var tails: Array[PackedVector2Array] = []
var ctx: SkillContext       ## 이 획을 그은 시전 (짝패 나비가 제 먹만 걷는다)
var wide := 100.0
var life := 3.0
var _hairs: Array = []      ## 붓결: [길, 굵기, 색, 어디서, 어디까지, 어느 갈래 (-1 = 몸)]
var _t := 0.0
var _set := false
var _off := -1.0
var _thin := 1.0
var _thin_at := -1.0
var _low: Node2D
var _ink := SaBrushBatch.new()         ## 다 그은 모습
var _uv := PackedVector2Array()        ## 그어지는 동안의 [길의 몫, 옆 + 2 × 띠 번호]
var _raw := PackedColorArray()
var _reach := PackedVector4Array()
var _edge := PackedVector4Array()
var _tips := false          ## 끝의 획까지 셈했나


## a → b의 붓길. cards = 넓게 몇 장.
static func start(ctx: SkillContext, a: Vector2, b: Vector2, p_wide: float, cards: int, p_life: float) -> SaInkPathFx:
	if ctx == null or not is_instance_valid(ctx.fx) or cards <= 0 or a.is_equal_approx(b):
		return null
	var n := SaInkPathFx.new()
	ctx.add_to_world(n, a)
	n.wide = p_wide
	n.ctx = ctx
	n.life = p_life
	n._plan(b - a, cards)
	n._build()
	n._low = Node2D.new()
	n._low.material = ShaderMaterial.new()
	(n._low.material as ShaderMaterial).shader = GROW
	n._hand()
	n.add_child(n._low)
	SaBrushBatch.under(n._low)
	n._low.draw.connect(n._paint)
	return n


## 길 끝에서 붓끝이 스치는 거리 (폭의 몫).
static func lead(cards: int) -> float:
	return OUT.slice(0, TAILS[clampi(cards, 1, TAILS.size()) - 1]).max()


func _plan(to: Vector2, cards: int) -> void:
	var dir := to.normalized()
	var bend := 0.05 * (1.0 if VfxRng.f() < 0.5 else -1.0)
	way = SaBrushBatch.arc(-dir * wide * 0.4, to - dir * wide * 0.35, bend, 16)
	_comb(way, wide, 17, -1)
	for i in TAILS[mini(cards, TAILS.size()) - 1]:
		var root := SaBrushBatch.along(way, 1.0 - FORK * wide / maxf(way[0].distance_to(way[-1]), FORK * wide))
		var tip := to + (dir * OUT[i] + dir.orthogonal() * (FAN[i] * 2.0 + VfxRng.range_f(-0.05, 0.05))) * wide
		tails.append(SaBrushBatch.arc(root, tip, 0.5 * FAN[i], 12))  # 몸 안쪽에서 떠난다: 넓은 붓이 모이며 갈라진다
		_comb(tails[i], wide * TAIL_WIDE[i], 6, i)


## 획 안의 붓결 n줄: 가운데는 검고 굵게, 바깥은 옅고 가늘게, 넷에 하나는 마른 밝은 결. 떠난 자리와 멈춘 자리가 저마다 다르다.
func _comb(line: PackedVector2Array, w: float, n: int, fork: int) -> void:
	for i in n:
		var x := (i + 0.5) / n * 2.0 - 1.0 + VfxRng.range_f(-0.6, 0.6) / n
		var e := absf(x)
		var glint := i % 4 == 2
		var c := Color(GLINT, 0.34) if glint else Color(BLACK.lerp(PALE, minf(e, 1.0) * VfxRng.range_f(0.6, 1.0)), 0.85 - 0.4 * e)
		var thick := (0.03 if glint else VfxRng.range_f(0.05, 0.12) * (1.0 - 0.45 * e)) * w
		var from := VfxRng.range_f(0.0, 0.12) + e * VfxRng.range_f(0.0, 0.3)
		var to := VfxRng.range_f(0.72, 1.0) - e * VfxRng.range_f(0.0, 0.25) if fork < 0 else VfxRng.range_f(0.78, 1.0)
		var way_i := SaBrushBatch.beside(line, x * 0.42 * w, 0.35, 1.0) if fork < 0 else SaBrushBatch.beside(line, x * 0.42 * w, 1.0, 0.1)
		_hairs.append([way_i, thick, c, from, to, fork])


## 다음 번짐이 같은 길을 새로 긋는다: 이 붓길은 걷힌다.
func leave() -> void:
	if _off < 0.0:
		_off = _t


## 옅어진다 (GONE초에 걸쳐 몫 k까지, 한 번만): 아직 치는 자리는 옅게 남아 보인다.
func thin(k: float) -> void:
	if _thin_at < 0.0:
		_thin_at = _t
		_thin = k


func _process(delta: float) -> void:
	_t += delta
	if _t >= life or (_off >= 0.0 and _t >= _off + GONE):
		queue_free()
		return
	_low.modulate.a = shade()
	if _set:
		return
	if not _tips and _t >= TIP:
		_build_tips()
		_hand()
		_low.queue_redraw()
	_set = _t >= maxf(DRAW, FLICK)
	if _set:
		_low.material = null
		_low.queue_redraw()
	else:
		(_low.material as ShaderMaterial).set_shader_parameter(&"grow", grown(_t))


## 지금 진하기: 짙게 그어 반쯤까지 버티고 마른다.
func shade() -> float:
	var k := 1.0 - clampf((_t / life - 0.35) / 0.65, 0.0, 1.0)
	if _thin_at >= 0.0:
		k *= lerpf(1.0, _thin, clampf((_t - _thin_at) / GONE, 0.0, 1.0))
	return k * (1.0 - clampf((_t - _off) / GONE, 0.0, 1.0) if _off >= 0.0 else 1.0)


## t초에 붓이 간 몫: 몸, 끝의 가는 획. 순수 계산.
static func grown(t: float) -> Vector2:
	var late := clampf((t - DRAW * 0.7) / (FLICK - DRAW * 0.7), 0.0, 1.0)
	return Vector2(sqrt(clampf(t / DRAW, 0.0, 1.0)), late)


func _paint() -> void:
	if _set:
		_ink.flush(_low, SaBrushBatch.LINE)
	elif not _ink.idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(_low.get_canvas_item(), _ink.idx, _ink.pts, _raw, _uv, PackedInt32Array(), PackedFloat32Array(), SaBrushBatch.LINE.get_rid())


## 셈한 띠를 셰이더에 넘긴다.
func _hand() -> void:
	var m := _low.material as ShaderMaterial
	var reach := _reach.duplicate()
	var edge := _edge.duplicate()
	reach.resize(MOST)
	edge.resize(MOST)
	m.set_shader_parameter(&"reach", reach)
	m.set_shader_parameter(&"edge", edge)
	m.set_shader_parameter(&"grow", grown(_t))


## 보라 먹이 묻히는 어두운 바닥인가 (적 예고의 붓 테와 같은 문턱).
static func dark() -> bool:
	return TelegraphStyleData.default().dark_floor()


## 획의 몸을 다 그은 모습으로 한 번만.
func _build() -> void:
	var side := (way[-1] - way[0]).orthogonal().normalized() * wide
	var fwd := (way[-1] - way[0]).normalized() * wide
	var lines: Array[PackedVector2Array] = []
	for h in HAIRS:
		var line := PackedVector2Array()
		for i in way.size():
			var u := float(i) / (way.size() - 1)
			line.append(way[i] + side * h[0] + fwd * lerpf(h[2], h[3], u))
		lines.append(line)
	if dark():
		for x: float in [-0.47, 0.47]:
			_add(SaBrushBatch.beside(way, x * wide), 11.0, Color(SaInkThrowFx.PAPER, 0.7), 0.06 if x < 0.0 else 0.0, 0.86 if x < 0.0 else 1.0, 2.4, BODY)
	for i in HAIRS.size():
		_add(lines[i], wide * HAIRS[i][1], Color(PALE, HAIRS[i][4]), 0.0, 1.0, 2.4, BODY)
	_add(way, wide * CORE, Color(WET, 0.8), 0.0, 1.0, 2.0, BODY)
	_lines(-1, BODY)


## 끝의 획도 한 번만.
func _build_tips() -> void:
	_tips = true
	for i in tails.size():
		_tip(tails[i], TAIL_WIDE[i], 0.45, i)


## 끝의 획 하나: 옅은 먹, 짙은 심, 붓결. soak = 몸에서 떠나는 쪽이 이만큼 스며들며 짙어진다 (이어지는 자리가 네모나거나 뭉툭하지 않게).
func _tip(line: PackedVector2Array, w: float, soak: float, id: int) -> void:
	_ink.soak = 0.7  # 옅은 먹은 몸을 벗어날 때쯤 온다 (검은 심 위에 옅은 얼룩으로 얹히지 않게)
	_ink.dry = 0.75  # 끝 3분의 1은 붓결만 남는다
	if dark():
		_add(line, wide * w + RIM_EDGE, Color(SaInkThrowFx.PAPER, RIM), 0.0, 1.0, 0.0, TAIL)
	_add(line, wide * w, Color(PALE, 0.62), 0.0, 1.0, 0.0, TAIL)
	_ink.soak = soak
	_ink.dry = 0.85
	_add(line, wide * w * 0.5, Color(WET, DARK), 0.0, 1.0, 0.0, TAIL, 0.94)
	_ink.dry = 0.0
	_lines(id, TAIL)
	_ink.soak = 0.0


func _lines(fork: int, by: int) -> void:
	for h in _hairs:
		if h[5] == fork:
			_add(h[0], h[1], h[2], h[3], h[4], 2.0 if fork < 0 else 0.0, by)


## 띠 하나. fat = 0이면 그림을 뒤집지 않는다, by = 무엇을 따라 자라나, k = 그 몫의 배율.
func _add(line: PackedVector2Array, w: float, c: Color, from: float, to: float, fat: float, by: int, k: float = 1.0) -> void:
	var end := minf(to, k)
	var was := _ink.pts.size()
	_ink.ribbon(line, w, c, from, end, fat > 0.0, 1.0, maxf(fat, 1.0))
	var n := (_ink.pts.size() - was) / 2
	if n == 0:
		return
	var id := 2.0 * _reach.size()
	for i in n:
		var t := lerpf(from, end, float(i) / (n - 1))
		_uv.append(Vector2(t, id))
		_uv.append(Vector2(t, id + 1.0))
	var same := PackedColorArray()
	same.resize(n * 2)
	same.fill(c)
	_raw.append_array(same)
	_reach.append(Vector4(from, to, fat, by))
	_edge.append(Vector4(k, _ink.soak, _ink.dry, 1.0 if by == TAIL else 0.0))
