class_name YiDragonBraid
extends InkDragonFx
## 해룡참 많이 (32): 용 둘~넷이 큰 용의 길을 가운데 줄로 서로 감기며 나아가다, 끝에서 갈라져 하나씩 문다. 마리 수 = 머리 수.
## 그림은 큰 용의 머리·몸 그대로. 몸은 모두 삼각형 묶음 하나에 깊이 차례로 담아 앞뒤로 번갈아 지나간다 (그리기 1), 머리는 그 위에.
## 0장(한 마리)은 InkDragonFx 그대로. 피해는 예전 곁 용과 같은 수·같은 크기이고, 때만 무는 틀에 맞춘다.

const BODY_SEGS := 14

var braid: YiBraidData
var n: int = 2
var all_at_once: bool = false  ## 넷째 장: 네 머리가 한꺼번에
var _over: Node2D  ## 무는 머리만 그리는 위층


## 용 묶음과 그 피해. s.beats가 둘 이상일 때만.
static func play(s: HaeryongSkill, ctx: SkillContext, center: Vector2, dir: Vector2) -> YiDragonBraid:
	var b := YiBraidData.get_default()
	var fx := YiDragonBraid.new()
	fx.braid = b
	fx.n = clampi(s.beats, 2, b.most)
	fx.all_at_once = s.beats > b.most
	for i in range(1, s.beats):
		s.rib_hit(ctx, center, dir, fx.bite_at(i), fx.all_at_once and i == s.beats - 1)
	if fx.all_at_once:
		TickDelay.after(ctx.player, b.bite_all, func() -> void: Feedback.shake(b.shake_all))
	if InkDragonFx.spawn(ctx, YiFinisherFrame.get_default().clean_dragon, center, dir, s.fan_reach() + s.ring_edge_px, s.fan_deg(), s.vfx_level, fx) == null:
		fx.free()
		return null
	fx.body_in = 0.001  # 몸은 길이가 자라며 그어진다 (띠 그림 칠함은 다 보임)
	fx._over = Node2D.new()
	fx._over.z_as_relative = false
	fx._over.z_index = b.over_z
	fx._over.use_parent_material = true
	fx.add_child(fx._over)
	fx._over.draw.connect(fx._heads.bind(fx._over, true))
	return fx


func _process(delta: float) -> void:
	super(delta)
	if _over:
		_over.queue_redraw()


## i째 머리가 지금 적 위에 있는가 (무는 순간 앞뒤만).
func over(i: int, t: float) -> bool:
	return t >= bite_at(i) - braid.over_before and t < bite_at(i) + braid.over_after


func _col() -> Color:
	return Color(data.tint, data.tint.a * clampf((life() - _t) / maxf(braid.fade, 0.001), 0.0, 1.0))


## i째 용이 무는 시각(초).
func bite_at(i: int) -> float:
	return braid.bite_all if all_at_once else braid.bite[mini(i, braid.bite.size() - 1)]


func life() -> float:
	return bite_at(n - 1) + braid.hold + braid.fade


## i째 용이 꼬임에서 갈라지는 자리 (길 비율).
func exit_p(i: int) -> float:
	return maxf(1.0 - braid.out_len * 0.5 - YiBraidData.of(braid.gap, n) * i, 0.08)


## t초에 i째 머리가 간 길. 음수 = 아직 안 나옴. 갈라진 뒤에는 머리를 쳐들었다가 무는 시각에 끝에 닿는다.
func strand_p(i: int, t: float) -> float:
	var from := braid.late * i
	var e := exit_p(i)
	var p := (t - from) / maxf(data.sweep_time, 0.001)
	if p <= e:
		return p
	var te := from + e * data.sweep_time
	var q := clampf((t - te) / maxf(bite_at(i) - te, 0.001), 0.0, 1.0)
	return e + braid.out_len * (0.55 * q + 0.45 * q * q * q)


## i째 용의 길 (center 기준).
func strand_at(i: int, p: float) -> Vector2:
	var e := exit_p(i)
	var q := clampf((p - e) / maxf(braid.out_len, 0.001), 0.0, 1.0)
	var w := data.body_width * size_k * YiBraidData.of(braid.body_k, n)
	var amp := YiBraidData.of(braid.swing_px, n)
	var r := reach - amp - w * 0.5  # 꼬임의 바깥 끝 = 닿는 끝
	var up := smoothstep(0.0, 1.0, p / maxf(data.rise, 0.001))
	var rad := lerpf(r * data.rise_from, r, up) + amp * up * sin(_turn(i, p))
	var out := maxf(reach * braid.out_k - data.head_size.x * size_k * YiBraidData.of(braid.head_k, n) * (1.0 - data.head_neck), r)
	rad = lerpf(rad, out, q * q)  # 끝에서 바깥을 향한다
	var ap := minf(p, e) + braid.out_len * (q - q * q * 0.5)
	return Vector2.from_angle(dir.angle() + side * lerpf(-half, half, ap)) * rad


func _turn(i: int, p: float) -> float:
	return TAU * (braid.turns * p + float(i) / n + braid.phase[i % braid.phase.size()])


## 머리 길을 묻는 곳(정점 박자·변형)에는 맨 앞 용의 길을 준다.
func point(p: float) -> Vector2:
	return strand_at(0, minf(p, 1.0) * (exit_p(0) + braid.out_len))


func _draw() -> void:
	var col := _col()
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var order := PackedInt32Array()
	var w := data.body_width * size_k * YiBraidData.of(braid.body_k, n)
	var run := half * 2.0 * (reach - w) * 1.15  # 길 비율 1의 길이(px), 감기는 몫 1.15
	for i in n:
		var h := strand_p(i, _t)
		if h <= 0.0:
			continue
		var tail := clampf((_t - braid.late * i) / data.sweep_time - braid.body_len, 0.0, maxf(h - braid.keep_len, 0.0))
		for k in BODY_SEGS + 1:
			var v := float(k) / BODY_SEGS
			var p := lerpf(tail, h, v)
			var at := strand_at(i, p)
			var tan := (strand_at(i, p + 0.01) - strand_at(i, p - 0.01)).normalized()
			var nn := Vector2(-tan.y, tan.x) * side * w * 0.5 * lerpf(0.3, 1.0, minf(v * 3.0, 1.0))
			var u := skin_u((h - p) * run, w)
			pts.append(at - nn)
			pts.append(at + nn)
			uvs.append(Vector2(u, 0.0))
			uvs.append(Vector2(u, 1.0))
			cols.append(col)
			cols.append(col)
			if k > 0:  # 깊이(위) + 꼭짓점 번호(아래)를 한 수에 담아 정렬
				order.append((int((cos(_turn(i, p)) + 1.0) * 1000.0) << 10) | (pts.size() - 4))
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


## up인 머리만 (또는 아닌 머리만) on에 그린다. 앞선 머리가 맨 위.
func _heads(on: Node2D, up: bool) -> void:
	for i in range(n - 1, -1, -1):
		if over(i, _t) == up:
			_head(on, i, _col())


func _head(on: Node2D, i: int, col: Color) -> void:
	var h := strand_p(i, _t)
	if h <= 0.0:
		return
	var tan := strand_at(i, h + 0.01) - strand_at(i, h - 0.01)
	on.draw_set_transform(strand_at(i, h), tan.angle() - data.head_angle * side, Vector2(1.0, side))
	var s := data.head_size * size_k * YiBraidData.of(braid.head_k, n) * lerpf(0.5, 1.0, clampf(h / maxf(data.rise, 0.001), 0.0, 1.0))
	if data.head_rim.a > 0.0:
		var o := s * data.head_rim_size
		on.draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck - (o.x - s.x) * 0.5, -o.y * 0.5), o), false,
			Color(data.head_rim, data.head_rim.a * col.a))
	on.draw_texture_rect(data.head_tex, Rect2(Vector2(-s.x * data.head_neck, -s.y * 0.5), s), false, col)
	on.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
