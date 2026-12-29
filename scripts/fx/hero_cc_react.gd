class_name HeroCcReact
extends Node2D
## 영웅 제어 B0 "보이게" (사용자 12-08): 끌기·밀치기·묶기·느린 화살이 걸리는 순간 몸이 붓처럼 '움찔' (발 축으로 기울었다 돌아옴)
## + 둔탁한 소리, 묶인 동안 발밑에 먹 그물 붓 획. 그림·소리만 — 판정·이동은 그대로 (값은 HeroCcFeelData, show 끔 = 지금 게임).
## PlayerGroundFx 아래(영웅 몸 아래 칸)에 붙는다 → 실제 판에서만 (시뮬·시험 판에는 없다).
## 제어가 걸린 것은 CcGuard.taken이 늘어난 것으로 안다 (제어를 거는 곳마다 고치지 않게).
## 맞는 순간 움찔 (HurtFeelData, 12-08): Player.hurt_beat.count가 늘면 맞은 반대쪽으로 기울며 그림이 살짝 물러난다.
## 둘이 같은 몸 기울기를 쓰므로 한 곳(여기)에서만 건다 — 제어 움찔이 같이 오면 제어 쪽이 이긴다.

const NET_FADE := 0.12
## 몸짓이 가장 깊은 때 (걸린 시간의 몫, sin(PI·u^0.55)의 꼭대기): 버티는 동안 여기 머문다.
const HOLD_AT := 0.284
## 눈보라에 버티는 몸짓 (HeroBlow.Style 밖의 번호): 바람 쪽으로 기울고 무릎은 조금만 — 내려찍힌 무릎(SLAM)은 오래 머물면 발이 떠 보인다.
const BRACE := 99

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
var _style: int = HeroBlow.Style.PLAIN
var _dir := Vector2.ZERO  # 적장 타에 밀리는 쪽 · 끌리는 쪽
var _k := 1.0  # 움찔 곱 (안 밀림 영웅)
var _posed := false  # 3D 몸짓을 걸어 둔 동안
var _drag := false  # 적 쪽으로 끌려가는 중: 다 끌려올 때까지 그쪽으로 기운 채
var _net_a := 0.0
var _was_bound := false
var _flung := false  # 떠서 날아가는 중 (큰 밀기 · 배 튕기기)
var _gale := false  # 전장 바람(눈보라)에 버티는 중: 바람이 그칠 때까지 굽힌 채
var _wind_on := false  # 필살 길막기 돌풍 (HeroHinder.lean): 걸리는 순간 바람 쪽으로 한 번 기욺 (12-22 구루시마 태풍)
var _wind_seen := Vector2.ZERO  # 지난 틀의 기울기 (각도, 초)


func _ready() -> void:
	if data == null:
		data = HeroCcFeelData.get_default()
	if player:
		player.hurt_undone.connect(_undone)


## 늦은 회피로 봐줬다: 맞은 움찔을 바로 거둔다 (아직 안 본 것도 지나간 일로).
func _undone() -> void:
	_seen = player.cc_guard.taken
	_seen_hurt = player.hurt_beat.count
	_stop_lean()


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
			_flung = player.hinder.lift() > 0.0
		elif _flung:  # 날아가다 내달아 섰다: 바로 똑바로
			_flung = false
			_stop_lean()
	elif _wind_on and _flung and wl != _wind_seen:  # 들려 있다가 던져짐 (갈다합 29): 뜬 채로 이어서 떨어진다
		_start_wind(player.hinder.lean_dir(), wl, player.hinder.lift())
		_time *= 2.0  # 꼭대기(가운데)에서 시작해 던져진 시간 끝에 땅에 닿는다 (처음부터면 한 틀에 바닥으로 뚝 떨어졌다)
		_t = _time * 0.5
	_wind_seen = wl
	_tick_gale()
	if player.hurt_beat.count != _seen_hurt:
		_seen_hurt = player.hurt_beat.count
		if not _flung:  # 날아가는 몸짓을 맞은 움찔이 덮지 않게
			_start_hurt(player.hurt_beat.look_dir, player.hurt_beat.style)
	if not data.show:
		_seen = g.taken
		_tick_lean(delta)
		if _net_a > 0.0:
			_net_a = 0.0
			queue_redraw()
		return
	_unbind_sound(g)
	if g.taken != _seen:
		_seen = g.taken
		if not _flung:
			_start(g)
	_tick_lean(delta)
	var want := 1.0 if g.rooted() else 0.0
	var a := move_toward(_net_a, want, delta / NET_FADE) if want < _net_a else want
	if a != _net_a or a > 0.0:
		_net_a = a
		queue_redraw()


## 쇠사슬·밧줄·방패에서 풀려난 순간 한 번 (묶기가 끝나거나 줄이 끊김).
func _unbind_sound(g: CcGuard) -> void:
	var bound := g.chained and (g.rooted() or BossDebuff.held(player))
	if _was_bound and not bound and not player.is_dead():
		SoundSlots.play_key(SoundSlots.UNBIND)
	_was_bound = bound


## 걸린 순간: 끌리는 쪽으로 기울고 (끌림 없으면 보는 쪽 반대 = 뒤로 젖힘) 둔탁한 소리.
func _start(g: CcGuard) -> void:
	_gale = false
	var dir := g.pull_dir()
	if dir == Vector2.ZERO:
		dir = -player.facing
	_sign = signf(dir.x) if absf(dir.x) > 0.2 else (-signf(player.facing.x) if absf(player.facing.x) > 0.01 else 1.0)
	_t = 0.0
	_deg = data.lean_deg
	_time = data.lean_time
	_kick_px = Vector2.ZERO
	_unpose()
	_style = HeroBlow.Style.PLAIN
	_dir = dir
	_drag = g.pulling()  # 끌기·밀치기 둘 다 (오시와케 징: 뒤로 젖혀진 채 밀림)
	if data.sfx != &"" and Feedback.instance:
		if g.chained and SoundSlots.filled(SoundSlots.BIND):
			Feedback.instance.play(SoundSlots.BIND, 0.08)
		else:
			Feedback.instance.play(data.sfx, 0.08, data.sfx_pitch)


## 돌풍 시작: 바람 쪽(dir)으로 lean.x도 기울었다 lean.y초에 돌아온다 (소리 없음 — 돌풍 소리는 PilsalHindranceRun).
func _start_wind(dir: Vector2, lean: Vector2, lift: float = 0.0) -> void:
	_gale = false
	_sign = signf(dir.x) if absf(dir.x) > 0.2 else (-signf(player.facing.x) if absf(player.facing.x) > 0.01 else 1.0)
	_t = 0.0
	_deg = lean.x
	_time = maxf(lean.y, 0.05)
	_unpose()
	_style = HeroBlow.Style.PLAIN
	_drag = false
	if player.hinder.braced:  # 끌려가는 바람: 무릎을 굽히고 반대로 버틴다
		_style = HeroBlow.Style.SLAM
		_dir = -dir
		_k = 1.0
	_kick_px = Vector2(0.0, -lift)  # 큰 밀기: 날리듯 떠올랐다 내려옴


## 눈보라에 오래 밀리면 바람 쪽으로 무릎을 굽힌다 (구루시마 바람과 같은 뼈대 움직임, 얕게). 다른 몸짓이 먼저이고, 치거나 내닫으면 곧바로 풀린다.
func _tick_gale() -> void:
	var h := player.hinder
	if h == null:
		return
	if h.wind_dir != Vector2.ZERO and (player.is_dashing() or player._swing_left > 0.0 or player.is_dead()):
		h.calm()
		if _gale:
			_stop_lean()
		return
	if _gale or _t < _time or h.wind_secs < data.brace_after or not data.show:
		return
	_start_wind(-h.wind_dir, Vector2(data.lean_deg, data.brace_in / HOLD_AT))
	_style = BRACE
	_dir = -h.wind_dir
	_k = 1.0
	_kick_px = Vector2.ZERO
	_gale = true


## 맞은 순간 움찔: 맞은 반대쪽(dir)으로 기울고 그림이 flinch_px 물러났다 돌아온다 (그림만, 밀림은 HurtBeat).
func _start_hurt(dir: Vector2, style: int = 0) -> void:
	if _t < _time and _kick_px == Vector2.ZERO:
		return  # 제어 움찔이 이미 기울이는 중
	var h := HurtFeelData.get_default()
	if h.flinch_time <= 0.0:
		return
	_gale = false
	_sign = signf(dir.x) if absf(dir.x) > 0.2 else (-signf(player.facing.x) if absf(player.facing.x) > 0.01 else 1.0)
	_t = 0.0
	var k := player.hurt_beat.flinch_k  # 안 밀림 영웅은 짧게 (HurtPoiseData.flinch_mult)
	_deg = h.flinch_deg * k
	_time = h.flinch_time * k
	_kick_px = dir * h.flinch_px * k
	_style = style
	_dir = dir
	_k = k
	_drag = false
	_unpose()
	if style == HeroBlow.Style.PLAIN:
		return
	_time = h.blow_time * k
	match style:
		HeroBlow.Style.SWEEP:
			_kick_px = dir * h.sweep_px * k
		HeroBlow.Style.THRUST:
			_kick_px = dir * h.thrust_px * k
		HeroBlow.Style.SLAM:
			_kick_px = Vector2(0.0, 0.01)  # 제자리 (0이면 '제어 움찔 중'으로 읽힌다)
		HeroBlow.Style.RISE:
			_kick_px = Vector2(0.0, -h.rise_px * k)


func _tick_lean(delta: float) -> void:
	if _t >= _time:
		_stop_lean()
		return
	_t += delta
	if _gale:
		if player.hinder.wind_dir != Vector2.ZERO:
			_t = minf(_t, _time * HOLD_AT)
		else:
			_gale = false
	if _drag:
		if player.cc_guard.pulling() and not player.is_dead():  # 쓰러지면 끌림 시계가 멈춘다 → 기운 채 남지 않게
			_t = minf(_t, _time * 0.5)
		else:
			_drag = false
	var v := _view()
	if v == null:
		return
	var u := clampf(_t / maxf(_time, 0.001), 0.0, 1.0)
	var k := sin(PI * (pow(u, 0.55) if _style != HeroBlow.Style.PLAIN else pow(u, player.hinder.air_rise) if _flung else u))  # 적장 타는 휙 나갔다 천천히 돌아온다
	var held := player.hinder.wriggle if player.hinder and player.hinder.active() else 0.0
	if held > 0.0:  # 손에 매달림: 0.12초에 다 들려 그대로, 몸은 버둥거린다
		k = smoothstep(0.0, 0.12, _t)
	if v.has_method(&"pose_body") and (_drag or _style != HeroBlow.Style.PLAIN or _posed):
		_body(v, k)
	else:
		v.rotation = _sign * deg_to_rad(_deg) * k + deg_to_rad(held) * sin(_t * 25.0)
	var kick := _kick_px * k
	v.position += kick - _kick  # 더하고 빼기 (몸 움직임·구역 넘기가 같은 자리를 써도 틀어지지 않게, BodyMotion과 같은 방식)
	_kick = kick
	_leaning = true


## 3D 몸짓: 그림을 기울이지 않고 몸이 그쪽으로 (쓸기 = 윗몸이 칼 쪽으로 돎, 찌르기 = 허리가 접히며 뒤로, 내려찍기 = 무릎 꺾임, 끌림 = 끌리는 쪽으로).
func _body(v: Node2D, k: float) -> void:
	if not _posed:
		_posed = true
		v.rotation = 0.0
	var h := HurtFeelData.get_default()
	var tilt := 0.0
	var twist := 0.0
	var bend := 0.0
	var knee := 0.0
	match _style:
		HeroBlow.Style.SWEEP:
			tilt = h.sweep_tilt
			twist = h.sweep_twist
		HeroBlow.Style.THRUST:
			tilt = h.thrust_tilt
			bend = h.thrust_bend
		HeroBlow.Style.SLAM:
			knee = h.slam_knee
			bend = h.slam_bend
		HeroBlow.Style.RISE:
			tilt = h.rise_tilt
		BRACE:
			tilt = data.brace_deg.x
			bend = data.brace_deg.y
			knee = data.brace_deg.z
		_:
			tilt = data.drag_deg
	var r := deg_to_rad(k * (_k if _style != HeroBlow.Style.PLAIN else 1.0))
	v.call(&"pose_body", _dir * tilt * r, _dir, twist * r, bend * r, knee * r)


func _unpose() -> void:
	var v := _view() if _posed else null
	_posed = false
	if v:
		v.call(&"pose_body", Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 0.0)


func _stop_lean() -> void:
	_t = 99.0
	_drag = false
	_gale = false
	if _leaning:
		var v := _view()
		if v:
			v.rotation = 0.0
			v.position -= _kick
		_unpose()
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
