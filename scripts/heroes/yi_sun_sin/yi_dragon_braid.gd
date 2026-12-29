class_name YiDragonBraid
extends InkDragonFx
## 해룡참 많이 (32): 용 둘~넷이 큰 용의 길을 가운데 줄로 서로 감기며 나아가, 꼬인 채 앞에 모여 엇갈려 문다. 마리 수 = 머리 수.
## 그림은 큰 용의 머리·몸 그대로. 몸은 모두 삼각형 묶음 하나에 깊이 차례로 담아 앞뒤로 번갈아 지나간다 (그리기 1), 머리는 그 위에.
## 0장(한 마리)은 InkDragonFx 그대로. 때는 무는 틀에 맞추고, 밀어내기는 마지막 용이 한다 (먼저 밀면 뒤 용이 헛문다).

const BODY_SEGS := 24

var braid: YiBraidData
var n: int = 2
var wide_k: float = 0.8  ## 넓게 장 수의 한 마리 굵기 몫
var all_at_once: bool = false  ## 넷째 장·완성: 머리들이 한꺼번에
var burst_px: float = 0.0  ## 0보다 크면 부서지는 용: 문 뒤 몸째 이만큼 앞으로 터져 나간다
var line := PackedVector2Array()  ## 무는 용: 모인 용이 과녁을 무는 길 (꼬리·굽이·목, center 기준). 비면 안 문다
var gather_from: float = 0.0
var hit_at: float = 0.0
var tail_wait: float = 0.0  ## 무는 용: 모이기 전 꼬리를 걷지 않고 기다리는 시간(초)


## 용 묶음과 그 피해. s.beats가 둘 이상일 때만.
static func play(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> YiDragonBraid:
	var b := YiBraidData.get_default()
	var fx := YiDragonBraid.new()
	fx.braid = b
	fx.n = clampi(s.beats, 2, b.most)
	fx.wide_k = GrowthStep.k(b.body_k, s.vfx_level)
	fx.all_at_once = together(s)
	if s.shatter_k > 0.0:
		fx.burst_px = s.fan_reach() * (s.shatter_k - 1.0)
	if s.bite_reach > 0.0:
		fx.tail_wait = b.bite_wait
	var pusher := fx.last_biter(s.beats)
	for i in range(1, s.beats):
		s.rib_hit(ctx, center, dir, fx.bite_at(i), i == pusher, b.all_damage if fx.all_at_once else 1.0)
	if InkDragonFx.spawn(ctx, YiFinisherFrame.get_default().clean_dragon, center, dir, s.fan_reach() + s.ring_edge_px, s.fan_deg(), s.vfx_level, fx) == null:
		fx.free()
		return null
	fx.body_in = 0.001  # 몸은 길이가 자라며 그어진다 (띠 그림 칠함은 다 보임)
	fx.paint_palette()
	fx.lift(b.over_z, 0.0, 0.0)  # 마리마다의 때는 over가 정한다
	if fx.all_at_once:
		TickDelay.after(ctx.player, b.bite_all, func() -> void: Feedback.shake(b.shake_all))
	return fx


## 넓게만 채운 무는 용: 휘감은 한 마리 자리에서 바로 이어 그린다 (다 휘감은 때부터).
static func lone(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> YiDragonBraid:
	var fx := YiDragonBraid.new()
	fx.braid = YiBraidData.get_default()
	fx.n = 1
	fx.wide_k = 1.0 / YiBraidData.of(fx.braid.thin, 1)
	if InkDragonFx.spawn(ctx, YiFinisherFrame.get_default().clean_dragon, center, dir, s.fan_reach() + s.ring_edge_px, s.fan_deg(), s.vfx_level, fx) == null:
		fx.free()
		return null
	fx.body_in = 0.001
	fx.lift(fx.braid.over_z, 0.0, 0.0)
	fx._t = fx.last_bite()
	fx._process(0.0)
	return fx


## 머리들이 함께 무는가: 넷째 장, 두 줄을 다 채운 완성, 두 변형 (무는 용은 모두 문 뒤에 모인다).
static func together(s: HaeryongSkill) -> bool:
	return s.beats > YiBraidData.get_default().most or s.finish_ratio > 0.0 or s.shatter_k > 0.0 or s.bite_reach > 0.0


## 무는 용: 지금부터 after초 뒤 aim(center 기준)을 물도록 몸들이 모인다.
func gather(aim: Vector2, body_r: float, after: float) -> void:
	gather_from = _t
	hit_at = _t + after
	line = bite_line(braid, aim, body_r, side, data.head_size.x * braid.bite_head * (1.0 - data.head_neck))


## 무는 길 (꼬리·굽이·목): 이빨이 과녁 몸 가장자리 안쪽에 닿고, 길이는 늘 같다. head_len = 목에서 이빨까지.
static func bite_line(b: YiBraidData, aim: Vector2, body_r: float, turn: float, head_len: float) -> PackedVector2Array:
	var way := bite_way(b, aim, turn)
	var neck := aim - way * (body_r * 0.4 + head_len)
	var tail := neck - way.rotated(-turn * deg_to_rad(b.bite_bend)) * b.bite_len
	return PackedVector2Array([tail, neck - way * b.bite_len * 0.5, neck])


static func bite_way(b: YiBraidData, aim: Vector2, turn: float) -> Vector2:
	return (aim.normalized() if aim.length() > 1.0 else Vector2.RIGHT).rotated(turn * deg_to_rad(b.bite_side))


func line_at(u: float) -> Vector2:
	return line[0].lerp(line[1], u).lerp(line[1].lerp(line[2], u), u)


func line_way(u: float) -> Vector2:
	return (line[1] - line[0]).lerp(line[2] - line[1], u).normalized()


## 모이기 시작 0 ~ 무는 순간 1.
func gather_q() -> float:
	return clampf((_t - gather_from) / maxf(hit_at - gather_from, 0.001), 0.0, 1.0)


## 모인 용의 머리가 무는 길에서 있는 자리: 물러나 있다가 달려든다.
func lunge_u(q: float) -> float:
	return lerpf(braid.bite_back, 1.0, pow(smoothstep(braid.merge_at, 1.0, q), 1.5))


## 꼬인 몸 way를 무는 길로 옮긴다 (마디마다, 모이는 동안은 아직 감겨 있다).
func _gathered(i: int, way: PackedVector2Array) -> PackedVector2Array:
	var q := gather_q()
	var m := smoothstep(0.0, braid.merge_at, q)
	var from := 0.45 * clampf((art_t() - hit_at) / maxf(braid.bite_stay + braid.split, 0.001), 0.0, 1.0)
	var loose := swing() * (1.0 - smoothstep(0.45, 0.95, q))
	for k in way.size():
		var v := float(k) / (way.size() - 1)
		var u := lerpf(from, lunge_u(q), v)
		var off := line_way(u).orthogonal() * -loose * sin(weave(i, v)) * smoothstep(0.0, 0.2, v) * smoothstep(0.0, 0.25, 1.0 - v)
		way[k] = way[k].lerp(line_at(u) + off, m)
	return way


func weave(i: int, v: float) -> float:
	return TAU * (braid.bite_weave * (1.0 - v) + float(i) / n)


## t초의 절대 z: 도는 첫 동안은 skill_art_z(바닥 위·적과 영웅 밑). 예전엔 -1이라 바닥 그림 밑으로 몸이 묻혔다.
func layer_z(t: float) -> int:
	if t < braid.behind_s:
		return Feedback.instance.feel.skill_art_z if Feedback.instance else 0
	return 5


func _process(delta: float) -> void:
	super(delta)
	z_index = layer_z(_t)  # 12-28: 영웅 둘레를 도는 첫 동안은 바닥 위·사람 밑 (몸을 덮지 않게), 앞으로 빠져나가면 기술 층
	if material is ShaderMaterial:  # 비늘을 되짚어 놓아 그림 가로 자리로는 꼬리를 모른다: 마름 대신 꼬리를 실제로 걷는다
		var split := braid.burst_time - braid.burst_hold if burst_px > 0.0 else braid.split
		(material as ShaderMaterial).set_shader_parameter("erode", clampf((art_t() - art_life() + split) / maxf(split, 0.001), 0.0, 1.0))  # 끝은 머리와 목이 같이 갈라진다
		(material as ShaderMaterial).set_shader_parameter("tail_dry", 0.0)


## i째 머리가 지금 적 위에 있는가 (무는 순간 앞뒤만).
func over(i: int, t: float) -> bool:
	if not line.is_empty():
		return t >= hit_at - braid.bite_over.x and t < hit_at + braid.bite_over.y
	return t >= show_at(i) - braid.over_before and t < show_at(i) + braid.over_after


## 마리마다 색표를 셰이더에 (가닥 1~3; 첫째는 그림 그대로). 재질을 못 얻으면 (붓 그림 끔) 색은 그대로.
func paint_palette() -> void:
	var m := material as ShaderMaterial
	if m == null:
		return
	m.set_shader_parameter("strands", 1.0)
	for k in 3:
		m.set_shader_parameter("pal_d%d" % (k + 1), braid.pal_dark[k])
		m.set_shader_parameter("pal_l%d" % (k + 1), braid.pal_light[k])
		m.set_shader_parameter("pal_c%d" % (k + 1), braid.pal_cut[k])


## i째 용이 무는 모습이 그려지는 시각 (그림만 — 때리는 시각 bite_at은 그대로). 한꺼번에 물 때는 같다.
func show_at(i: int) -> float:
	if all_at_once:
		return bite_at(i)
	return bite_at(n - 1) - braid.bite_step * (n - 1 - i)


## i째 용이 무는 시각(초).
func bite_at(i: int) -> float:
	return braid.bite_all - braid.bite_early[i % 4] if all_at_once else braid.bite[mini(i, braid.bite.size() - 1)]


## 덧용(1 ~ beats-1) 가운데 가장 늦게 무는 용: 밀어내기는 이 용이 한다 (한꺼번에 물 때는 번호 차례가 아니다).
func last_biter(beats: int) -> int:
	var best := 1
	for i in range(2, beats):
		if bite_at(i) >= bite_at(best):
			best = i
	return best


func bite_t() -> float:
	return last_bite() if line.is_empty() else hit_at


func art_life() -> float:
	if not line.is_empty():
		return hit_at + braid.bite_stay + braid.split
	return last_bite() + (braid.burst_time if burst_px > 0.0 else braid.gone) + tail_wait


func last_bite() -> float:
	return braid.bite_all if all_at_once else bite_at(n - 1)


## 한 마리의 몸 굵기(px).
func body_px() -> float:
	return maxf(data.body_width * size_k * wide_k * YiBraidData.of(braid.thin, n), braid.body_floor)


func head_px() -> Vector2:
	var s := data.head_size * size_k * YiBraidData.of(braid.head_k, n) * wide_k / braid.body_k[0]
	return s * maxf(data.head_min_w / maxf(s.x, 1.0), 1.0)  # 이목구비가 읽히는 크기 아래로는 줄지 않는다


## 가운데 줄에서 흔들리는 폭(px).
func swing() -> float:
	if n < 2:  # 넓게만 채운 무는 용: 한 마리
		return 0.0
	return minf(YiBraidData.of(braid.swing_px, n), (braid.band_max - body_px()) * 0.5)


## i째 머리가 무는 길 자리.
func end_of(i: int) -> float:
	return braid.end_p - YiBraidData.at(braid.back, n, i)


## t초에 i째 머리가 간 길. 음수 = 아직 안 나옴. 끝에서 멈칫했다가 무는 시각에 달려들어 닿는다.
func strand_p(i: int, t: float) -> float:
	var from := braid.late * i
	var e := end_of(i) - braid.lunge
	var p := (t - from) / maxf(data.sweep_time, 0.001)
	if p <= e:
		return p
	var te := from + e * data.sweep_time
	var q := clampf((t - te) / maxf(show_at(i) - te, 0.001), 0.0, 1.0)
	return e + braid.lunge * lerpf(q * q * q, q, braid.lunge_k)


## 꼬리의 때: 모인 뒤에는 더 안 걷히고, 무는 용은 모이라는 말이 올 때까지(tail_wait) 걷기를 미룬다 (한 틀 당겨졌다 되돌아오지 않게).
func tail_t() -> float:
	return minf(_t, last_bite() if not line.is_empty() else maxf(last_bite(), art_t() - tail_wait))


## t초에 i째 꼬리가 있는 길 (머리 h). 꼬리는 모두 한 자리에서 같이 따라오고, 문 뒤 빨리 걷히되 목은 남는다.
func tail_p(i: int, h: float, t: float) -> float:
	var tail := clampf((t - braid.late * (n - 1)) / data.sweep_time - braid.body_len, 0.0, maxf(h - braid.keep_len, 0.0))
	if burst_px > 0.0:  # 꼬리가 앞으로 딸려 가며 몸째 터진다
		return lerpf(tail, maxf(tail, h - braid.burst_keep), clampf((t - last_bite()) / maxf(braid.burst_time, 0.001), 0.0, 1.0))
	var neck := maxf(h - head_px().x * braid.neck_k / run_px(), 0.0)
	return lerpf(tail, maxf(tail, neck), clampf((t - last_bite()) / maxf(braid.gone - braid.split, 0.001), 0.0, 1.0))


## 부서지는 용: i째 용의 몸 자리 v(꼬리 0 ~ 머리 1)가 문 뒤 바깥으로 나간 거리(px). 빨리 튀고 끝에서 느려진다.
func burst_at(i: int, v: float) -> float:
	if burst_px <= 0.0 or _t <= last_bite():
		return 0.0
	var q := minf((_t - last_bite()) / maxf(braid.burst_time, 0.001), 1.0)
	return burst_px * (1.0 - (1.0 - q) * (1.0 - q)) * lerpf(braid.burst_near, 1.0, 0.5 + 0.5 * cos((1.0 - v) * braid.burst_wave + i * 1.7 * (1.0 - v)))


## 길 비율 1의 길이(px).
func run_px() -> float:
	return half * 2.0 * (reach - body_px()) * braid.run_k


## i째 머리가 h까지 갔을 때 몸 자리 p (center 기준). h를 안 주면 머리 자리. 길이 끝을 조금 넘어가도 그대로 이어진다.
func strand_at(i: int, p: float, h: float = -1.0) -> Vector2:
	return _path(i, p, p, 0, p if h < 0.0 else h)[0]


## i째 용의 길을 from부터 to까지 segs마디로 (용마다 안 바뀌는 값은 한 번만 계산한다).
## 한 밧줄처럼 같은 간격으로 감기다가, 마지막 part 동안 풀려 머리마다의 자리로 갈라진다.
func _path(i: int, from: float, to: float, segs: int, h: float) -> PackedVector2Array:
	var join := braid.join if segs > 0 else 0.0  # 몸을 그릴 때만: from이 꼬리
	var amp := swing()
	var r := reach - amp - body_px() * 0.5  # 꼬임의 바깥 끝 = 닿는 끝
	var low := maxf(r * data.rise_from, braid.start_out)  # 12-27: 영웅 몸 한가운데가 아니라 몸 밖에서 나온다
	var tall := head_px().y
	var amp_out := minf(tall * braid.lane_k * 0.5 * (n - 1), reach * braid.spread_k * 0.5)  # 12-28: 반지름으로 벌어지는 폭은 닿는 끝의 spread_k 안 (안쪽 머리가 영웅 얼굴·뒤로 안 감)  # 무는 순간: 머리들이 나란히, 맨 바깥은 닿는 끝을 조금 넘어
	var out := reach + tall * braid.out_k - amp_out + amp_out * sin(YiBraidData.at(braid.ang, n, i))
	var rise := maxf(data.rise, 0.001)
	var part := maxf(braid.part, 0.001)
	var from_part := end_of(i) - part
	var at := PackedVector2Array()
	for k in segs + 1:
		var p := lerpf(from, to, float(k) / maxi(segs, 1))
		var up := smoothstep(0.0, 1.0, p / rise)
		var sway := maxf(up, braid.start_sway)  # 처음부터 마리끼리 맞은편에서 갈라진다 (둘 180도, 셋 120도, 넷 90도)
		var near := lerpf(braid.tight, 1.0, smoothstep(0.0, 1.0, (h - p) / braid.tight_len))
		if join > 0.0:
			near *= smoothstep(0.0, 1.0, (p - from) / join)
		var rad := lerpf(lerpf(low, r, up) + amp * sway * near * sin(wind(i, p)), out, smoothstep(0.0, 1.0, (p - from_part) / part))
		at.append(Vector2.from_angle(dir.angle() + side * lerpf(-half, half, p)) * rad)
	return at


## 길 p에서 i째 가닥이 감긴 각(라디안): 마리끼리 늘 같은 간격이라 앞뒤로 고르게 번갈아 지나간다. cos = 깊이 (1 = 맨 앞).
func wind(i: int, p: float) -> float:
	return TAU * (YiBraidData.of(braid.turns, n) * (1.0 - p) + float(i) / n)


## 머리 길을 묻는 곳(정점 박자·변형)에는 맨 앞 용의 길을 준다.
func point(p: float) -> Vector2:
	return strand_at(0, minf(p, 1.0) * end_of(0))


func _draw() -> void:
	var col := data.tint
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var order := PackedInt32Array()
	var w := body_px()
	var run := run_px()
	var q := gather_q() if not line.is_empty() else 0.0
	var m := smoothstep(0.0, braid.merge_at, q)
	w = lerpf(w, braid.bite_body, smoothstep(0.2, 1.0, q))
	for i in n:
		var h := strand_p(i, _t)
		if h <= 0.0:
			continue
		var tail := tail_p(i, h, tail_t())
		var way := _path(i, tail, h, BODY_SEGS, h)  # 자리는 마디마다 한 번만 계산하고, 방향은 이웃 마디로 잰다
		if burst_px > 0.0 and _t > last_bite():
			for k in way.size():
				way[k] += way[k].normalized() * burst_at(i, float(k) / BODY_SEGS)
		var long := (h - tail) * run
		if not line.is_empty():
			way = _gathered(i, way)
			var real := 0.0
			for k in BODY_SEGS:
				real += way[k].distance_to(way[k + 1])
			long = lerpf(long, real, m)
		for k in BODY_SEGS + 1:
			var v := float(k) / BODY_SEGS
			var p := lerpf(tail, h, v)
			var at := way[k]
			var tan := (way[mini(k + 1, BODY_SEGS)] - way[maxi(k - 1, 0)]).normalized()
			var nn := Vector2(-tan.y, tan.x) * side * w * 0.5 * lerpf(braid.tail_w, 1.0, minf(v * 3.0, 1.0))
			var u := skin_u((1.0 - v) * long, w, long / BODY_SEGS)
			pts.append(at - nn)
			pts.append(at + nn)
			uvs.append(Vector2(u, float(i) + 0.01))  # y의 정수 몫 = 가닥 번호 (셰이더 strands)
			uvs.append(Vector2(u, float(i) + 0.99))
			var front := lerpf(cos(wind(i, p)), cos(weave(i, v)), m) * 0.5 + 0.5
			var c := col * lerpf(lerpf(braid.shade, 1.0, front), 1.0, smoothstep(0.5, 0.95, q))
			c.a = col.a
			cols.append(c)
			cols.append(c)
			if k > 0:  # 깊이(위) + 꼭짓점 번호(아래)를 한 수에 담아 정렬
				order.append((int(front * 2000.0) << 10) | (pts.size() - 4))
	if order.is_empty():
		return
	order.sort()
	var idx := PackedInt32Array()
	for o in order:
		var a := o & 1023
		idx.append_array([a, a + 1, a + 2, a + 1, a + 3, a + 2])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(),
		PackedFloat32Array(), data.body_tex.get_rid())
	_heads(self, false)


## up인 머리만 (또는 아닌 머리만) on에 그린다. 뒤에 선 머리가 위 (앞 머리의 목 위로 얼굴이 보여 셀 수 있게).
func _heads(on: Node2D, up: bool) -> void:
	for k in n:
		var i := k if line.is_empty() else n - 1 - k  # 모일 때는 앞장선 머리 하나가 맨 위에 남는다
		if over(i, _t) == up:
			_head(on, i, data.tint)


## i째 머리가 보는 쪽(라디안): 가는 동안은 길의 방향, 물 때는 모두의 앞에서 부채처럼 벌어진 쪽 (바깥 머리는 바깥, 안쪽은 안쪽).
func head_turn(i: int, h: float) -> float:
	var way := (strand_at(i, h + 0.01, h) - strand_at(i, h - 0.01, h)).angle()
	var ahead := dir.angle() + side * (half + PI * 0.5) - side * deg_to_rad(YiBraidData.of(braid.bite_fan, n)) * sin(YiBraidData.at(braid.ang, n, i))
	return lerp_angle(way, ahead, smoothstep(0.3, 1.0, (h - end_of(i) + braid.lunge) / maxf(braid.lunge, 0.001)))


## 머리 그림 네 모서리 (그대로: 변환은 draw_set_transform이 한다).
static func quad(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _head(on: Node2D, i: int, col: Color) -> void:
	var h := strand_p(i, _t)
	if h <= 0.0:
		return
	var at := strand_at(i, h)
	at += at.normalized() * burst_at(i, 1.0)
	var turn := head_turn(i, h)
	var s := head_px() * lerpf(0.5, 1.0, clampf(h / maxf(data.rise, 0.001), 0.0, 1.0))
	if not line.is_empty():
		var q := gather_q()
		if i > 0 and q > braid.merge_at + 0.1:  # 앞장선 머리 뒤로 다 숨었다
			return
		var m := smoothstep(0.0, braid.merge_at, q)
		at = at.lerp(line_at(lunge_u(q)), m)
		turn = lerp_angle(turn, line_way(lunge_u(q)).angle(), m)
		s = s.lerp(data.head_size * braid.bite_head, smoothstep(0.2, 1.0, q)) if i == 0 else s * lerpf(1.0, 0.6, m)
	on.draw_set_transform(at, turn - data.head_angle * side, Vector2(braid.head_x[i % 4], side * braid.head_y[i % 4]))
	if data.head_rim.a > 0.0:
		var o := s * data.head_rim_size
		on.draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck - (o.x - s.x) * 0.5, -o.y * 0.5), o), false,
			Color(data.head_rim, data.head_rim.a * col.a))
	if i == 0 or material == null:
		on.draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck, -s.y * 0.5), s), false, col)
	else:  # 둘째부터는 색표 가닥 번호를 UV에 실어 같은 그림에 다른 색 (셰이더 strands)
		var r := Rect2(Vector2(-s.x * data.head_neck, -s.y * 0.5), s)
		var pts := quad(r)  # 위 draw_set_transform이 이미 걸려 있다: 모서리를 또 곱하면 머리가 두 배로 밀려 목에서 떨어진다 (12-28)
		var uvs := PackedVector2Array([Vector2(0, i + 0.01), Vector2(1, i + 0.01), Vector2(1, i + 0.99), Vector2(0, i + 0.99)])
		RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), PackedInt32Array([0, 1, 2, 0, 2, 3]), pts, PackedColorArray([col, col, col, col]), uvs, PackedInt32Array(),
			PackedFloat32Array(), data.head_tex.get_rid())
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
