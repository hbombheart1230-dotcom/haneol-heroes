class_name HeroCcReact
extends Node2D
## 영웅 제어 B0 "보이게" (사용자 12-08): 끌기·밀치기·묶기·느린 화살이 걸리는 순간 몸이 붓처럼 '움찔' (발 축으로 기울었다 돌아옴)
## + 둔탁한 소리, 묶인 동안 발밑에 먹 그물 붓 획. 그림·소리만 — 판정·이동은 그대로 (값은 HeroCcFeelData, show 끔 = 지금 게임).
## PlayerGroundFx 아래(영웅 몸 아래 칸)에 붙는다 → 실제 판에서만 (시뮬·시험 판에는 없다).
## 제어가 걸린 것은 CcGuard.taken이 늘어난 것으로 안다 (제어를 거는 곳마다 고치지 않게).
## 맞는 순간 움찔 (HurtFeelData, 12-08): Player.hurt_beat.count가 늘면 맞은 반대쪽으로 기울며 그림이 살짝 물러난다.
## 둘이 같은 몸 기울기를 쓰므로 한 곳(여기)에서만 건다 — 제어 움찔이 같이 오면 제어 쪽이 이긴다.

const NET_FADE := 0.12

var player: Player
var data: HeroCcFeelData
var _seen := -1
var _seen_hurt := -1
var _deg := 0.0
var _time := 0.1
var _kick := Vector2.ZERO  # 움찔로 그림이 물러난 거리 (지금 더해 둔 값)
var _kick_px := Vector2.ZERO
var _t := 99.0
var _sign := 1.0
var _leaning := false
var _net_a := 0.0
var _wind_on := false  # 필살 길막기 돌풍 (HeroHinder.lean): 걸리는 순간 바람 쪽으로 한 번 기욺 (12-22 구루시마 태풍)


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
		_seen_hurt = player.hurt_beat.count
	if player.knock.active():  # 날아감·뜸 동안 몸은 HeroKnockFx가 맡는다 (움찔은 건너뜀)
		_seen = g.taken
		_seen_hurt = player.hurt_beat.count
		_stop_lean()
		return
	var wl := player.hinder.lean() if player.hinder else Vector2.ZERO
	if (wl.x > 0.0) != _wind_on:
		_wind_on = wl.x > 0.0
		if _wind_on:
			_start_wind(player.hinder.lean_dir(), wl, player.hinder.lift())
	if player.hurt_beat.count != _seen_hurt:
		_seen_hurt = player.hurt_beat.count
		_start_hurt(player.hurt_beat.dir)
	if not data.show:
		_seen = g.taken
		_tick_lean(delta)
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
	_deg = data.lean_deg
	_time = data.lean_time
	_kick_px = Vector2.ZERO
	if data.sfx != &"" and Feedback.instance:
		Feedback.instance.play(data.sfx, 0.08, data.sfx_pitch)


## 돌풍 시작: 바람 쪽(dir)으로 lean.x도 기울었다 lean.y초에 돌아온다 (소리 없음 — 돌풍 소리는 PilsalHindranceRun).
func _start_wind(dir: Vector2, lean: Vector2, lift: float = 0.0) -> void:
	_sign = signf(dir.x) if absf(dir.x) > 0.2 else (-signf(player.facing.x) if absf(player.facing.x) > 0.01 else 1.0)
	_t = 0.0
	_deg = lean.x
	_time = maxf(lean.y, 0.05)
	_kick_px = Vector2(0.0, -lift)  # 큰 밀기: 날리듯 떠올랐다 내려옴


## 맞은 순간 움찔: 맞은 반대쪽(dir)으로 기울고 그림이 flinch_px 물러났다 돌아온다 (그림만, 밀림은 HurtBeat).
func _start_hurt(dir: Vector2) -> void:
	if _t < _time and _kick_px == Vector2.ZERO:
		return  # 제어 움찔이 이미 기울이는 중
	var h := HurtFeelData.get_default()
	if h.flinch_time <= 0.0:
		return
	_sign = signf(dir.x) if absf(dir.x) > 0.2 else (-signf(player.facing.x) if absf(player.facing.x) > 0.01 else 1.0)
	_t = 0.0
	var k := player.hurt_beat.flinch_k  # 안 밀림 영웅은 짧게 (HurtPoiseData.flinch_mult)
	_deg = h.flinch_deg * k
	_time = h.flinch_time * k
	_kick_px = dir * h.flinch_px * k


func _tick_lean(delta: float) -> void:
	if _t >= _time:
		_stop_lean()
		return
	_t += delta
	var v := _view()
	if v == null:
		return
	var k := sin(PI * clampf(_t / maxf(_time, 0.001), 0.0, 1.0))
	v.rotation = _sign * deg_to_rad(_deg) * k
	var kick := _kick_px * k
	v.position += kick - _kick  # 더하고 빼기 (몸 움직임·구역 넘기가 같은 자리를 써도 틀어지지 않게, BodyMotion과 같은 방식)
	_kick = kick
	_leaning = true


func _stop_lean() -> void:
	_t = 99.0
	if _leaning:
		var v := _view()
		if v:
			v.rotation = 0.0
			v.position -= _kick
		_kick = Vector2.ZERO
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
