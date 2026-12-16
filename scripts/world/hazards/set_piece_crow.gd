extends RefCounted
## 삼족오 (AllyShowData.Kind.CROW, 12-16 만주 역사 장면 — "판이 움직이게"): AllyShow의 시간 u를 따라
## 조짐 (하늘 어둠·흰 해가 떠오름·바닥 빛 고리, 적 멈칫) → 첫 타 (화면 밖 왼쪽 위에서 낮게 내리꽂아 무리를 가로지름,
## 날개 그림자 밑 적이 넘어짐) → 큰 타 (u = 0, 가운데 큰 날갯짓: 먹 깃털이 터지고 돌풍 고리가 적을 밀어냄)
## → 뒤끝 (검은 깃털이 내려앉아 바닥 먹 자국으로 남음). 피해는 BattleEvent가 u = 0에 — 여기는 그림과 반응만.
## AllyShow를 타입으로 쓰지 않는다 (느슨한 타입 — 순환 참조 사고, ally_show.gd 머리말).

const GOLDEN := 2.39996
## 깃털이 터져 나가는 시간(초), 날갯짓 한 번 길이(초), 첫 타 바람 소리.
const BURST := 0.45
const BEAT := 0.35
const SWOOP_SFX := &"evade"
## 큰 타 뒤 솟아 떠나기 (시작 u, 걸리는 초): 영웅 위에 오래 머물지 않게.
const LIFT := Vector2(0.15, 0.55)

var show: Node2D
var a: SetPieceActData
var _ground: Node2D
var _c := Vector2.ZERO
var _view := Rect2()
var _keys: Array[Vector2] = []
var _key_u := PackedFloat32Array()
var _alt := PackedFloat32Array()
var _feathers: Array = []  # [방향, 터지는 거리, 떨어지는 시간, 내려앉는 깊이, 돌림]
var _list: Array = []
var _hit_first := {}
var _hit_gust := {}
var _froze := false
var _swooped := false
var _rng := RandomNumberGenerator.new()


func _init(owner_show: Node2D) -> void:
	show = owner_show
	a = owner_show.data.act
	_rng.seed = 3_301
	_ground = Node2D.new()
	_ground.name = "CrowGround"
	_ground.z_as_relative = false
	_ground.z_index = 0  # 바닥 위, 적·영웅 몸 아래 (그림자·빛 고리·먹 자국)
	_ground.draw.connect(_paint_ground)
	owner_show.add_child(_ground)


## 예고 시작: 무리 가운데·날아갈 길·깃털을 정한다.
func begin() -> void:
	var ev: Node2D = show.ev
	_c = ev.spots[0] if not ev.spots.is_empty() else show._view.get_center()
	_view = show._view
	var top := _view.position.y
	var f0 := a.first_u
	var f1 := a.first_u + a.first_time
	_keys = [Vector2(_view.position.x - 320.0, top - 260.0), _c + Vector2(-210, 30), _c + Vector2(230, -20),
		_c + Vector2(240, -320), Vector2(_c.x, maxf(_c.y - 130.0, top + _view.size.y * 0.24))]  # 큰 타 자리: 위 알림판에 가리지 않게
	_key_u = PackedFloat32Array([f0, f0 + a.first_time * 0.5, f1, f1 + (0.0 - f1) * 0.55, 0.0])
	_alt = PackedFloat32Array([1.0, 0.12, 0.15, 0.7, 0.4])
	_feathers.clear()
	for i in a.piece_count:
		var dir := Vector2.from_angle(float(i) * GOLDEN + _rng.randf_range(-0.2, 0.2))
		_feathers.append([dir, _rng.randf_range(110.0, a.gust_reach * 0.75), _rng.randf_range(0.8, 1.7),
			_rng.randf_range(80.0, 170.0), _rng.randf() * TAU])
	_list = SetPieceReact.targets(ev)
	_hit_first.clear()
	_hit_gust.clear()
	_froze = false
	_swooped = false


func tick(_delta: float) -> void:
	var u: float = show.u
	if u == INF:
		return
	if not _froze:  # 조짐: 해가 뜨자 적이 멈칫 (하늘을 본다)
		_froze = true
		for pair in _list:
			SetPieceReact.freeze(pair[0], pair[1], a.omen_freeze)
	if u >= a.first_u and u <= a.first_u + a.first_time + 0.1:  # 첫 타: 날개 그림자 밑이 넘어진다
		if not _swooped:
			_swooped = true
			_sfx(SWOOP_SFX, 0.55)
			if Feedback.instance:
				Feedback.instance.add_trauma(0.18, Vector2.RIGHT)
		var p := _pos(u)
		var sc := _scale(_alt_at(u))
		var sh := _shadow_at(p, _alt_at(u))
		SetPieceReact.ring_pass(_list, _hit_first, sh, a.main_size.x * 0.38 * sc,
			func(en: Enemy, k: float) -> void: SetPieceReact.knock(en, k, sh, a.first_push, a.first_knock))
	if u >= 0.0 and u <= a.gust_time:  # 큰 타: 돌풍 고리 앞이 지나간 적을 밖으로
		var r := a.gust_reach * (1.0 - pow(1.0 - u / a.gust_time, 2.0))
		SetPieceReact.ring_pass(_list, _hit_gust, _c, r,
			func(en: Enemy, k: float) -> void: SetPieceReact.knock(en, k, _c, a.gust_push, a.first_knock))
	_ground.queue_redraw()


## 날아가는 자리 (Catmull-Rom, 열쇠 u 사이).
func _pos(u: float) -> Vector2:
	if u >= 0.0:  # 친 뒤: 제자리 날갯짓, 그다음 위로 솟아 사라진다
		var t := clampf((u - LIFT.x) / LIFT.y, 0.0, 1.0)
		return _keys[4].lerp(Vector2(_keys[4].x + 60.0, _view.position.y - 420.0), t * t)
	var i := 0
	while i < _key_u.size() - 2 and u > _key_u[i + 1]:
		i += 1
	var t := clampf((u - _key_u[i]) / maxf(_key_u[i + 1] - _key_u[i], 0.001), 0.0, 1.0)
	var p0 := _keys[maxi(i - 1, 0)]
	var p3 := _keys[mini(i + 2, _keys.size() - 1)]
	return (2.0 * _keys[i] + (-p0 + _keys[i + 1]) * t + (2.0 * p0 - 5.0 * _keys[i] + 4.0 * _keys[i + 1] - p3) * t * t
		+ (-p0 + 3.0 * _keys[i] - 3.0 * _keys[i + 1] + p3) * t * t * t) * 0.5


func _alt_at(u: float) -> float:
	if u >= 0.0:
		return lerpf(_alt[4], 1.6, clampf((u - LIFT.x) / LIFT.y, 0.0, 1.0))
	var i := 0
	while i < _key_u.size() - 2 and u > _key_u[i + 1]:
		i += 1
	return lerpf(_alt[i], _alt[i + 1], smoothstep(_key_u[i], _key_u[i + 1], u))


func _scale(alt: float) -> float:
	return 0.8 + 0.4 * alt


func _shadow_at(p: Vector2, alt: float) -> Vector2:
	return p + Vector2(50.0, 240.0) * alt


## 날갯짓 (너비 배율): 나는 동안 잔 날갯짓, u = 0에 크게 한 번.
func _flap(u: float) -> float:
	if u >= 0.0 and u <= BEAT:
		return 1.0 + 0.3 * sin(PI * u / BEAT)
	return 1.0 + 0.07 * sin(u * TAU * 2.4)


func paint() -> void:
	var u: float = show.u
	if u == INF or a.main_tex == null:
		return
	var view: Rect2 = show.ev.host.view_rect() if show.ev.host else _view
	_paint_sun(u, view)
	if u >= a.first_u and u <= LIFT.x + LIFT.y:
		var alt := _alt_at(u)
		var fade := 1.0 - smoothstep(LIFT.x + LIFT.y * 0.5, LIFT.x + LIFT.y, u)
		_tex(show, a.main_tex, _pos(u), _heading(u), a.main_size * _scale(alt) * Vector2(_flap(u), 1.0), Color(a.ink_color, a.ink_color.a * fade))
	_paint_feathers(u, false)


## 흰 해: 조짐 동안 화면 위쪽에서 떠오르며 커지고, 큰 타 뒤에 바랜다.
func _paint_sun(u: float, view: Rect2) -> void:
	if a.glow_tex == null:
		return
	var warn: float = show.ev.data.warn_time
	var rise := smoothstep(-warn, a.first_u, u)
	var al := rise * (1.0 - smoothstep(0.4, 1.4, u))
	if al <= 0.0:
		return
	var at := Vector2(view.get_center().x + view.size.x * 0.18, view.position.y + view.size.y * lerpf(0.26, 0.16, rise))
	var sz := lerpf(70.0, 120.0, rise)
	_tex(show, a.glow_tex, at, 0.0, Vector2.ONE * sz * 3.4, Color(a.pale_color, a.pale_color.a * al * 0.16))
	_tex(show, a.glow_tex, at, 0.0, Vector2.ONE * sz * 1.8, Color(a.pale_color, a.pale_color.a * al * 0.3))
	_tex(show, a.glow_tex, at, 0.0, Vector2.ONE * sz, Color(a.pale_color, a.pale_color.a * al * 0.85))


func _heading(u: float) -> float:
	if u >= 0.0:
		return 0.0
	var d := _pos(u + 0.03) - _pos(u - 0.03)
	return d.angle() + PI * 0.5 if d.length() > 1.0 else 0.0


## 깃털: 큰 타에 날개 밑에서 터져 나가고 (on_ground = false), 흔들리며 내려앉아 먹 자국이 된다 (on_ground = true).
func _paint_feathers(u: float, on_ground: bool) -> void:
	if a.piece_tex == null or u < 0.0:
		return
	var from := _keys[4]
	for f in _feathers:
		var out: Vector2 = from + (f[0] as Vector2) * float(f[1]) * (1.0 - pow(1.0 - clampf(u / BURST, 0.0, 1.0), 2.0))
		var t := (u - BURST) / float(f[2])
		var land := out + Vector2(0.0, float(f[3]))
		if on_ground:
			if t < 1.0:
				continue
			var age := (t - 1.0) * float(f[2])
			var fade := 1.0 - smoothstep(a.after_time * 0.7, a.after_time, u)
			var grow := clampf(age / 0.15, 0.0, 1.0)
			_tex(_ground, a.mark_tex, land, float(f[4]), a.mark_size * (0.6 + 0.4 * grow), Color(a.mark_color, a.mark_color.a * fade * grow))
			continue
		if t >= 1.0:
			continue
		var p := out if t < 0.0 else out.lerp(land, t) + Vector2(sin(t * TAU * 1.5 + float(f[4])) * 28.0, 0.0)
		var rot := float(f[4]) + (u * 9.0 if t < 0.0 else sin(t * TAU + float(f[4])) * 0.6)
		_tex(show, a.piece_tex, p, rot, a.piece_size * (1.0 - 0.3 * maxf(t, 0.0)), a.ink_color)


## 바닥 층: 날개 그림자, 조짐의 빛 고리, 큰 타 돌풍 고리, 깃털 먹 자국.
func _paint_ground() -> void:
	var u: float = show.u
	if u == INF:
		return
	var warn: float = show.ev.data.warn_time
	if a.ring_tex and u <= a.first_u + 0.2:
		var t := smoothstep(-warn, a.first_u + 0.2, u)
		var r := lerpf(80.0, 380.0, t)
		_tex(_ground, a.ring_tex, _c, 0.0, Vector2.ONE * r * 2.0, Color(a.pale_color, a.pale_color.a * 0.7 * (1.0 - t * t)))
	if a.ring_tex and u >= 0.0 and u <= a.gust_time * 1.4:
		var t := clampf(u / (a.gust_time * 1.4), 0.0, 1.0)
		var r := a.gust_reach * (1.0 - pow(1.0 - t, 2.0))
		_tex(_ground, a.ring_tex, _c, u * 2.0, Vector2.ONE * r * 2.0, Color(a.ink_color, 0.75 * (1.0 - t)))
	if a.sweep_tex and u >= 0.0 and u <= a.gust_time * 1.3:  # 돌풍 바람 줄: 고리 앞을 따라 밖으로 뻗는 먹 획
		var t := clampf(u / (a.gust_time * 1.3), 0.0, 1.0)
		var r := a.gust_reach * (1.0 - pow(1.0 - t, 2.0))
		for i in 16:
			var dir := Vector2.from_angle(float(i) * TAU / 16.0 + 0.2)
			_tex(_ground, a.sweep_tex, _c + dir * r, dir.angle(), Vector2(220.0, 34.0) * (0.7 + 0.3 * t), Color(a.ink_color, 0.7 * (1.0 - t)))
	if u >= a.first_u and u <= LIFT.x + LIFT.y:
		var alt := _alt_at(u)
		var al := clampf(1.2 - alt, 0.2, 1.0) * (1.0 - smoothstep(LIFT.x, LIFT.x + LIFT.y, u))
		_tex(_ground, a.main_tex, _shadow_at(_pos(u), alt), _heading(u), a.main_size * _scale(alt) * Vector2(_flap(u), 1.0) * 1.4,
			Color(a.shadow_color, a.shadow_color.a * al))
	_paint_feathers(u, true)
	_ground.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _tex(cv: CanvasItem, tex: Texture2D, at: Vector2, rot: float, size: Vector2, col: Color) -> void:
	if tex == null or col.a <= 0.0:
		return
	cv.draw_set_transform(at, rot, Vector2.ONE)
	cv.draw_texture_rect(tex, Rect2(-size * 0.5, size), false, col)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	show.stamps += 1


func _sfx(kind: StringName, pitch: float) -> void:
	if Feedback.instance:
		Feedback.instance.play(kind, 0.0, pitch)
