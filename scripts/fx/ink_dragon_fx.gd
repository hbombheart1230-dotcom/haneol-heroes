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
const DRY_SOFT := 0.4  ## 마르는 앞머리의 길이 (몸 길이 몫)
const DRY_NOISE := 0.8  ## 마르는 자리가 붓결로 끊기는 세기 (셰이더 dissolve)
const PULL_RUN := 0.45  ## 과녁이 하나일 때 길의 끝을 그 적에게 굽히는 구간 (길 비율)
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
## 있으면 이 박자로 (해룡참 33): 그어지며 나아감 → 멈칫 → 묾 → 꼬리부터 마름. 비면 예전 (짝패·반격의 용).
var beat: YiFinisherFrame
## 무는 머리만 그리는 위층 (lift를 부른 용만): 머리가 적 위로 올라오는 때(초)는 over가 정한다.
var _over: Node2D
var _over_from: float = 0.0
var _over_to: float = 0.0
var _t: float = 0.0
## 과녁이 하나뿐일 때 (33, 대장전): 무는 때까지 이빨이 이 적을 따라간다 (hunt). 0이면 부채 길 그대로.
var prey_id: int = 0
var prey_on: Callable  ## 아직 물 수 있는 자리인가 (맞는 규칙과 같은 끈)
var pull: Vector2 = Vector2.ZERO  ## 길의 끝이 과녁 쪽으로 옮겨진 거리


static func spawn(ctx: SkillContext, d: InkDragonData, center: Vector2, p_dir: Vector2, p_reach: float, deg: float, level: int = 0, made: InkDragonFx = null) -> InkDragonFx:
	d = d.live() if d else null  # 순신 효과 새로: 손그림 판 (길·박자 같음)
	if d == null or d.body_tex == null or ctx == null or ctx.player == null or not ctx.player.is_inside_tree():
		return null
	var fx := made if made else InkDragonFx.new()  # made = 꽈배기 (YiDragonBraid)
	fx.data = d
	fx.dir = p_dir.normalized()
	fx.reach = p_reach
	fx.half = deg_to_rad(deg) * 0.5
	fx.size_k = GrowthStep.k(d.size_by_stage, level)
	fx.side = sweep_side(fx.dir, fx.half)
	fx.z_index = 5  # 기술 그림 층 (FanWaveFx와 같음)
	fx.add_to_group(GROUP)
	ctx.add_to_world(fx, center)
	StrokeReveal.attach(fx, Vector2.RIGHT, StrokeReveal.data().dragon_tail_dry)  # 붓 획 그어짐 (12-16 '가'): 몸 띠 꼬리부터 마름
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
	track()
	if _t >= life():
		queue_free()
		return
	StrokeReveal.update(self, _t, life())
	if body_in > 0.0 and material is ShaderMaterial:  # 몸 길이가 자라는 것으로 그어짐 (띠 그림 칠함은 다 보임)
		(material as ShaderMaterial).set_shader_parameter("reveal", 1.0)
	elif swell_in > 0.0 and material is ShaderMaterial:  # 사임당식: 몸이 꼬리부터 brush_draw초 동안 칠해짐 (정리판 0.08초)
		(material as ShaderMaterial).set_shader_parameter("reveal", StrokeReveal.progress(_t, swell_in))
	if beat:
		brush_dry()
	queue_redraw()
	if _over:
		_over.queue_redraw()


## 길을 돌려 그 끝(이빨)이 en에 닿게 하고, 무는 때까지 따라간다. 길의 모양·길이·박자는 그대로.
func hunt(en: Enemy, on: Callable) -> void:
	prey_id = en.get_instance_id()
	prey_on = on
	dir = dir.rotated(tooth(0.0).angle_to(prey_at(en)))
	track()


## 과녁의 무는 자리 (허리께, center 기준).
func prey_at(en: Enemy) -> Vector2:
	return en.global_position - global_position + Vector2(0.0, -en.body_radius * en.size_mult * 0.5)


func track() -> void:
	if prey_id == 0 or _t > bite_time() + 0.001:
		return
	var en := instance_from_id(prey_id) as Enemy
	if en == null or not en.is_inside_tree() or not prey_on.call():
		return  # 쓰러졌거나 멀리 비켜섰다: 마지막 자리를 문다
	pull = Vector2.ZERO
	pull = prey_at(en) - tooth(en.body_radius * en.size_mult * 0.4)


## 다 물었을 때 이빨이 pad만큼 파고든 자리 (center 기준).
func tooth(pad: float) -> Vector2:
	var s := data.head_size.x * size_k * (swell_to if swell_in > 0.0 else 1.0)
	return point(1.0) + (point(1.0) - point(0.99)).normalized() * (maxf(s, data.head_min_w) * (1.0 - data.head_neck) + pad)


func bite_time() -> float:
	return beat.hit_window if beat else 0.0


## 길 p에서 과녁 쪽으로 굽은 몫.
func pulled(p: float) -> Vector2:
	return pull * smoothstep(1.0 - PULL_RUN, 1.0, p)


## 마름은 꼬리부터만 (통째로 갉아지지 않게): 붓결로 끊기는 것은 정점 알파(dry_a)가 준다.
func brush_dry() -> void:
	var m := material as ShaderMaterial
	if m:
		m.set_shader_parameter("erode", 0.0)
		m.set_shader_parameter("tail_dry", 0.0)
		m.set_shader_parameter("dissolve", DRY_NOISE if dry_q() > 0.0 else 0.0)  # 마르기 전에는 먹 테두리까지 온전하게


## 마름 0 ~ 1.
func dry_q() -> float:
	return clampf((_t - beat.hit_window - beat.bite_hold) / beat.bite_dry, 0.0, 1.0) if beat else 0.0


## 마름 q일 때 몸 자리 v(꼬리 0 ~ 머리 1)에 남은 몫.
static func dry_a(q: float, v: float) -> float:
	return clampf((v + DRY_SOFT - q * (1.0 + DRY_SOFT)) / DRY_SOFT, 0.0, 1.0)


## from ~ to초 동안 머리를 적 위(z)로 올린다. 몸은 늘 적 아래.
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
	return _over != null and t >= _over_from and t < _over_to


func life() -> float:
	if beat:
		return beat.life() + linger
	return data.sweep_time * (1.0 + data.body_len) + data.fade_time + linger


## 지금 굵기 배율 (단계 × 부풂).
func _size() -> float:
	return size_k * YiSwingStroke.swell(_t, swell_in, swell_to)


## 머리가 간 길 비율 (0 = 부채 한쪽 끝, 1 = 다른 끝, 1 + body_len = 꼬리까지 빠짐).
func head_p() -> float:
	if beat:
		return beat.head_p(_t)
	return _t / maxf(data.sweep_time, 0.001)


## 몸 앞끝이 간 길 비율: 보통 머리와 같고, body_in > 0이면 body_in초에 부채 끝(1)까지 칠함 곡선으로 따라감.
func body_p() -> float:
	var h := minf(head_p(), 1.0 + data.body_len)
	if body_in <= 0.0:
		return h
	var k := clampf(_t / body_in, 0.0, 1.0)
	return minf(h, (1.0 - (1.0 - k) * (1.0 - k)) + maxf(_t - body_in, 0.0) / maxf(data.sweep_time, 0.001))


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
	return Vector2.from_angle(a) * rad + pulled(p)


func _alpha() -> float:
	var fade_in := minf(_t / 0.04, 1.0)
	if edge_fit:  # 옅어지면 잿빛이 된다 (메인 12-26): 끝까지 짙게, 꼬리부터 마르는 것(dry_a)으로만 사라진다
		return data.tint.a * fade_in
	var end := data.sweep_time * (1.0 + data.body_len)
	var fade_out := clampf(1.0 - (_t - end) / maxf(data.fade_time + linger, 0.001), 0.0, 1.0)  # 사임당식: 머무는 만큼 천천히 (먹이 마름, StrokeReveal)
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
			var c := Color(col, col.a * dry_a(dry_q(), float(i) / segs))
			cols.append(c)
			cols.append(c)
			if i > 0:
				var k := i * 2
				idx.append_array([k - 2, k - 1, k, k - 1, k + 1, k])
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
			PackedFloat32Array(), data.body_tex.get_rid())
	_heads(self, false)


## up인 머리만 (또는 아닌 머리만) on에 그린다.
func _heads(on: Node2D, up: bool) -> void:
	var h := minf(head_p(), 1.0 + data.body_len)
	var col := Color(data.tint, _alpha() * dry_a(dry_q(), 1.0))
	if data.head_tex and over(0, _t) == up:
		var at := point(h)
		var tan := (point(h + 0.01) - point(h - 0.01)).normalized()
		on.draw_set_transform(at, tan.angle() - data.head_angle * side, Vector2(1.0, side))
		var s := data.head_size * _size() * lerpf(0.5, 1.0, clampf(h / maxf(data.rise, 0.001), 0.0, 1.0))
		s *= maxf(data.head_min_w / maxf(s.x, 1.0), 1.0) if data.head_min_w > 0.0 and h >= data.rise else 1.0
		if data.head_rim.a > 0.0:  # 먹 테두리 먼저
			var o := s * data.head_rim_size
			on.draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck - (o.x - s.x) * 0.5, -o.y * 0.5), o), false,
				Color(data.head_rim, data.head_rim.a * col.a))
		on.draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck, -s.y * 0.5), s), false, col)
		on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
