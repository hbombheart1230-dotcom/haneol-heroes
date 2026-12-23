class_name HeroKnockFx
extends Node2D
## 영웅 날아감·뜸 그림 (HeroKnock 상태를 보고, 값은 HeroKnockData): 날아가는 길 먹 자취(붓 획), 벽 박힘 먹 튐, 착지 먹 먼지,
## 몸 띄우기·내려찍힌 몸 눌림(그림자는 땅에 — PlayerViewDraw가 위로 옮긴 몫을 뜬 것으로 본다)와 쓰러진 자세(날아간 쪽으로 눕기 → 일어남).
## PlayerGroundFx 아래(영웅 몸 아래 칸)에 붙는다 → 실제 판에서만. 그림만 — 판정·이동은 HeroKnock/HeroKnockRun.
## 그리기: 자취 획 몇 개 + 튐·먼지 한 장씩, 날거나 자국이 남은 동안만 (평소엔 그리지 않음).

var player: Player
var data: HeroKnockData
## [자리, 각, 나이, 종류(0 자취·1 튐·2 먼지), 크기 배율, 위 칸(무대 소품 위)]
var _marks: Array = []
var _seen := Vector3i(-1, -1, -1)
var _last_stamp := Vector2.INF
var _lift := 0.0  # 지금 PlayerView.position.y에서 빼 둔 몫
var _rot := 0.0  # 지금 PlayerView.rotation에 둔 몫
var _rise := 99.0
var _sq := Vector2.ONE  # 지금 PlayerView.scale에 둔 눌림
var _st := Vector2.ZERO  # 지금 PlayerView에 둔 늘어남 (쪽 × (배 - 1), 0 = 없음)
var _side := 1.0
var _top: Node2D


func _ready() -> void:
	if data == null:
		data = HeroKnockData.get_default()
	top_level = true  # 자국은 땅에 남는다 (영웅을 따라가지 않게)
	z_index = -1


func _view() -> Node2D:
	return player.get_node_or_null("PlayerView") as Node2D if is_instance_valid(player) else null


func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED or what == NOTIFICATION_EXIT_TREE:
		_pose(0.0, 0.0)
		_squash(Vector2.ONE)
		_stretch(Vector2.ZERO)


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player):
		return
	var k := player.knock
	var now := Vector3i(k.starts, k.walls, k.lands)
	if _seen.x < 0:
		_seen = now
	if now.x != _seen.x:
		_on_start(k)
	if now.y != _seen.y:
		var wall := player.global_position - k.dir() * player.body_radius  # 튕겨 나오는 쪽 반대 = 벽
		var edge := k.kind == HeroKnockData.Knock.EDGE
		_add(wall, k.dir().angle(), 1, data.edge_splat_mult if edge else 1.0, edge)  # 화면 끝·밀치기 꽝: 먹 튐은 소품 위 칸 (몸 아래면 가려짐)
		if edge:
			_add(wall, 0.0, 2, data.edge_splat_mult * 0.8)  # 화면 끝 꽝: 먹 튐 아래로 먹물이 번진다 (두 단계)
	if now.z != _seen.z and k.kind != HeroKnockData.Knock.SLAM:  # 내려찍힘의 먼지는 눌리는 순간에
		_add(player.global_position, 0.0, 2)
		if k.kind == HeroKnockData.Knock.LAUNCH:
			Feedback.shake(data.land_shake)
	_seen = now
	if k.flying() and (k.kind == HeroKnockData.Knock.FLY or k.kind == HeroKnockData.Knock.EDGE or k.kind == HeroKnockData.Knock.PUSH) and (_last_stamp == Vector2.INF or player.global_position.distance_to(_last_stamp) >= data.trail_gap):
		_last_stamp = player.global_position
		_add(player.global_position, k.dir().angle(), 0)
	_tick_pose(k, delta)
	_age(delta)


func _on_start(k: HeroKnock) -> void:
	_last_stamp = Vector2.INF
	_rise = 99.0
	var dx := k.dir().x
	_side = signf(dx) if absf(dx) > 0.15 else 1.0
	if k.kind == HeroKnockData.Knock.SLAM:
		_add(player.global_position, 0.0, 2)
		Feedback.shake(data.land_shake)


## 몸: 날기 동안 띄움, 쓰러진 동안 날아간 쪽으로 눕고, 일어날 때 rise_time초에 돌아온다.
func _tick_pose(k: HeroKnock, delta: float) -> void:
	var lie := deg_to_rad(data.edge_tilt_deg if k.kind == HeroKnockData.Knock.EDGE else data.down_deg) * _side  # 화면 끝: 눕지 않고 휘청
	var v := _view()
	if v != null and v.has_method(&"knock_posed") and bool(v.call(&"knock_posed")):
		lie = 0.0  # 3D 몸은 제 동작으로 눕는다 (HeroKnockPose)
		_stretch(stretch_at(k, data))
	_squash(squash_at(k, data))
	if k.active():
		var u := k.progress()
		var rot := lie * smoothstep(0.55, 1.0, u) if k.flying() else lie
		_rise = 0.0
		_pose(k.lift(), rot)
	elif _rise < data.rise_time and not k.teched():
		_rise += delta
		_pose(0.0, lie * (1.0 - clampf(_rise / maxf(data.rise_time, 0.001), 0.0, 1.0)))
	else:
		_rise = 99.0
		_pose(0.0, 0.0)


## 날아가는 쪽 × (늘어난 배 - 1) (순수 계산): 첫 stretch_time초 그대로, 그 뒤 stretch_fade초에 풀린다. 벽에 튕기면 없음.
static func stretch_at(k: HeroKnock, d: HeroKnockData) -> Vector2:
	if not k.flying() or k.held() or k.bounced() or k.kind != HeroKnockData.Knock.FLY or d.stretch <= 1.0:
		return Vector2.ZERO
	var u := clampf((k.since_start() - d.stretch_time) / maxf(d.stretch_fade, 0.001), 0.0, 1.0)
	return k.fly_dir() * (d.stretch - 1.0) * (1.0 - u)


## 그 쪽으로만 늘인다 (넓이는 그대로 = 가로지르는 쪽은 가늘게).
func _stretch(s: Vector2) -> void:
	var v := _view()
	if s == _st or v == null:
		return
	_st = s
	if s == Vector2.ZERO:
		v.transform = Transform2D(0.0, v.position)
		return
	var a := s.angle()
	var k := 1.0 + s.length()
	var m := Transform2D(a, Vector2.ZERO) * Transform2D(0.0, Vector2(k, 1.0 / k), 0.0, Vector2.ZERO) * Transform2D(-a, Vector2.ZERO)
	m.origin = v.position
	v.transform = m


## 내려찍힌 몸 크기 (발 자리 고정, 순수 계산): 맞자마자 납작, squash_hold초 버티고 squash_pop까지 튀었다가 제 크기로.
static func squash_at(k: HeroKnock, d: HeroKnockData) -> Vector2:
	if not k.active() or k.kind != HeroKnockData.Knock.SLAM:
		return Vector2.ONE
	var t := k.since_start() - d.squash_hold
	if t < d.squash_back:
		return d.squash.lerp(d.squash_pop, smoothstep(0.0, d.squash_back, t))
	return d.squash_pop.lerp(Vector2.ONE, smoothstep(0.0, d.pop_back, t - d.squash_back))


func _squash(s: Vector2) -> void:
	var v := _view()
	if s == _sq or v == null:
		return
	v.scale *= s / _sq
	_sq = s


## PlayerView에 더하고 빼서 건다 (몸 움직임·구역 넘기·움찔이 같은 자리를 써도 틀어지지 않게).
func _pose(lift: float, rot: float) -> void:
	var v := _view()
	if v == null:
		_lift = 0.0
		_rot = 0.0
		return
	if lift != _lift:
		v.position.y += _lift - lift
		_lift = lift
	if rot != _rot:
		v.rotation += rot - _rot
		_rot = rot


func _add(at: Vector2, ang: float, kind: int, scale: float = 1.0, top: bool = false) -> void:
	_marks.append([at, ang, 0.0, kind, scale, top])
	queue_redraw()
	if top:
		_top_layer().queue_redraw()


## 위 칸 (z 위, 판정 없음): 벽 박힘 먹 튐을 무대 소품·영웅 위에 그린다. 처음 쓸 때 만든다.
func _top_layer() -> Node2D:
	if _top == null:
		_top = Node2D.new()
		_top.z_index = data.top_z
		_top.draw.connect(func() -> void: _paint(_top, true))
		add_child(_top)
	return _top


func _age(delta: float) -> void:
	if _marks.is_empty():
		return
	var keep: Array = []
	for m in _marks:
		m[2] += delta
		if m[2] < (data.trail_life if int(m[3]) == 0 else data.mark_life):
			keep.append(m)
	_marks = keep
	queue_redraw()
	if _top:
		_top.queue_redraw()


func mark_count() -> int:
	return _marks.size()


func _draw() -> void:
	_paint(self, false)


func _paint(c: CanvasItem, top: bool) -> void:
	for m in _marks:
		if bool(m[5]) != top:
			continue
		var kind := int(m[3])
		var life := data.trail_life if kind == 0 else data.mark_life
		var a := 1.0 - clampf(float(m[2]) / maxf(life, 0.001), 0.0, 1.0)
		var tex: Texture2D = data.trail_tex if kind == 0 else (data.splat_tex if kind == 1 else data.dust_tex)
		if tex == null:
			continue
		var col := data.ink
		col.a *= a
		var w := data.trail_gap * 1.6 if kind == 0 else (data.splat_size if kind == 1 else data.dust_size * (1.0 + 0.4 * (1.0 - a)))
		w *= float(m[4])
		var h := data.trail_width if kind == 0 else (w if kind == 1 else w * 0.42)
		var rot := float(m[1]) if kind != 2 else 0.0
		c.draw_set_transform(m[0] as Vector2, rot)
		c.draw_texture_rect(tex, Rect2(-w * 0.5, -h * 0.5, w, h), false, col)
	c.draw_set_transform(Vector2.ZERO)
