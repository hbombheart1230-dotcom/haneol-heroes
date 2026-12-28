class_name AllyCallButton
extends Control
## 아군 장면 부르기 단추 (사용자 20.10 "아군 효과는 함께 싸우기 처럼 버튼으로 하자", 12-17): 오른쪽 아래, 함께 싸우기 단추 왼쪽
## 둥근 장면 그림 단추 (BattleEventData.call_icon). 싸움 시간으로 테두리 고리가 차고 (AllyCallRules), 다 차면 번쩍임·소리·한 줄.
## 누르면 그 판의 역사 장면(SetPieceTrigger.ask)이 열린다. 판마다 AllyCallData.uses번, 찬 단추는 쓸 때까지 남는다.
## 누름 규칙은 함께 싸우기 단추와 같다 (짧게 톡만, 끌면 영웅 움직이기로 넘김). 시뮬(GameTime.clock)에선 차면 바로 누른다.
## 숨김: 단추 모드가 아님, 판에 장면이 없음, 판 중이 아님, 패 고르기(BATTLE_TEXT), 조작 안내 중, 다 씀.

signal called(ev: BattleEvent)

## 판에 살아 있는 단추 수 (없으면 SetPieceTrigger가 예전처럼 저절로 — 화면 없는 시험).
static var live := 0

var main: Node
var data: AllyCallData
var rules: AllyCallRules
var _ev: BattleEvent
var _press_index := -1
## 마지막으로 그린 모습 (_look_key).
var _last_key: Array = []
var _was_anim := false
var _press_pos := Vector2.ZERO
var _press_time := 0.0
var _flash := 0.0
var _hint_left := 0.0
## 대장 등장으로 다시 찼다: 이 시간 뒤에 번쩍임·소리·한 줄 (등장 띠와 겹치지 않게). 한 줄이 도는 동안 true.
var _refill_wait := -1.0
var _refill_line := false
## 지금까지 알린 횟수 (시험이 겹침을 본다).
var announces := 0
var _circle_pts := PackedVector2Array()
var _circle_uvs := PackedVector2Array()
var _circle_of: BattleEventData  # 지금 _circle_uvs가 맞춰진 장면


static func attach(m: Node) -> AllyCallButton:
	var b := AllyCallButton.new()
	b.main = m
	m.hud.add_child(b)
	return b


func _init() -> void:
	data = AllyCallData.get_default()
	rules = AllyCallRules.new(data)


func _ready() -> void:
	add_to_group(SealChoice.BATTLE_TEXT)  # 패 고르기 화면 동안 숨김
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiStyle.fill(self)
	if main and main.spawner:
		main.spawner.boss_spawned.connect(func(_b: Enemy) -> void: on_boss())
	var badge: Variant = main.hud.get(&"badge") if main and main.hud else null  # 영웅 피가 판마다 처음 25% 아래로 (LowHpCue; 시험의 가짜 HUD엔 없음)
	if badge is HeroBadge:
		(badge as HeroBadge).low.low_hp_entered.connect(on_low_hp)


func _enter_tree() -> void:
	live += 1


func _exit_tree() -> void:
	live -= 1


## 영웅 피가 처음 25% 아래로 (LowHpRefill): 이미 썼으면 그 판 한 번 더 다시 참 + 빛남, 아직이면 빛남만. 소리는 함께 싸우기 단추가 낸다.
func on_low_hp() -> void:
	LowHpRefill.apply(null, rules)
	if shown():
		_flash = data.flash_time


## 대장이 나타났다 (판마다 한 번): 이미 썼으면 다시 참 (등장 띠 뒤에 번쩍임·한 줄), 안 썼으면 그대로.
func on_boss() -> void:
	if rules.boss_refill():
		_refill_wait = data.refill_delay


## 이 판의 역사 장면 (없으면 null). 구역을 넘으면 장치가 다시 만들어지므로 그때그때 찾는다.
func event() -> BattleEvent:
	if _ev and is_instance_valid(_ev) and _ev.is_inside_tree():
		return _ev
	_ev = null
	if is_inside_tree():
		for n in get_tree().get_nodes_in_group(BattleEvent.SET_PIECE_GROUP):
			if n is BattleEvent and is_instance_valid(n) and (n as BattleEvent).set_piece:
				_ev = n
				break
	return _ev


func shown() -> bool:
	if main == null or event() == null:
		return false
	if main.waiting_pick or not main.state.is_playing():
		return false
	return not (main.tutorial_director and main.tutorial_director.running())


func center() -> Vector2:
	return data.center(size if size.x > 0.0 else get_viewport_rect().size, GameSettings.skill_button_enabled)


func is_on(pos: Vector2) -> bool:
	return pos.distance_to(center()) <= data.radius + 12.0


## 누름 처리 (시험에서 직접 부른다). 단추 위의 누름이면 true.
func handle_touch(index: int, pos: Vector2, pressed: bool, time: float = -1.0) -> bool:
	var now := time if time >= 0.0 else Time.get_ticks_msec() / 1000.0
	if not visible or not shown() or rules.spent():
		_press_index = -1
		return false  # 다 쓴 흐린 단추는 누름을 먹지 않는다 (손가락은 영웅 움직이기로)
	if pressed:
		if not is_on(pos):
			return false
		_press_index = index
		_press_pos = pos
		_press_time = now
		return true
	if index != _press_index:
		return false
	_press_index = -1
	if is_on(pos) and now - _press_time <= data.tap_max_time:
		call_ally()
	return true


func handle_drag(index: int, pos: Vector2) -> bool:
	if index != _press_index or pos.distance_to(_press_pos) <= data.tap_slop:
		return false
	_press_index = -1
	return true


## 장면을 부른다 (찼으면). 불렀으면 true.
func call_ally() -> bool:
	var ev := event()
	if not shown() or ev == null or not rules.use():
		return false
	ev.set_piece.ask()
	BigMoment.fire(&"ally_call")  # 누른 순간 부름 방울 (장면 소리는 예고 뒤에 온다)
	_flash = data.flash_time
	_hint_left = 0.0
	called.emit(ev)
	return true


func _input(e: InputEvent) -> void:
	if e.device == InputEvent.DEVICE_ID_EMULATION:
		return  # 터치가 만든 마우스 (같은 누름이 터치로 이미 옴: 두 번 들어와 손가락 번호가 1000으로 덮이지 않게)
	var used := false
	if e is InputEventScreenTouch:
		var t := e as InputEventScreenTouch
		used = handle_touch(t.index, _to_local(t.position), t.pressed)
	elif e is InputEventMouseButton and (e as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := e as InputEventMouseButton
		used = handle_touch(1000, _to_local(m.position), m.pressed)
	elif e is InputEventScreenDrag:
		var d := e as InputEventScreenDrag
		if d.index == _press_index:
			if handle_drag(d.index, _to_local(d.position)):
				_hand_to_move(d.index, d.position)
			else:
				used = true
	if used:
		get_viewport().set_input_as_handled()


func _hand_to_move(index: int, screen_pos: Vector2) -> void:
	var tc := main.get_node_or_null("TouchController") as TouchController if main else null
	if tc == null:
		return
	var ev := InputEventScreenTouch.new()
	ev.index = index
	ev.position = screen_pos
	ev.pressed = true
	tc.handle_event(ev, Time.get_ticks_usec() / 1_000_000.0)


func _to_local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


## 시간으로 채우기: 판이 흐르는 동안만. 대장 등장 뒤 다시 참의 기다림은 단추가 잠깐 숨어도 (패 고르기·안내) 흐르고, 알림은 다시 보일 때 한 번.
func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	if _refill_wait > 0.0:
		_refill_wait = maxf(_refill_wait - delta, 0.0)
	if not shown():
		return
	var announce := false
	if _refill_wait == 0.0 and not rules.spent():
		_refill_wait = -1.0
		_refill_line = true
		announce = true
	if rules.tick(delta):  # 쓴 뒤 다시 찬 때만 (uses > 1). 처음부터 찬 판은 조용히 (사용자 12-21: 안내는 튜토리얼에서)
		_refill_wait = -1.0  # 같은 틀에 둘이 겹쳐도 알림은 한 번
		announce = true
	elif _refill_wait == 0.0:
		_refill_wait = -1.0  # 기다리는 사이 다 써 버림: 알릴 것 없음
	if announce:
		_announce()
	if GameTime.clock.is_valid() and rules.ready():  # 시뮬: 차면 바로 누른다 (사람도 곧 누른다)
		call_ally()


## 다시 찼음을 알린다 (번쩍임·안내 줄·소리 한 번).
func _announce() -> void:
	announces += 1
	_flash = data.flash_time
	var sb: Variant = main.hud.get(&"summon_button") if main and main.hud else null
	if _refill_line and is_instance_valid(sb) and sb is HomeSummonButton and (sb as HomeSummonButton).saying_refill():
		return  # 두 단추가 함께 다시 찼다: 줄과 소리는 함께 싸우기 단추가 한 번만
	_hint_left = data.hint_time
	if Feedback.instance and not GameTime.clock.is_valid() and not BigMoment.fire(&"ally_ready"):  # 처치 확인음과 구별
		Feedback.instance.play(data.ready_sfx, 0.1)


func _process(delta: float) -> void:
	_flash = maxf(_flash - delta, 0.0)
	_hint_left = maxf(_hint_left - delta, 0.0)
	if _hint_left <= 0.0:
		_refill_line = false
	var key := _look_key()
	var anim := _flash > 0.0 or _hint_left > 0.0
	if key != _last_key or anim or _was_anim:  # 그림이 바뀔 때만 다시 그린다 (끊김 12-18), 번쩍·안내가 끝난 틀에 한 번 더
		_last_key = key
		queue_redraw()
	_was_anim = anim


## 그림을 정하는 것들 (차오름은 1/1000 바퀴 단위 — 고리에서 반 화소 안). 번쩍·안내 글이 도는 동안은 매 틀 그린다.
func _look_key() -> Array:
	var on := shown()
	if not on:
		return [false]
	var sb: Variant = main.hud.summon_button if main and main.hud else null
	var hs := sb as HomeSummonButton if is_instance_valid(sb) else null
	var lifted := hs != null and hs.shown() and (hs._hint_left > 0.0 or hs._line_left > 0.0)
	return [true, rules.ready(), rules.spent(), roundi(rules.fill() * 1000.0), _press_index, size, event(), GameSettings.skill_button_enabled, lifted]


func _draw() -> void:
	if not shown():
		return
	var c := center()
	var r := data.radius
	var ok := rules.ready()
	var dim := rules.spent()
	var s := 0.92 if _press_index != -1 else 1.0 + 0.15 * _flash / data.flash_time
	var rim := HomeSummonData.RIM
	var mod := Color(1, 1, 1, data.spent_alpha) if dim else Color.WHITE  # 다 썼으면 흐리게 (사라지지 않는다)
	draw_circle(c, (r + rim) * s, UiStyle.LACQUER * mod)
	_draw_face(c, r * s, ok, mod)
	draw_arc(c, (r + rim) * s, 0.0, TAU, 48, (UiStyle.GOLD if ok else UiStyle.GOLD_DIM) * mod, 3.0 if ok else 2.0)
	if not ok and rules.fill() > 0.0:  # 차오르는 고리 (위에서 시계 방향)
		draw_arc(c, (r + rim) * s, -PI * 0.5, -PI * 0.5 + TAU * rules.fill(), 48, UiStyle.GOLD, 4.0)
	if _hint_left > 0.0 and ok:
		var a := clampf(_hint_left / 0.4, 0.0, 1.0)
		var nm := event().data.call_name if event() else ""
		var txt := Loc.t(data.ready_text) % Loc.t(nm) if nm != "" else Loc.t("아군 부르기")
		if _refill_line:
			txt = Loc.t(data.refill_text)
		var w := UiStyle.BODY_FONT.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, data.font_px).x
		var x := clampf(c.x - w * 0.5, 16.0, maxf((size.x if size.x > 0.0 else get_viewport_rect().size.x) - w - 16.0, 16.0))
		var lift := 0.0
		var sb: Variant = main.hud.summon_button if main and main.hud else null  # 담아 둔 노드: 살아 있나 먼저 (test_freed_cast)
		var hs := sb as HomeSummonButton if is_instance_valid(sb) else null
		if hs and hs.shown() and (hs._hint_left > 0.0 or hs._line_left > 0.0):  # 함께 싸우기 안내·대사와 같은 높이면 한 줄 위로
			lift = data.font_px + 14.0
		var by := c.y - r - rim - 14.0 - lift
		var fp := float(data.font_px)
		InkPaint.wash_rect(self, Rect2(x - fp, by - fp * 1.15, w + fp * 2.0, fp * 1.65), Color(0.02, 0.02, 0.04, 0.7 * a))  # 흙빛 바탕에 금빛 글이 묻히지 않게 (12-28)
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(x, by), txt, data.font_px, Color(UiStyle.GOLD, a), -1, Color(0, 0, 0, 0.8 * a), 5)


func _draw_face(c: Vector2, r: float, ok: bool, mod: Color = Color.WHITE) -> void:
	var tint := (Color.WHITE if ok else Color(0.45, 0.45, 0.45)) * mod
	var ev := event()
	var tex: Texture2D = ev.data.call_icon if ev else null
	draw_circle(c, r, Color(0.86, 0.82, 0.72) * tint)  # 한지 바탕
	if tex:
		_build_circle(ev.data)
		draw_set_transform(c, 0.0, Vector2.ONE * (r / 50.0))
		draw_polygon(_circle_pts, PackedColorArray([tint]), _circle_uvs, tex)
		draw_set_transform(Vector2.ZERO)
	if _flash > 0.0:
		draw_circle(c, r, Color(1, 0.95, 0.7, 0.6 * _flash / data.flash_time))


func _build_circle(d: BattleEventData) -> void:
	if _circle_of == d:
		return
	_circle_of = d
	_circle_pts.clear()
	_circle_uvs = icon_uvs(d)
	for i in _circle_uvs.size():
		_circle_pts.append(Vector2.from_angle(TAU * i / _circle_uvs.size()) * 50.0)


## 순수: 둥근 테의 점마다 그림의 어디를 쓰나 (BattleEventData.call_icon_center·call_icon_zoom).
static func icon_uvs(d: BattleEventData) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 40:
		out.append(d.call_icon_center + Vector2.from_angle(TAU * i / 40.0) * 0.5 / maxf(d.call_icon_zoom, 0.1))
	return out
