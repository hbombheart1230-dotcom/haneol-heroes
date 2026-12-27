extends Node2D
## 역사 장면의 공통 박자 (12-16 "그림 휙 지나가는건 안된다" — 배·화살·신기전·용·나비·포도 장면): 그림은 그대로 두고 판을 움직인다.
## 조짐 (예고 시작, 적이 멈칫) → 첫 타 (그림이 들어오는 쪽에서 먹 바람이 판을 쓸고, 앞이 지난 적마다 휘청)
## → 큰 타 (u = 0, 장면 자리마다 퍼지는 고리 앞이 지난 적이 차례로 밖으로 — 자리 안 졸개는 넘어짐) → 뒤끝 (순간 겹 먹 자국).
## 세기는 SetPieceActData (AllyShowData.act), 몫은 SetPieceReact (우두머리 0, 적장 절반). 피해는 BattleEvent가 u = 0에.
## AllyShow를 타입으로 쓰지 않는다 (느슨한 타입 — 순환 참조 사고, ally_show.gd 머리말). 바닥 z 0 (몸 아래) 한 층.

## 바람 붓 획 수 (쓸기 앞을 따라), 획 길이·두께(px).
const STROKES := 9
const STROKE := Vector2(300, 46)

var show: Node2D
var a: SetPieceActData
var _view := Rect2()
var _list: Array = []
var _swept := {}
var _burst := {}
var _froze := false
var _gusted := false


func _init(owner_show: Node2D, act: SetPieceActData) -> void:
	show = owner_show
	a = act
	name = "Beats"
	z_as_relative = false
	z_index = 0


func begin() -> void:
	_view = show._view
	_list = SetPieceReact.targets(show.ev)
	_swept.clear()
	_burst.clear()
	_froze = false
	_gusted = false


## 쓸기 앞 (0~1 진행 t): 들어오는 가장자리에서 반대 가장자리까지 화면을 가로지르는 줄의 한 점과 그 방향.
func front(t: float) -> Vector2:
	var d := a.sweep_dir.normalized()
	var half := absf(d.x) * _view.size.x * 0.5 + absf(d.y) * _view.size.y * 0.5 + 80.0
	return _view.get_center() + d * lerpf(-half, half, t)


## AllyShow가 매 물리 틱 부른다 (그림 시간 u를 쓴 바로 뒤).
func tick(_delta: float) -> void:
	var u: float = show.u
	if u == INF:
		return
	if not _froze:
		_froze = true
		for pair in _list:
			SetPieceReact.freeze(pair[0], pair[1], a.omen_commander if pair[1] < 1.0 and a.omen_commander >= 0.0 else a.omen_freeze)
	var t := (u - a.first_u) / maxf(a.first_time, 0.01)
	if t >= 0.0 and t <= 1.0:
		if not _gusted:
			_gusted = true
			if Feedback.instance:
				Feedback.instance.add_trauma(0.15, a.sweep_dir)
		_sweep_pass(front(t))
	if u >= 0.0 and u <= a.gust_time:
		var r := a.gust_reach * (1.0 - pow(1.0 - u / a.gust_time, 2.0))
		var hit_r: float = show.ev.data.radius
		for s in show.ev.spots:
			SetPieceReact.ring_pass(_list, _burst, s, r, func(en: Enemy, k: float) -> void:
				var inside := en.global_position.distance_to(s) <= hit_r
				SetPieceReact.knock(en, k, s, a.first_push if inside else a.gust_push, inside and a.first_knock))
	queue_redraw()


## 쓸기 앞이 지난 적 (앞 뒤쪽에 선 적)마다 한 번 휘청 — 바람 방향으로.
func _sweep_pass(at: Vector2) -> void:
	var d := a.sweep_dir.normalized()
	for pair in _list:
		if not is_instance_valid(pair[0]):
			continue
		var en := pair[0] as Enemy
		if _swept.has(en.get_instance_id()) or (en.global_position - at).dot(d) > 0.0:
			continue
		_swept[en.get_instance_id()] = true
		SetPieceReact.knock(en, pair[1], en.global_position - d * 100.0, a.gust_push * 0.45, false)


## 첫 타 먹 바람: 쓸기 앞을 따라 늘어선 붓 획 (바닥 층, 몸 아래).
func _draw() -> void:
	var u: float = show.u
	if u == INF or a.sweep_tex == null:
		return
	var t := (u - a.first_u) / maxf(a.first_time, 0.01)
	if t < 0.0 or t > 1.15:
		return
	var d := a.sweep_dir.normalized()
	var side := d.orthogonal()
	var span := absf(side.x) * _view.size.x + absf(side.y) * _view.size.y + 200.0
	var at := front(minf(t, 1.0))
	var al := sin(clampf(t, 0.0, 1.0) * PI)
	for i in STROKES:
		var k := float(i) / float(STROKES - 1) - 0.5
		var p := at + side * k * span - d * absf(sin(float(i) * 2.3)) * 60.0
		var k2 := al * (0.6 + 0.4 * absf(sin(float(i))))
		draw_set_transform(p, d.angle(), Vector2.ONE)  # 두 겹: 먹 바탕 + 옅은 바람 결 — 밝은 바닥·어두운 바닥 모두에서 읽히게
		draw_texture_rect(a.sweep_tex, Rect2(-STROKE * 0.5 * Vector2(1.0, 1.6), STROKE * Vector2(1.0, 1.6)), false, Color(a.ink_color, a.ink_color.a * k2))
		draw_texture_rect(a.sweep_tex, Rect2(-STROKE * 0.5 * Vector2(0.9, 0.55), STROKE * Vector2(0.9, 0.55)), false, Color(a.pale_color, a.pale_color.a * k2))
		show.stamps += 2
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
