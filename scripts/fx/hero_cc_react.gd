class_name HeroCcReact
extends Node2D
## 영웅 제어 B0 "보이게" (사용자 12-08): 끌기·밀치기·묶기·느린 화살이 걸리는 순간 몸이 붓처럼 '움찔' (발 축으로 기울었다 돌아옴)
## + 둔탁한 소리, 묶인 동안 발밑에 먹 그물 붓 획. 그림·소리만 — 판정·이동은 그대로 (값은 HeroCcFeelData, show 끔 = 지금 게임).
## PlayerGroundFx 아래(영웅 몸 아래 칸)에 붙는다 → 실제 판에서만 (시뮬·시험 판에는 없다).
## 제어가 걸린 것은 CcGuard.taken이 늘어난 것으로 안다 (제어를 거는 곳마다 고치지 않게).

const NET_FADE := 0.12

var player: Player
var data: HeroCcFeelData
var _seen := -1
var _t := 99.0
var _sign := 1.0
var _leaning := false
var _net_a := 0.0


func _ready() -> void:
	if data == null:
		data = HeroCcFeelData.get_default()


## 판이 멈추면 (결과 화면 등) 기운 채 남지 않게.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PAUSED:
		_stop_lean()


func _view() -> Node2D:
	return player.get_node_or_null("PlayerView") as Node2D if is_instance_valid(player) else null


func _process(delta: float) -> void:
	if player == null or not is_instance_valid(player) or player.cc_guard == null:
		return
	var g := player.cc_guard
	if _seen < 0:
		_seen = g.taken  # 붙기 전에 걸린 것은 지나간 일
	if not data.show:
		_seen = g.taken
		_stop_lean()
		if _net_a > 0.0:
			_net_a = 0.0
			queue_redraw()
		return
	if g.taken != _seen:
		_seen = g.taken
		_start(g)
	_tick_lean(delta)
	var want := 1.0 if g.rooted() else 0.0
	var a := move_toward(_net_a, want, delta / NET_FADE) if want < _net_a else want
	if a != _net_a or a > 0.0:
		_net_a = a
		queue_redraw()


## 걸린 순간: 끌리는 쪽으로 기울고 (끌림 없으면 보는 쪽 반대 = 뒤로 젖힘) 둔탁한 소리.
func _start(g: CcGuard) -> void:
	var dir := g.pull_dir()
	if dir == Vector2.ZERO:
		dir = -player.facing
	_sign = signf(dir.x) if absf(dir.x) > 0.2 else (-signf(player.facing.x) if absf(player.facing.x) > 0.01 else 1.0)
	_t = 0.0
	if data.sfx != &"" and Feedback.instance:
		Feedback.instance.play(data.sfx, 0.08, data.sfx_pitch)


func _tick_lean(delta: float) -> void:
	if _t >= data.lean_time:
		_stop_lean()
		return
	_t += delta
	var v := _view()
	if v == null:
		return
	var k := sin(PI * clampf(_t / maxf(data.lean_time, 0.001), 0.0, 1.0))
	v.rotation = _sign * deg_to_rad(data.lean_deg) * k
	_leaning = true


func _stop_lean() -> void:
	_t = 99.0
	if _leaning:
		var v := _view()
		if v:
			v.rotation = 0.0
		_leaning = false


## 지금 기운 각 (라디안, 시험용).
func lean() -> float:
	var v := _view()
	return v.rotation if v else 0.0


func net_alpha() -> float:
	return _net_a


## 묶인 동안 발밑 먹 그물: 붓 획 몇 개를 엇갈려 눌러 깐다 (한 그림, 한 번에 그림).
func _draw() -> void:
	if _net_a <= 0.0 or data.net_tex == null or not is_instance_valid(player):
		return
	var tex := data.net_tex
	var sz := tex.get_size()
	var h := data.net_len * sz.y / maxf(sz.x, 1.0)
	var at := to_local(player.global_position) + Vector2(0, player.body_radius * 0.5)
	var col := data.net_color
	col.a *= _net_a
	var n := maxi(data.net_strokes, 1)
	for i in n:
		var ang := PI * float(i) / float(n) + 0.3
		draw_set_transform_matrix(Transform2D(0.0, Vector2(1.0, data.net_flat), 0.0, at) * Transform2D(ang, Vector2.ZERO))
		draw_texture_rect(tex, Rect2(-data.net_len * 0.5, -h * 0.5, data.net_len, h), false, col)
	draw_set_transform_matrix(Transform2D.IDENTITY)
