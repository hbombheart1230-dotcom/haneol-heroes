class_name HomeSummonButton
extends Control
## 주인 영웅 부르기 단추 (원정 전장에서만, HomeSummonData): 오른쪽 아래 기술 표시 줄 왼쪽 둥근 초상 단추 (그 전장 주인 영웅 얼굴).
## 누르면 주인 영웅이 나타나 같이 싸운다 (AllyHero: 컷인 + 대사 HeroLines.Case.SUMMON + 부르기 기술 + 연타).
## 다시 차는 때는 HomeSummonData.recharge_rule (지금 = 아군 지원과 같음): 번쩍임·소리·한 줄 안내. 쓸 수 없으면 어둡게.
## 숨김: 판 중이 아님, 영웅 고르기, 패 고르기(BATTLE_TEXT), 조작 안내 중.

signal summoned(home: HeroData)

var main: Node
var rules := HomeSummonRules.new()
var data: HomeSummonData
var hint := ""
var _hint_left := 0.0
var line := ""
var _line_left := 0.0
var pair_queue := PairLineQueue.new()  # 짝 말: 한 줄 대사 뒤에 이어 띄운다
var _press_index := -1
var _press_pos := Vector2.ZERO
var _press_time := 0.0
var _begun := false
var ally: AllyHero
## 이 판에 단추가 있었나(원정)·한 번이라도 불렀나 (쓰러짐 화면 안내용, DefeatHint).
var offered := false
var used := false
var _flash := 0.0
## 대장 등장으로 다시 찼다: 이 시간 뒤에 알린다 (AllyCallData.refill_delay, 아군 지원 단추와 같은 때·번쩍임·소리·한 줄). 음수 = 없음.
var _refill_wait := -1.0
var _circle_pts := PackedVector2Array()
var _circle_uvs := PackedVector2Array()


## Main HUD에 붙인다.
static func attach(m: Node) -> HomeSummonButton:
	var b := HomeSummonButton.new()
	b.main = m
	m.hud.add_child(b)
	return b


func _ready() -> void:
	data = rules.data
	add_to_group(SealChoice.BATTLE_TEXT)  # 패 고르기 화면 동안 숨김
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	if main and main.spawner:
		main.spawner.boss_spawned.connect(func(_b: Enemy) -> void: on_boss())
	var badge: Variant = main.hud.get(&"badge") if main and main.hud else null  # 영웅 피가 판마다 처음 25% 아래로 (LowHpCue; 시험의 가짜 HUD엔 없음)
	if badge is HeroBadge:
		(badge as HeroBadge).low.low_hp_entered.connect(on_low_hp)


## 영웅 피가 처음 25% 아래로 (LowHpRefill): 쿨 중이면 바로 다 참 + 빛남 한 번(소리 한 번), 이미 찼으면 빛남만. 단추가 안 보이는 판은 조용히.
func on_low_hp() -> void:
	fill_now()


## 바로 한 번 채움 (피 25%, 대장 싸움 중 정예 처치 = BossNoCards). 쿨 중이던 것이 실제로 찼으면 true.
func fill_now() -> bool:
	if not rules.active():
		return false
	var refilled := LowHpRefill.apply(rules, null)["summon"] as bool
	if refilled and not rules.by_clock() and ally_here():  # 아직 같이 싸우는 중: 물러간 뒤 알린다
		_refill_wait = 0.0
		return refilled
	if not shown():
		return refilled
	_flash = 0.35
	if refilled and Feedback.instance and not BigMoment.fire(&"ally_ready"):  # 처치 확인음과 구별
		Feedback.instance.play(&"confirm_kill", 0.1)
	return refilled


## 판이 시작된 뒤 한 번: 주인 영웅 찾기.
func begin() -> void:
	_begun = true
	var hero: HeroData = main.player.hero if main.player else null
	if rules.begin(main.heroes, hero, main.run_stage_id()):
		offered = true
		DashLookFx.warm(rules.home)  # 불려 올 영웅의 내닫기 잔상 그림 (누르는 틀에 읽느라 끊기지 않게)
		if not _ally_is_3d(rules.home) and rules.home.sprite_sheet:  # 2D로 그려질 영웅이면 시트 전체를 지금 (누르는 틀에 읽으면 끊김, Codex 15.1)
			rules.home.sprite_sheet.preload_textures()
		_say_hint(data.hint_text)
		if not rules.by_clock():
			FirstTimeTip.notify(&"summon_ready")  # 처음부터 차 있으니 첫 원정 시작에 두 줄 안내 (한 번만)


## 불려 올 영웅이 3D로 그려지는지 (Live3DSwitch가 켜져 있고 그 영웅 3D 자료·모델이 있음). 3D면 구운 칸은 내닫기 잔상 한 장만 쓴다.
## autoload 이름(Live3DSwitch)을 직접 쓰지 않는다: -s 실행(자동 조작)은 autoload 등록 전에 컴파일해 판 연결이 통째로 끊겼다 (2026-12-04).
static func _ally_is_3d(h: HeroData) -> bool:
	return (load("res://scripts/art/live3d/live3d_switch.gd") as GDScript).call("enabled") and (load("res://scripts/player/player_view_3d.gd") as GDScript).call("live_data", h) != null


func on_boss() -> void:
	if rules.on_boss():
		_refill_wait = AllyCallData.get_default().refill_delay


## 대장 등장으로 다시 찼음을 알릴 때인가. 기다림은 단추가 잠깐 숨어도 흐르고, 알림은 다시 보일 때 한 번 (AllyCallButton과 같게).
func _tick_refill(delta: float) -> void:
	if _refill_wait > 0.0:
		_refill_wait = maxf(_refill_wait - delta, 0.0)
	if _refill_wait != 0.0 or not shown() or ally_here():
		return
	_refill_wait = -1.0
	if not rules.can_use():
		return  # 기다리는 사이 써 버림
	_flash = 0.35
	_say_hint(AllyCallData.get_default().refill_text)
	if Feedback.instance and not GameTime.clock.is_valid() and not BigMoment.fire(&"ally_ready"):
		Feedback.instance.play(AllyCallData.get_default().ready_sfx, 0.1)


## 지금 '다시 왔다' 줄을 띄우는 중인가 (아군 지원 단추가 같은 줄·소리를 겹치지 않게 본다).
func saying_refill() -> bool:
	return _hint_left > 0.0 and hint == Loc.t(AllyCallData.get_default().refill_text)


func _say_hint(fmt: String) -> void:
	hint = Loc.t(fmt) % Loc.t(rules.home.display_name) if fmt.contains("%s") else Loc.t(fmt)
	_hint_left = data.hint_time


func shown() -> bool:
	if main == null or not rules.active() or main.waiting_pick or not main.state.is_playing():
		return false
	return not (main.tutorial_director and main.tutorial_director.running())


## 다 써서 흐린 모습인가 (아군 지원 단추와 같은 모습: 고리·횟수 없이 흐리게 기다린다). 시계 규칙이면 예전처럼 고리가 찬다.
func spent() -> bool:
	return not rules.by_clock() and (not rules.can_use() or ally_here())


## 부른 영웅이 아직 싸우는 중인가: 그 사이 다시 차도 겹쳐 부를 수 없으니 흐리게 두고, 물러간 뒤에 찬 모습과 알림.
func ally_here() -> bool:
	return ally != null and is_instance_valid(ally) and ally.active()


func center() -> Vector2:
	return data.button_center(_view_size(), GameSettings.skill_button_enabled)


func _view_size() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


func is_on(pos: Vector2) -> bool:
	return pos.distance_to(center()) <= data.button_radius + 12.0


## 누름 처리 (테스트에서 직접 부른다). 단추 위의 누름이면 true (영웅 조작으로 넘기지 않음).
func handle_touch(index: int, pos: Vector2, pressed: bool, time: float = -1.0) -> bool:
	var now := time if time >= 0.0 else Time.get_ticks_msec() / 1000.0
	if not visible or not shown() or spent():
		_press_index = -1
		return false  # 다 쓴 흐린 단추는 누름을 먹지 않는다 (아군 지원 단추와 같게: 손가락은 영웅 움직이기로)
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
	if is_on(pos) and now - _press_time <= data.tap_max_time:  # 짧게 톡 누른 것만 (꾹·끌기는 부르지 않음)
		summon()
	return true


## 누른 손가락이 끌림. 반환: 움직이기로 넘겼으면 true (그 뒤 끌기·떼기는 영웅 조작이 받는다).
func handle_drag(index: int, pos: Vector2) -> bool:
	if index != _press_index or pos.distance_to(_press_pos) <= data.tap_slop:
		return false
	_press_index = -1
	return true


## 주인 영웅을 부른다 (찼으면, 이미 와 있지 않으면). 나타났으면 true.
func summon() -> bool:
	if not shown() or not rules.can_use() or (ally and is_instance_valid(ally) and ally.active()):
		return false
	ally = AllyHero.spawn(main, rules)
	if ally == null:
		return false
	rules.use()
	used = true
	_flash = 0.35
	_hint_left = 0.0
	var hl := HeroLines.for_hero(rules.home.id)
	line = hl.line(HeroLines.Case.SUMMON) if hl and GameSettings.story_enabled else ""
	_line_left = data.line_time if line != "" else 0.0
	_start_pair_lines()
	summoned.emit(rules.home)
	return true


## 쓰러졌을 때 결과 화면에 띄울 안내 줄 (없으면 빈 배열).
func defeat_lines() -> PackedStringArray:
	var st: GameState = main.get("state") if main else null
	if st == null or st.result != GameState.Result.DEFEAT:
		return PackedStringArray()
	return DefeatHint.summon_lines(offered, used, rules.home.display_name if rules.home else "")


## 손님(지금 영웅)·주인 짝의 말을 줄 세운다 (이야기 끔이면 없음, 짝이 없으면 한 줄 대사만).
func _start_pair_lines() -> void:
	pair_queue.clear()
	var set_ := HeroPairLines.get_default()
	var guest: HeroData = main.player.hero if main and main.player else null
	if set_ == null or guest == null or not GameSettings.story_enabled:
		return
	pair_queue.start(set_.lines_for(guest.id, rules.home.id))


## 지금 줄이 끝났으면 다음 짝 말을 띄운다 (마지막 줄은 주인이 물러난 뒤).
func _next_pair_line() -> void:
	if not GameSettings.story_enabled:  # 싸움 중에 이야기를 끄면 남은 짝 말도 접는다
		pair_queue.clear()
		line = ""  # 떠 있는 줄도 바로 접는다 (기존 한 줄 대사 포함)
		_line_left = 0.0
		return
	if _line_left > 0.0 or pair_queue.pending() == 0:
		return
	var here := ally != null and is_instance_valid(ally) and ally.active()
	var s := pair_queue.take(here)
	if s != "":
		line = s
		_line_left = data.line_time


func _input(event: InputEvent) -> void:
	var used := false
	if event is InputEventScreenTouch:
		var t := event as InputEventScreenTouch
		used = handle_touch(t.index, _to_local(t.position), t.pressed)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		used = handle_touch(1000, _to_local(m.position), m.pressed)
	elif event is InputEventScreenDrag:
		var d := event as InputEventScreenDrag
		if d.index == _press_index:
			if handle_drag(d.index, _to_local(d.position)):
				_hand_to_move(d.index, d.position)  # 이 끌기부터는 영웅 조작으로 (처리했다고 표시하지 않음)
			else:
				used = true  # 아직 단추 위의 작은 흔들림
	if used:
		get_viewport().set_input_as_handled()


## 단추에서 시작해 끌린 손가락을 영웅 조작에 누름으로 넘긴다 (움직이려던 손가락).
func _hand_to_move(index: int, screen_pos: Vector2) -> void:
	var tc := main.get_node_or_null("TouchController") as TouchController if main else null
	if tc == null:
		return
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = screen_pos
	e.pressed = true
	tc.handle_event(e, Time.get_ticks_usec() / 1_000_000.0)


## 화면 좌표 → 이 칸 좌표 (HUD는 화면 전체).
func _to_local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


## 시간으로 채우기: 판이 흐르는 동안만 (패 고르기·조작 안내·멈춤 동안은 멈춘다).
func _physics_process(delta: float) -> void:
	if get_tree().paused:
		return
	_tick_refill(delta)
	if not shown():
		return
	if rules.tick(delta):  # 다 찼다: 번쩍임·소리·한 줄 안내
		_flash = 0.35
		_say_hint(data.hint_more_text)
		FirstTimeTip.notify(&"summon_ready")  # 처음 찼을 때 두 줄 안내 (한 번만)
		if Feedback.instance and not BigMoment.fire(&"ally_ready"):
			Feedback.instance.play(&"confirm_kill", 0.1)


func _process(delta: float) -> void:
	if main == null:
		return
	if not _begun and main.state.is_playing() and not main.waiting_pick:
		begin()
	_hint_left = maxf(_hint_left - delta, 0.0)
	if shown() and not get_tree().paused:  # 고르기·멈춤 중에는 줄이 안 보이게 지나가지 않는다
		_line_left = maxf(_line_left - delta, 0.0)
	_next_pair_line()
	_flash = maxf(_flash - delta, 0.0)
	queue_redraw()


func _draw() -> void:
	if not shown():
		return
	var c := center()
	var r := data.button_radius
	var ok := rules.can_use() and not spent()
	var pressed := _press_index != -1
	var s := 0.92 if pressed else 1.0 + 0.15 * _flash / 0.35
	var mod := Color(1, 1, 1, AllyCallData.get_default().spent_alpha) if spent() else Color.WHITE  # 아군 지원 단추와 같은 흐림
	draw_circle(c, (r + HomeSummonData.RIM) * s, UiStyle.LACQUER * mod)
	_draw_face(c, r * s, ok, mod)
	draw_arc(c, (r + HomeSummonData.RIM) * s, 0.0, TAU, 48, (UiStyle.GOLD if ok else UiStyle.GOLD_DIM) * mod, 3.0 if ok else 2.0)
	if not ok and rules.fill() > 0.0:  # 차오르는 고리 (위에서 시계 방향)
		draw_arc(c, (r + HomeSummonData.RIM) * s, -PI * 0.5, -PI * 0.5 + TAU * rules.fill(), 48, UiStyle.GOLD, 4.0)
	if rules.by_clock():
		_draw_count(c + Vector2(r * 0.72, r * 0.72) * s, ok)
	var ty := c.y - r - HomeSummonData.RIM - data.text_gap  # 단추 위, 오른쪽 끝 맞춤 (오른쪽 기술 줄 위)
	if _line_left > 0.0:
		var a := clampf(_line_left / 0.4, 0.0, 1.0)
		_text_right(UiStyle.TITLE_FONT, ty, line, data.font_px + 6, Color(UiStyle.PAPER, a), Color(UiStyle.INK, 0.9 * a), 7)
	elif _hint_left > 0.0 and ok:
		var a := clampf(_hint_left / 0.4, 0.0, 1.0)
		_text_right(UiStyle.BODY_FONT, ty, hint, data.font_px, Color(UiStyle.GOLD, a), Color(0, 0, 0, 0.8 * a), 5)


## 남은 횟수 도장 (시계 규칙만: 아군 지원 단추에는 없다).
func _draw_count(st: Vector2, ok: bool) -> void:
	draw_circle(st, 17.0, UiStyle.GOLD if ok else UiStyle.GOLD_DIM)
	draw_circle(st, 14.5, UiStyle.SEAL_INK if ok else Color(0.3, 0.25, 0.22))
	UiStyle.text(self, UiStyle.TITLE_FONT, st + Vector2(-14.5, 8.0), str(rules.charges), 22, Ink.PAPER, 29.0,
		Color(0, 0, 0, 0.0), 0)


## 오른쪽 끝을 화면 오른쪽 - text_right에 맞춘 한 줄 (넘치면 왼쪽 끝 16px에서 시작).
func _text_right(font: Font, y: float, s: String, px: int, col: Color, outline: Color, outline_px: int) -> void:
	var w := font.get_string_size(Loc.t(s), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := maxf(_view_size().x - data.text_right - w, 16.0)
	UiStyle.text(self, font, Vector2(x, y), s, px, col, -1, outline, outline_px)


func _draw_face(c: Vector2, r: float, ok: bool, mod: Color = Color.WHITE) -> void:
	var hero := rules.home
	var tint := (Color.WHITE if ok else Color(0.45, 0.45, 0.45)) * mod
	if hero.portrait:
		_build_circle()
		draw_circle(c, r, hero.body_color.darkened(0.55) * mod)
		draw_set_transform(c, 0.0, Vector2.ONE * (r / 50.0))
		draw_polygon(_circle_pts, PackedColorArray([tint]), _circle_uvs, hero.portrait)
		draw_set_transform(Vector2.ZERO)
	else:
		draw_circle(c, r, hero.body_color * tint)
	if _flash > 0.0:
		draw_circle(c, r, Color(1, 0.95, 0.7, 0.6 * _flash / 0.35))


func _build_circle() -> void:
	if not _circle_pts.is_empty():
		return
	for i in 40:
		var d := Vector2.from_angle(TAU * i / 40.0)
		_circle_pts.append(d * 50.0)
		_circle_uvs.append(Vector2(0.5, 0.5) + d * 0.5)
