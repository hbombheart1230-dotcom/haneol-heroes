extends RefCounted
## 고구려 원군 (AllyShowData.Kind.HOST, 12-16 신라 구원 역사 장면 — "판이 움직이게"): AllyShow의 시간 u를 따라
## 조짐 (낮은 북 울림, 영웅 뒤 화면 아래 언덕 너머로 깃발 끝이 하나씩 솟음) → 첫 타 (깃발·창 물결이 언덕을 넘고, 왜군이 그쪽을 보고
## 겁먹어 위로 물러섬) → 큰 타 (함성과 함께 화살 비가 화면을 가로질러 꽂힘: 맞은 적은 넘어지고 나머지는 흩어짐, u = 0)
## → 뒤끝 (꽂힌 화살·깃발 그림자가 잠깐 남음). 피해는 BattleEvent가 u = 0에 — 여기는 그림과 반응만.
## AllyShow를 타입으로 쓰지 않는다 (느슨한 타입 — 순환 참조 사고, ally_show.gd 머리말).

## 깃발 조각 수, 언덕 줄 높이 (화면 위에서 높이 비 — 아래 가장자리: 위 알림판·적 무리와 안 겹치게), 화살 나는 시간(초), 화살 쏘는 구간 (u).
const SEGS := 6
const HILL := 0.88
const FLIGHT := 0.42
const VOLLEY := Vector2(-0.5, -0.3)
## 소리 박자 [u, 소리, 높낮이, 흔들림]: 낮은 북 셋 → 물결 징 → 함성·활.
const CUES := [[-9.0, &"gugak_buk", 0.6, 0.08], [-8.65, &"gugak_buk", 0.6, 0.1], [-8.3, &"gugak_buk", 0.62, 0.12],
	[-1.0, &"gugak_jing", 0.75, 0.15], [-0.5, &"gugak_jing", 0.9, 0.2], [-0.48, &"e_bow", 0.7, 0.0]]

var show: Node2D
var a: SetPieceActData
var _ground: Node2D
var _c := Vector2.ZERO
var _view := Rect2()
var _hill: float = 0.0
var _arrows: Array = []  # [쏜 자리, 꽂힐 자리, 쏘는 u, 돌림 흔들기]
var _list: Array = []
var _hit_fear := {}
var _hit_volley := {}
var _cue: int = 0
var _froze := false
var _rng := RandomNumberGenerator.new()


func _init(owner_show: Node2D) -> void:
	show = owner_show
	a = owner_show.data.act
	_rng.seed = 4_401
	_ground = Node2D.new()
	_ground.name = "HostGround"
	_ground.z_as_relative = false
	_ground.z_index = 0  # 바닥 위, 적·영웅 몸 아래: 깃발 줄은 적 뒤에 선다, 그림자·꽂힌 화살도 몸 아래
	_ground.draw.connect(_paint_ground)
	owner_show.add_child(_ground)


## 예고 시작: 언덕 줄·화살이 꽂힐 자리 (적 자리 먼저, 나머지는 판 너비 전체)를 정한다.
func begin() -> void:
	var ev: Node2D = show.ev
	_view = show._view
	_c = ev.spots[0] if not ev.spots.is_empty() else _view.get_center()
	_hill = _view.position.y + _view.size.y * HILL
	_list = SetPieceReact.targets(ev)
	_arrows.clear()
	var field := Rect2(_view.position.x + 30.0, _view.position.y + _view.size.y * 0.14, _view.size.x - 60.0, _view.size.y * 0.42)
	for i in a.piece_count:
		var to: Vector2
		if i < _list.size():
			to = (_list[i][0] as Enemy).global_position + Vector2(_rng.randf_range(-20, 20), _rng.randf_range(-10, 10))
		else:
			to = Vector2(_rng.randf_range(field.position.x, field.end.x), _rng.randf_range(field.position.y, field.end.y))
		var from := Vector2(to.x + _rng.randf_range(-140.0, 140.0), _hill - _rng.randf_range(60.0, 200.0))
		_arrows.append([from, to, _rng.randf_range(VOLLEY.x, VOLLEY.y), _rng.randf_range(-0.25, 0.25)])
	_hit_fear.clear()
	_hit_volley.clear()
	_cue = 0
	_froze = false


func tick(_delta: float) -> void:
	var u: float = show.u
	if u == INF:
		return
	_play_cues(u)
	if not _froze:  # 조짐: 북이 울리자 적이 멈칫 (언덕 쪽을 본다) — 이 사이 새 예고 없음
		_froze = true
		for pair in _list:
			SetPieceReact.freeze(pair[0], pair[1], a.omen_freeze)
	if u >= a.first_u:  # 첫 타: 언덕에 가까운 적부터 차례로 겁먹어 물러선다
		var r := (u - a.first_u) / maxf(a.first_time, 0.01) * _view.size.y * 0.7
		SetPieceReact.ring_pass(_list, _hit_fear, Vector2(_c.x, _hill), r,
			func(en: Enemy, k: float) -> void: SetPieceReact.knock(en, k, Vector2(en.global_position.x, _hill + 200.0), a.first_push, false))
	if u >= 0.0 and u <= a.gust_time:  # 큰 타: 화살 비 — 자리 안은 넘어지고, 밖은 흩어진다
		var r := a.gust_reach * u / a.gust_time
		var hit_r: float = show.ev.data.radius
		SetPieceReact.ring_pass(_list, _hit_volley, _c, r, func(en: Enemy, k: float) -> void:
			var inside := en.global_position.distance_to(_c) <= hit_r
			var from := Vector2(en.global_position.x, _hill + 200.0) if inside else _c  # 맞으면 화살이 온 쪽(아래)에서 위로, 아니면 가운데에서 흩어짐
			SetPieceReact.knock(en, k, from, a.first_push if inside else a.gust_push, inside and a.first_knock))
	_ground.queue_redraw()


func _play_cues(u: float) -> void:
	var warn: float = show.ev.data.warn_time
	while _cue < CUES.size():
		var at: float = CUES[_cue][0]
		if at < -5.0:  # 북은 예고 시작 기준 (-9 → 시작, -8.65 → 0.35초 뒤 …)
			at = -warn + (at + 9.0)
		if u < at:
			return
		if Feedback.instance:
			Feedback.instance.play(CUES[_cue][1], 0.0, CUES[_cue][2])
			if CUES[_cue][3] > 0.0:
				Feedback.instance.add_trauma(CUES[_cue][3], Vector2.UP)
		_cue += 1


## 조각 i의 깃발이 보이는 높이 비 (0~1): 조짐에 하나씩 끝만, 첫 타에 다 솟고, 뒤끝에 가라앉는다.
func _rise(i: int, u: float) -> float:
	var warn: float = show.ev.data.warn_time
	var order := float((i * 4) % SEGS)  # 순서를 흩어 하나씩 (왼쪽부터가 아니게)
	var tip := 0.38 * smoothstep(-warn + order * 0.16, -warn + order * 0.16 + 0.35, u)
	var crest := smoothstep(a.first_u, a.first_u + a.first_time * 0.6, u)
	return lerpf(tip, 1.0, crest) * (1.0 - smoothstep(0.9, 1.9, u))


func paint() -> void:
	var u: float = show.u
	if u == INF or a.piece_tex == null:
		return
	for f in _arrows:  # 날아가는 화살 (적 몸 위)
		var t := (u - float(f[2])) / FLIGHT
		if t < 0.0 or t >= 1.0:
			continue
		var from: Vector2 = f[0]
		var to: Vector2 = f[1]
		var arc := Vector2(0.0, -160.0) * 4.0 * t * (1.0 - t)
		var p := from.lerp(to, t) + arc
		var nxt := from.lerp(to, minf(t + 0.05, 1.0)) + Vector2(0.0, -160.0) * 4.0 * (t + 0.05) * (0.95 - t)
		_tex(show, a.piece_tex, p, (nxt - p).angle(), a.piece_size, a.ink_color, Rect2())


## 바닥 층 (몸 아래): 깃발 그림자 → 깃발 줄 → 언덕 등성이 → 꽂힌 화살.
func _paint_ground() -> void:
	var u: float = show.u
	if u == INF or a.main_tex == null:
		return
	var view: Rect2 = _view
	var w := view.size.x * 1.15 / SEGS
	var x0 := view.get_center().x - view.size.x * 1.15 * 0.5
	var ts := a.main_tex.get_size()
	var fade := 1.0 - smoothstep(a.after_time * 0.5, a.after_time, u)
	if a.glow_tex:  # 군대가 일으키는 옅은 먼지 안개: 깃발 뒤를 밝혀 어둠 속에서도 먹 깃발이 읽히게
		var al := clampf(_rise(0, u) * 2.0, 0.0, 1.0) * fade
		_ground.draw_texture_rect(a.glow_tex, Rect2(x0 - 40.0, _hill - a.main_size.y * 1.1, view.size.x * 1.3, a.main_size.y * 1.4), false,
			Color(a.pale_color, a.pale_color.a * al))
		show.stamps += 1
	for i in SEGS:
		var h := _rise(i, u)
		if h <= 0.0:
			continue
		var src_w := ts.x / SEGS
		var src := Rect2(src_w * i, 0.0, src_w, ts.y * h)
		var px := a.main_size.y * h
		var adv := 30.0 * smoothstep(a.first_u, 0.0, u)  # 물결이 언덕을 넘어 조금 올라온다
		if u >= a.first_u:  # 깃발 그림자: 판 쪽(위)으로 길게 누운 먹 — 적 무리까지 닿는다 (뒤끝에도 남는다)
			var sh := Color(a.shadow_color, a.shadow_color.a * smoothstep(a.first_u, 0.0, u) * fade)
			_ground.draw_texture_rect_region(a.main_tex, Rect2(x0 + w * i - 20.0, _hill - adv - px * 2.6, w, px * 2.6), src, sh)
			show.stamps += 1
		_ground.draw_texture_rect_region(a.main_tex, Rect2(x0 + w * i, _hill - adv - px, w, px), src, a.ink_color)
		show.stamps += 1
	if a.ridge_tex and _rise(0, u) > 0.0:
		var al := clampf(_rise(0, u) * 3.0, 0.0, 1.0)
		_tex(_ground, a.ridge_tex, Vector2(view.get_center().x, _hill + 8.0), 0.0, Vector2(view.size.x * 1.2, 70.0),
			Color(a.ink_color, 0.8 * al), Rect2())
	_paint_stuck(u, fade, true)  # 먹 자국을 먼저 다 찍고 화살을 다 찍는다 (그림이 번갈지 않게 — 한 묶음씩)
	_paint_stuck(u, fade, false)
	_ground.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 꽂힌 화살: 뒤 반쪽(깃·대)이 비스듬히 솟아 있고 (marks = false), 밑에 먹 자국 (marks = true).
func _paint_stuck(u: float, fade: float, marks: bool) -> void:
	var ps := a.piece_tex.get_size()
	for f in _arrows:
		if (u - float(f[2])) / FLIGHT < 1.0:
			continue
		var to: Vector2 = f[1]
		if marks:
			if a.mark_tex:
				_tex(_ground, a.mark_tex, to, float(f[3]) * 9.0, a.mark_size, Color(a.mark_color, a.mark_color.a * fade), Rect2())
			continue
		var rot := PI * 0.42 + float(f[3])  # 촉은 땅속 (아래로), 깃 쪽이 위로 솟는다
		var sz := a.piece_size * Vector2(0.62, 1.0)
		_tex(_ground, a.piece_tex, to - Vector2.from_angle(rot) * sz.x * 0.5, rot, sz, Color(a.ink_color, a.ink_color.a * fade),
			Rect2(0.0, 0.0, ps.x * 0.62, ps.y))


func _tex(cv: CanvasItem, tex: Texture2D, at: Vector2, rot: float, size: Vector2, col: Color, src: Rect2) -> void:
	if tex == null or col.a <= 0.0:
		return
	cv.draw_set_transform(at, rot, Vector2.ONE)
	if src.has_area():
		cv.draw_texture_rect_region(tex, Rect2(-size * 0.5, size), src, col)
	else:
		cv.draw_texture_rect(tex, Rect2(-size * 0.5, size), false, col)
	cv.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	show.stamps += 1
