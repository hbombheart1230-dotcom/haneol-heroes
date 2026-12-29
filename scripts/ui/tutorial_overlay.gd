class_name TutorialOverlay
extends Control
## 조작 안내 띠: 화면 아래쪽에 붓글씨 제목·설명, 왼쪽에 손가락 동작 그림, 단계 점, 왼쪽 위 "건너뛰기".
## 게임 입력은 막지 않는다 (건너뛰기 단추만 받는다). 진행은 TutorialProgress.

signal skipped

var run: TutorialProgress
## 설명을 고르는 데 쓰는 영웅 id와 물결 모드 여부 (TutorialDirector가 연다).
var hero_id: StringName = &""
## 단계 이벤트 → 그 영웅의 기술 이름 (TutorialDirector가 기술 데이터에서 채운다).
var skill_names: Dictionary = {}
const SKILL_NAME_PX := 36
const SKILL_NAME_GAP := 36.0
var waves: bool = false
## 기술 단추 자리 (모아 치기 단계에서 비추고, 띠가 비킨다. 기술 단추를 켠 판만: 화면 좌표 Rect2, 비면 안 비춘다). TutorialDirector가 정한다.
var charge_spot: Callable = Callable()
var _t: float = 0.0
var _finish_left: float = 0.0
var _press_index := -1


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_to_group(SealChoice.BATTLE_TEXT)  # 패 고르기 화면 동안 숨김 (패와 "고르세요" 글이 띠를 덮었다)
	hide()


func open(p: TutorialProgress) -> void:
	run = p
	_t = 0.0
	_finish_left = 0.0
	run.finished.connect(func() -> void: _finish_left = 1.6, CONNECT_ONE_SHOT)
	show()


func is_open() -> bool:
	return visible


func _vp() -> Vector2:
	return size if size.x > 0.0 else get_viewport_rect().size


func banner_rect() -> Rect2:
	var vp := _vp()
	var s := run.current() if run else null
	var low := Rect2(16.0, vp.y - 470.0, vp.x - 32.0, 210.0)  # 아래쪽 (무대 제목은 안내가 끝난 뒤에 나온다)
	# 기술 단추를 켠 판: 아래 띠가 단추를 덮으면 어느 단계든 위로 올린다 (비춤 고리 몫 18)
	var button: Rect2 = charge_spot.call() if charge_spot.is_valid() else Rect2()
	if (s and s.banner_top) or (button.size != Vector2.ZERO and low.intersects(button.grow(18.0))):  # 위: 건너뛰기 단추와 왼쪽 위 영웅 묶음(HeroBadge) 아래
		return Rect2(16.0, maxf(skip_rect().end.y + 20.0, HeroBadge.BOTTOM + 16.0), vp.x - 32.0, 210.0)
	return low


## 위쪽 가운데 (HUD (다): 왼쪽 위는 영웅 묶음, 오른쪽 위는 톱니 단추·시계, 위 가운데는 우두머리 띠 자리인데
## 조작 안내 중엔 우두머리가 없다).
func skip_rect() -> Rect2:
	return Rect2(_vp().x * 0.5 - 90.0, 40.0, 180.0, 60.0)


func handle_touch(index: int, pos: Vector2, pressed: bool) -> bool:
	if not visible or run == null or run.is_done():
		return false
	if pressed:
		if skip_rect().grow(10.0).has_point(pos):
			_press_index = index
			return true
		return false
	if index != _press_index:
		return false
	_press_index = -1
	if skip_rect().grow(10.0).has_point(pos):
		run.skip()
		Feedback.ui()
		skipped.emit()
	return true


func _input(event: InputEvent) -> void:
	var used := false
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		used = handle_touch(e.index, e.position, e.pressed)
	elif event is InputEventMouseButton and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
		var m := event as InputEventMouseButton
		used = handle_touch(1000, m.position, m.pressed)
	if used:
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	if run and run.is_done():
		_finish_left -= delta
		if _finish_left <= 0.0:
			hide()
	queue_redraw()


func _draw() -> void:
	if run == null:
		return
	var b := banner_rect()
	if run.is_done():
		var a := clampf(_finish_left, 0.0, 1.0)
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(0, b.get_center().y + 30), run.data.finish_caption, 84,
			Color(UiStyle.GOLD, a), _vp().x)
		return
	var s := run.current()
	UiStyle.panel(self, b, Color(UiStyle.LACQUER, 0.82), UiStyle.GOLD)
	var text_x := b.position.x + 150.0
	var text_w := b.size.x - 170.0
	_draw_title(s, text_x, b.position.y + 70, text_w)
	var hint := s.text_for(hero_id, GameSettings.skill_button_enabled, waves)
	if run.held() and s.done_hint != "":  # 해냈지만 아직 넘기지 않는 동안: 방금 한 것이 무엇인지
		hint = s.done_hint
	var lines := Loc.t(hint).split("\n")
	for i in lines.size():
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(text_x, b.position.y + 114 + i * 34), lines[i], UiStyle.BODY_PX,
			UiStyle.PAPER, text_w)
	_draw_gesture(s.event, Vector2(b.position.x + 78.0, b.get_center().y))
	_draw_charge_spot(s.event)
	_draw_dots(b)
	UiStyle.button(self, skip_rect(), "건너뛰기", UiStyle.BUTTON_PX, _press_index != -1)


## 제목(금빛) 오른쪽에 이 단계 기술의 이름 (한지빛, 그 영웅의 기술 데이터에서; 강화 패에 나오는 이름과 같다).
## 둘을 한 묶음으로 가운데에 놓고, 이름은 남은 폭에 맞게 줄인다. 기술 이름이 없는 단계는 제목만 가운데.
func _draw_title(s: TutorialStep, x: float, y: float, text_w: float) -> void:
	var skill := String(skill_names.get(s.event, ""))
	if skill == "":
		UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(x, y), s.caption, 52, UiStyle.GOLD, text_w)
		return
	var cap_w := UiStyle.TITLE_FONT.get_string_size(Loc.t(s.caption), HORIZONTAL_ALIGNMENT_LEFT, -1, 52).x
	var px := BossBanner.fit_px(skill, SKILL_NAME_PX, text_w - cap_w - SKILL_NAME_GAP)
	var name_w := UiStyle.TITLE_FONT.get_string_size(Loc.t(skill), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var left := x + (text_w - (cap_w + SKILL_NAME_GAP + name_w)) * 0.5
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(left, y), s.caption, 52, UiStyle.GOLD)
	UiStyle.text(self, UiStyle.TITLE_FONT, Vector2(left + cap_w + SKILL_NAME_GAP, y), skill, px, UiStyle.PAPER)


## 단계 점 (지난 단계 금색, 지금 단계는 진행률만큼 차오름).
func _draw_dots(b: Rect2) -> void:
	var n := run.data.steps.size()
	var gap := 22.0
	var x0 := b.get_center().x - (n - 1) * gap * 0.5 + 75.0
	for i in n:
		var c := Vector2(x0 + i * gap, b.end.y - 18.0)
		draw_circle(c, 6.0, Color(UiStyle.GOLD_DIM, 0.5))
		if i < run.index:
			draw_circle(c, 6.0, UiStyle.GOLD)
		elif i == run.index:
			draw_arc(c, 6.0, -PI * 0.5, -PI * 0.5 + TAU * run.ratio(), 16, UiStyle.GOLD, 3.0)


## 지금 단계에서 비출 자리 (모아 치기 단계 + 단추를 켠 판만, 아니면 빈 Rect2).
func spot_rect(event: StringName) -> Rect2:
	if event != &"skill_charge" or not charge_spot.is_valid():
		return Rect2()
	return charge_spot.call()


## 모아 치기 단계: 기술 단추를 금빛 고리로 비추고, 꾹 누르는 동안 차오르는 호를 보인다 (단추를 켠 판만).
func _draw_charge_spot(event: StringName) -> void:
	var r := spot_rect(event)
	if r.size == Vector2.ZERO:
		return
	var c := r.get_center()
	var rad := r.size.x * 0.5 + 12.0
	var pulse := 0.5 + 0.5 * sin(_t * 4.0)
	draw_arc(c, rad + 6.0 * pulse, 0.0, TAU, 48, Color(UiStyle.GOLD, 0.55 + 0.4 * pulse), 6.0)
	var hold := fmod(_t, 2.0) / 2.0  # 꾹 누름: 2초 주기로 차오르는 호
	draw_arc(c, rad - 10.0, -PI * 0.5, -PI * 0.5 + TAU * hold, 40, Color(1, 1, 1, 0.9), 5.0)


## 손가락 동작 그림: 끌기(좌우로 미끄러짐) · 튕기기(빠른 획) · 톡(퍼지는 원) · 꾹(차오르는 고리)
## · 회피(붉은 원 밖으로 튕겨 나감) · 반격(피한 자리 옆에서 톡, 금빛 베기).
func _draw_gesture(event: StringName, c: Vector2) -> void:
	var finger := Color(UiStyle.PAPER, 0.9)
	var t := fmod(_t, 1.6) / 1.6
	match event:
		&"move":
			var x := sin(_t * 2.4) * 34.0
			draw_line(c + Vector2(-34, 0), c + Vector2(34, 0), Color(UiStyle.GOLD, 0.35), 4.0)
			draw_circle(c + Vector2(x, 0), 14.0, finger)
		&"dash", &"skill_dash":
			var p := ease(t, 0.3) * 70.0 - 35.0
			draw_line(c + Vector2(-35, 18), c + Vector2(p, 18 - (p + 35) * 0.6), Color(UiStyle.GOLD, 0.8 * (1.0 - t)), 6.0)
			draw_circle(c + Vector2(p, 18 - (p + 35) * 0.6), 12.0, finger)
			if event == &"skill_dash" and t > 0.6:
				draw_arc(c + Vector2(35, -24), 10.0 + (t - 0.6) * 60.0, 0.0, TAU, 24, Color(UiStyle.GOLD, 1.6 - t), 3.0)
		&"skill_tap":  # 톡·톡·톡 세 번 차례로 퍼지는 원과 1·2·3 점, 이어 넷째 톡: 크게 퍼지는 원 (연타 마무리)
			var k := mini(int(t * 4.0), 3)
			var tt := fmod(t * 4.0, 1.0)
			draw_circle(c, 12.0, finger)
			if k < 3:
				draw_arc(c, 14.0 + tt * (20.0 + k * 8.0), 0.0, TAU, 24, Color(UiStyle.GOLD, 1.0 - tt), 3.0 + k)
			else:
				draw_arc(c, 14.0 + tt * 40.0, 0.0, TAU, 28, Color(UiStyle.GOLD, 1.0 - tt), 5.0)
			for i in 3:
				draw_circle(c + Vector2(-16 + i * 16, 34), 4.0, UiStyle.GOLD if i < k or k == 3 else Color(UiStyle.GOLD_DIM, 0.5))
		&"skill_charge":
			draw_circle(c, 12.0, finger)
			draw_arc(c, 26.0, -PI * 0.5, -PI * 0.5 + TAU * t, 32, UiStyle.GOLD, 5.0)
		&"evade":  # 붉은 예고 원이 차오르고, 손가락이 원 밖으로 튕겨 나간다
			_draw_warn_circle(c + Vector2(-14, 0), minf(t * 1.6, 1.0))
			var out := ease(clampf((t - 0.45) / 0.3, 0.0, 1.0), 0.3)
			var f := c + Vector2(-14 + out * 58.0, -out * 26.0)
			if out > 0.0:
				draw_line(c + Vector2(-14, 0), f, Color(UiStyle.GOLD, 0.8 * (1.0 - t)), 6.0)
			draw_circle(f, 12.0, finger)
		&"skill_counter":  # 원 밖에서 톡 → 원 쪽으로 금빛 베기
			_draw_warn_circle(c + Vector2(-22, 6), 0.35)
			var f := c + Vector2(30, -18)
			draw_circle(f, 12.0, finger)
			draw_arc(f, 14.0 + t * 26.0, 0.0, TAU, 24, Color(UiStyle.GOLD, 1.0 - t), 3.0)
			if t > 0.3:
				var k := clampf((t - 0.3) / 0.25, 0.0, 1.0)
				draw_line(c + Vector2(-48, -16), c + Vector2(-48 + 56 * k, -16 + 44 * k), Color(UiStyle.GOLD, 1.2 - t), 5.0)
		&"upgrade":  # 카드 셋 중 가운데를 톡
			for k in 3:
				var cr := Rect2(c + Vector2(-46 + k * 32, -26), Vector2(26, 40))
				draw_rect(cr, Color(UiStyle.LACQUER, 0.9))
				draw_rect(cr, UiStyle.GOLD if k == 1 and t > 0.5 else Color(UiStyle.GOLD_DIM, 0.8), false, 2.0)
			draw_circle(c + Vector2(-7, 6), 9.0, finger)
			if t > 0.5:
				draw_arc(c + Vector2(-7, 6), 10.0 + (t - 0.5) * 30.0, 0.0, TAU, 20, Color(UiStyle.GOLD, 1.0 - t), 3.0)
		_:
			draw_circle(c, 16.0, Color(0.55, 0.85, 0.5, 0.5 + 0.3 * sin(_t * 4.0)))  # 탕약 빛


## 적의 붉은 예고 원 (k: 0~1 차오름).
func _draw_warn_circle(c: Vector2, k: float) -> void:
	draw_circle(c, 32.0, Color(UiStyle.SEAL, 0.12 + 0.3 * k))
	draw_arc(c, 32.0, 0.0, TAU, 32, Color(UiStyle.SEAL, 0.85), 3.0)
