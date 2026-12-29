class_name InkDragonFx
extends Node2D
## 해룡참 먹 용 그림 (InkDragonData): 부채 한쪽 끝 칼끝에서 솟아 부채 둘레를 활처럼 휘감고 지나가 안쪽으로 말려 사라진다.
## 몸 = body_tex를 길 따라 휜 띠 (삼각형 띠 하나 — 접혀도 나눔 계산이 없어 빠지지 않음), 머리 = head_tex. 그리기 호출 2.
## 시간은 _process (멈춤·느린 시간 그대로).

const SEGS := 18
const GROUP := &"ink_dragon"
## 몸 그림 한 장이 놓이는 길이 (몸 굵기의 배, edge_fit): 31의 큰 용에서 비늘이 놓인 비율.
const SKIN_RUN := 4.2
## 되짚는 사이 (그림의 두 끝은 반투명해 바닥이 비쳐 잿빛 비늘이 된다: 불투명한 비늘만 되풀이).
const SKIN_LOW := 0.2
const SKIN_HIGH := 0.885
const OVER_AFTER_Z := 5  ## 문 뒤 머리의 층: 적 위, 붉은 예고 아래
const DRY_GAIN := 10.0  ## 흩어질 때 마름 문턱의 크기 (ink_stroke의 erode_gain)
const DRY_BODY := 0.93  ## 짙은 몸이 마르기 시작하는 문턱 × 잡음
const DRY_THIN := 0.63  ## 한 마리 용은 작게 그려져 붓 결이 옅게 찍힌다: 같은 문턱이면 훨씬 먼저 말라 버린다
const DRY_NOISE := Vector2(0.73, 0.27)  ## 먼저 마르는 잡음 → 맨 나중에 마르는 잡음 (찍은 그림에서 잰 InkNoise의 쓰이는 폭)
const SKIN_HEAD := 0.94  ## 머리에 닿는 자리 (그림 맨 끝은 흩어진 물결이라 목이 끊겨 보인다)

var data: InkDragonData
var dir: Vector2 = Vector2.RIGHT
var reach: float = 200.0
var half: float = 1.3
## 1이면 각도가 커지는 쪽으로 휘감는다, -1이면 반대 (오른쪽을 볼 때 1).
var side: float = 1.0
## 성장 단계 크기 배율 (InkDragonData.size_by_stage).
var size_k: float = 1.0
## 사임당식 (YiSwingStroke.brush_node): swell_in초 동안 굵기 1 → swell_to로 부풀어 머물고, linger초 더 남아 마른다. 길·박자 그대로.
var swell_to: float = 1.0
var swell_in: float = 0.0
var linger: float = 0.0
## 사임당식 (12-20 메인): 머리는 판정 시간(sweep_time)에 지나가고, 몸 앞끝은 그 뒤를 따라 body_in초에 그어진다 (0 = 머리와 같이).
var body_in: float = 0.0
## 사임당식 몸이 한 번에 보이는 길이 (길 비율, 0 = body_len 그대로): 꼬리부터 바로 말라 짧게 이어짐 (12-20 메인).
var body_keep: float = 0.0
## 물결치는 크기 배율 (용마다 조금씩 다르게). 음수면 반대로 휜다.
var wave_k: float = 1.0
## 켜면 radius_k 대신 몸의 바깥 끝이 닿는 끝에 오게 돈다 (32: 두께가 곧 닿는 끝). 비늘·붓결도 늘리지 않고 굵기에 맞춰 되풀이한다.
var edge_fit: bool = false
## 무는 머리만 그리는 위층 (lift를 부른 용만): 머리가 적 위로 올라오는 때(초)는 over가 정한다.
var _over: Node2D
var _over_from: float = 0.0
var _over_to: float = 0.0
var _t: float = 0.0
var _alone: bool = false  ## 꽈배기가 아닌 한 마리


static func spawn(ctx: SkillContext, d: InkDragonData, center: Vector2, p_dir: Vector2, p_reach: float, deg: float, level: int = 0, made: InkDragonFx = null) -> InkDragonFx:
	d = d.live() if d else null  # 순신 효과 새로: 손그림 판 (길·박자 같음)
	if d == null or d.body_tex == null or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := made if made else InkDragonFx.new()  # made = 꽈배기 (YiDragonBraid)
	fx.data = d
	fx._alone = made == null
	fx.dir = p_dir.normalized()
	fx.reach = p_reach
	fx.half = deg_to_rad(deg) * 0.5
	fx.size_k = GrowthStep.k(d.size_by_stage, level)
	fx.side = sweep_side(fx.dir, fx.half)
	fx.z_index = 5  # 기술 그림 층 (FanWaveFx와 같음)
	fx.add_to_group(GROUP)
	ctx.add_to_world(fx, center)
	StrokeReveal.attach(fx, Vector2.RIGHT, 0.0 if made else StrokeReveal.data().dragon_tail_dry)  # 붓 획 그어짐 (12-16 '가'): 몸 띠 꼬리부터 마름 (꽈배기는 비늘을 되짚어 놓아 꼬리를 실제로 걷는다)
	var fr := YiFinisherFrame.get_default()
	if fr.dragon_rank and fr.is_brush() and fx.material is ShaderMaterial:  # 사임당 세부: 먹 → 색 → 빛 차례로 칠해짐
		(fx.material as ShaderMaterial).set_shader_parameter("paint", StrokeReveal.paint_rank())
	return fx


## 휘감는 쪽: 끝나는 부채 끝이 화면 위쪽(더 작은 y)이 되게 (용이 영웅 아래로 가라앉아 끝나지 않게). 같으면 1.
static func sweep_side(d: Vector2, half_rad: float) -> float:
	return 1.0 if sin(d.angle() + half_rad) <= sin(d.angle() - half_rad) + 0.0001 else -1.0


## 적이 center에서 d쪽 부채의 rel 각도에 있을 때 머리가 지나가는 시각 (0 ~ sweep_time).
static func pass_time(dd: InkDragonData, d: Vector2, half_rad: float, rel: float) -> float:
	var p := (sweep_side(d, half_rad) * rel + half_rad) / maxf(half_rad * 2.0, 0.001)
	return dd.sweep_time * clampf(p, 0.0, 1.0)


func _process(delta: float) -> void:
	_t += delta
	if _t >= life():
		queue_free()
		return
	StrokeReveal.update(self, art_t(), art_life())
	if body_in > 0.0 and material is ShaderMaterial:  # 몸 길이가 자라는 것으로 그어짐 (띠 그림 칠함은 다 보임)
		(material as ShaderMaterial).set_shader_parameter("reveal", 1.0)
	elif swell_in > 0.0 and material is ShaderMaterial:  # 사임당식: 몸이 꼬리부터 brush_draw초 동안 칠해짐 (정리판 0.08초)
		(material as ShaderMaterial).set_shader_parameter("reveal", StrokeReveal.progress(art_t(), swell_in))
	_scatter()
	queue_redraw()
	if _over:
		if _over_to > 0.0 and _t >= _over_to:
			_over.z_index = OVER_AFTER_Z
		_over.queue_redraw()


## from ~ to초 동안 머리를 적 위(z)로 올리고, 그 뒤 사라질 때까지는 OVER_AFTER_Z (대장 뒤로 한 틀에 숨지 않게). 몸은 늘 적 아래.
func lift(z: int, from: float, to: float) -> void:
	_over_from = from
	_over_to = to
	_over = Node2D.new()
	_over.z_as_relative = false
	_over.z_index = z
	_over.use_parent_material = true
	add_child(_over)
	_over.draw.connect(func() -> void: _heads(_over, true))


## i째 머리가 t초에 적 위에 있는가.
func over(_i: int, t: float) -> bool:
	return _over != null and t >= _over_from


## 다 문 때(초): 여기부터 그림의 시간이 느려진다.
func bite_t() -> float:
	return data.sweep_time


## 노드의 수명(초): 문 뒤가 after_slow·end_slow배로 늘어난 art_life.
func life() -> float:
	var end := _end_span()
	return bite_t() + (art_life() - bite_t() - end) * data.after_slow + end * data.end_slow


func _end_span() -> float:
	return clampf(data.end_span, 0.0, maxf(art_life() - bite_t(), 0.0))


## 그림의 시간(초): 물기까지는 _t 그대로, 그 뒤는 천천히 간다. 길·꼬리·마름·옅어짐은 모두 이 시간으로 그린다.
func art_t() -> float:
	var s := _t - bite_t()
	if s <= 0.0:
		return _t
	var shrink := art_life() - bite_t() - _end_span()
	var past := s - shrink * data.after_slow
	return bite_t() + (s / data.after_slow if past <= 0.0 else shrink + past / data.end_slow)


## 다 흩어지는 때(초). 음수 = 흩어지지 않는다 (덧타·울돌목의 용은 제 옅어짐 그대로).
func scatter_end() -> float:
	return life() - data.scatter_early if edge_fit else -1.0


## 흩어진 몫 0 ~ 1 (실제 시간, 물기 전에는 0).
func scatter_k() -> float:
	var end := scatter_end()
	var from := maxf(end - data.scatter, bite_t())
	return clampf((_t - from) / maxf(end - from, 0.001), 0.0, 1.0)


## k만큼 흩어졌을 때의 erode. 셰이더는 문턱 × 잡음 > 짙기인 데를 지우므로, 지워지는 잡음의 경계가 고르게 내려가게 거꾸로 셈한다
## (문턱을 고르게 올리면 끝까지 온전하다가 마지막 한 칸에 몰려 사라진다).
static func scatter_erode(k: float, body: float = DRY_BODY) -> float:
	return minf(k / 0.1, 1.0) * body / lerpf(DRY_NOISE.x, DRY_NOISE.y, k) / DRY_GAIN


func _scatter() -> void:
	if data.scatter > 0.0 and scatter_end() > 0.0 and material is ShaderMaterial:
		(material as ShaderMaterial).set_shader_parameter("erode_gain", DRY_GAIN)
		(material as ShaderMaterial).set_shader_parameter("erode", scatter_erode(scatter_k(), DRY_THIN if _alone else DRY_BODY))
		if edge_fit and scatter_k() > 0.0:  # 꼬리 먼저 마름은 흩어짐에 자리를 내준다 (겹치면 0장만 훨씬 빨리 사라졌다)
			(material as ShaderMaterial).set_shader_parameter("tail_dry", 0.0)


## 느려지기 전의 수명(초).
func art_life() -> float:
	if edge_fit:  # 짙은 채로 오래 남지 않게: 끝에서 문 뒤 꼬리부터 바로 마른다 (31이 옅어져 안 보이던 때와 같게)
		return data.sweep_time * 1.6 + 0.08 + linger
	return data.sweep_time * (1.0 + data.body_len) + data.fade_time + linger


## 지금 굵기 배율 (단계 × 부풂).
func _size() -> float:
	return size_k * YiSwingStroke.swell(art_t(), swell_in, swell_to)


## 머리가 간 길 비율 (0 = 부채 한쪽 끝, 1 = 다른 끝, 1 + body_len = 꼬리까지 빠짐).
func head_p() -> float:
	return art_t() / maxf(data.sweep_time, 0.001)


## 몸 앞끝이 간 길 비율: 보통 머리와 같고, body_in > 0이면 body_in초에 부채 끝(1)까지 칠함 곡선으로 따라감.
func body_p() -> float:
	var h := minf(head_p(), 1.0 + data.body_len)
	if body_in <= 0.0:
		return h
	var t := art_t()
	var k := clampf(t / body_in, 0.0, 1.0)
	return minf(h, (1.0 - (1.0 - k) * (1.0 - k)) + maxf(t - body_in, 0.0) / maxf(data.sweep_time, 0.001))


## 길의 가운데 반지름.
func mid() -> float:
	return reach - data.body_width * _size() * 0.5 - data.wobble_px * 0.5 if edge_fit else reach * data.radius_k


## 머리에서 back(px) 뒤 자리의 몸 그림 가로 자리 (w = 몸 굵기): 그림 끝에서 되짚어 이어 비늘 크기가 굵기를 따른다.
## step(px, 마디 길이)를 주면 되짚는 자리에 가장 가까운 마디를 그 자리에 붙인다 (한 마디 안에서 되짚으면 그림이 늘어나 줄무늬가 된다).
static func skin_u(back: float, w: float, step: float = 0.0) -> float:
	var s := back / maxf(w * SKIN_RUN, 1.0)
	if s <= SKIN_HEAD - SKIN_LOW - step * 0.5 / maxf(w * SKIN_RUN, 1.0):
		return SKIN_HEAD - s
	var lap := SKIN_HIGH - SKIN_LOW
	s = s - SKIN_HEAD + SKIN_LOW
	var turn := roundf(s / lap) * lap
	if absf(s - turn) <= step * 0.5 / maxf(w * SKIN_RUN, 1.0):
		s = turn
	s = fposmod(s, lap * 2.0)
	return SKIN_LOW + minf(s, lap * 2.0 - s)


## 길 위 점 p의 자리 (center 기준).
func point(p: float) -> Vector2:
	var r := mid()
	var rad := r
	if p < data.rise:
		rad = lerpf(r * data.rise_from, r, smoothstep(0.0, 1.0, p / maxf(data.rise, 0.001)))
	elif p > 1.0:
		rad = lerpf(r, r * data.coil_k, smoothstep(0.0, 1.0, (p - 1.0) / maxf(data.body_len, 0.001)))
	rad += wave_k * data.wobble_px * sin(minf(p, 1.0) * data.wobble_waves * TAU)
	# 끝을 지나면 부채 끝에서 앞(적 쪽)으로 꺾여 나간다 (영웅 뒤로 돌아 남지 않게)
	var ap := p if p <= 1.0 else 1.0 + data.coil_turn * smoothstep(0.0, 1.0, (p - 1.0) / maxf(data.body_len, 0.001))
	var a := dir.angle() + side * lerpf(-half, half, ap)
	return Vector2.from_angle(a) * rad


func _alpha() -> float:
	var t := art_t()
	var fade_in := minf(t / 0.04, 1.0)
	if edge_fit:  # 옅어지면 잿빛이 된다 (메인 12-26): 끝까지 짙게, 꼬리부터 마르고 흩어지는 것(_scatter)으로만 사라진다
		return data.tint.a * fade_in
	var end := data.sweep_time * (1.0 + data.body_len)
	var fade_out := clampf(1.0 - (t - end) / maxf(data.fade_time + linger, 0.001), 0.0, 1.0)  # 사임당식: 머무는 만큼 천천히 (먹이 마름, StrokeReveal)
	var leave := 1.0 - (0.8 if linger <= 0.0 else 0.35) * smoothstep(1.0, 1.0 + data.body_len, head_p())  # 꺾여 나가는 동안 옅어짐
	return data.tint.a * fade_in * fade_out * leave


func _draw() -> void:
	var h := minf(head_p(), 1.0 + data.body_len)
	var hb := body_p()
	var span := minf(data.body_len, body_keep) if body_keep > 0.0 else data.body_len
	var tail := maxf(hb - span, 0.0)
	var col := Color(data.tint, _alpha())
	if hb > tail + 0.001:
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		var segs := SEGS * 2 if edge_fit else SEGS  # 그림을 되짚는 자리가 한 칸 안에서 늘어나 보이지 않게
		for i in segs + 1:
			var q := lerpf(tail, hb, float(i) / segs)
			var at := point(q)
			var tan := (point(q + 0.01) - point(q - 0.01)).normalized()
			var n := Vector2(-tan.y, tan.x) * side
			var u := 1.0 - (hb - q) / maxf(span, 0.001)  # 머리 쪽 = 띠 그림의 큰 물마루
			var w := data.body_width * _size() * (0.5 + 0.5 * clampf(u, 0.0, 1.0))
			if edge_fit:
				w *= lerpf(0.25, 1.0, minf(float(i) / segs * 5.0, 1.0))  # 꼬리 끝은 뾰족하게
			pts.append(at - n * w * 0.5)
			pts.append(at + n * w * 0.5)
			var px := half * 2.0 * mid()  # 길 비율 1의 길이
			var su := skin_u((hb - q) * px, data.body_width * _size(), (hb - tail) * px / segs) if edge_fit else u
			uvs.append(Vector2(su, 0.0))
			uvs.append(Vector2(su, 1.0))
			cols.append(col)
			cols.append(col)
			if i > 0:
				var k := i * 2
				idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
			PackedFloat32Array(), data.body_tex.get_rid())
	_heads(self, false)


## 길 p에서 머리가 보는 쪽. 끝을 지나 더 나가지 않는 길(울돌목의 용)이면 끝에서 보던 쪽 그대로 (화면 오른쪽으로 홱 돌지 않게).
func path_way(p: float) -> Vector2:
	var way := point(p + 0.01) - point(p - 0.01)
	return (way if way.length_squared() > 0.01 else point(1.0) - point(0.98)).normalized()


## up인 머리만 (또는 아닌 머리만) on에 그린다.
func _heads(on: Node2D, up: bool) -> void:
	var h := minf(head_p(), 1.0 + data.body_len)
	var col := Color(data.tint, _alpha())
	if data.head_tex and over(0, _t) == up:
		var at := point(h)
		var tan := path_way(h)
		on.draw_set_transform(at, tan.angle() - data.head_angle * side, Vector2(1.0, side))
		var s := data.head_size * _size() * lerpf(0.5, 1.0, clampf(h / maxf(data.rise, 0.001), 0.0, 1.0))
		s *= maxf(data.head_min_w / maxf(s.x, 1.0), 1.0) if data.head_min_w > 0.0 and h >= data.rise else 1.0
		if data.head_rim.a > 0.0:  # 먹 테두리 먼저
			var o := s * data.head_rim_size
			on.draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck - (o.x - s.x) * 0.5, -o.y * 0.5), o), false,
				Color(data.head_rim, data.head_rim.a * _alpha()))
		on.draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck, -s.y * 0.5), s), false, col)
		on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
