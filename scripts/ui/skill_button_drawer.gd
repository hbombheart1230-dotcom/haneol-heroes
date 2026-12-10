class_name SkillButtonDrawer
extends RefCounted
## 스킬 입력 UI 그리기 (HUD에서 호출).
## - 버튼(설정에서 켰을 때): 지금 발동할 기술을 색·이름으로, 쿨타임은 어두운 부채꼴로, 충전량은 고리로.
## - 버튼이 꺼져 있을 때: 기술 3개의 쿨타임만 작게 표시 (제스처 조작용).
## - 버튼 켜기/끄기 토글.


## 버튼 없이 제스처로 쓸 때 오른쪽 아래 기술 셋 표시 줄의 자리 (조작 안내 화면도 이 값으로 가리킨다).
const STATUS_R := 32.0
const STATUS_RIGHT := 60.0
const STATUS_BOTTOM := 74.0
const STATUS_GAP := 84.0
const STATUS_COUNT := 3


## 기술 셋 표시 줄 전체 (이름 글자 위·설명 글자 아래 포함).
static func status_rect(vp: Vector2) -> Rect2:
	var right := vp.x - STATUS_RIGHT + STATUS_R + 12.0
	var left := vp.x - STATUS_RIGHT - (STATUS_COUNT - 1) * STATUS_GAP - STATUS_R - 12.0
	var top := vp.y - STATUS_BOTTOM - STATUS_R - 30.0
	return Rect2(left, top, right - left, STATUS_R * 2.0 + 62.0)


static func draw(canvas: CanvasItem, controller: TouchController, font: Font) -> void:
	var sc := controller.skill_caster
	_draw_counter_prompt(canvas, controller, sc, font)
	if controller.skill_button_enabled:
		_draw_button(canvas, controller, sc, font)
	else:
		_draw_status(canvas, controller, sc, font)


## 회피 성공 후 반격 가능 시간: 화면 가장자리 강조 + "반격!" + 남은 시간 막대.
static func _draw_counter_prompt(canvas: CanvasItem, controller: TouchController, sc: SkillCaster, font: Font) -> void:
	var left := sc.counter_time_left()
	if left <= 0.0 or sc.kit == null or sc.kit.counter == null:
		return
	var size := controller.viewport_size()
	var k := clampf(left / maxf(sc.kit.counter_window, 0.001), 0.0, 1.0)
	var c: Color = sc.kit.counter.color
	var w := 18.0
	for r in [Rect2(0, 0, size.x, w), Rect2(0, size.y - w, size.x, w), Rect2(0, 0, w, size.y), Rect2(size.x - w, 0, w, size.y)]:
		canvas.draw_rect(r, Color(c, 0.35 + 0.3 * k))
	var y := size.y * 0.72
	if sc.kit.counter.icon:  # 반격 아이콘이 깜빡이며 커진다
		var s := 64.0 + 16.0 * absf(sin(left * 12.0))
		canvas.draw_texture_rect(sc.kit.counter.icon, Rect2(Vector2(size.x * 0.5 - s * 0.5, y - 60.0 - s), Vector2(s, s)), false)
	var shout := Loc.t(sc.kit.counter.display_name) + "!"
	var px := UiStyle.fit_px(font, shout, 44, size.x * 0.26)  # 영어: 오른쪽 기술 단추와 겹치지 않게
	canvas.draw_string_outline(font, Vector2(0, y), shout, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, 8, Color(Ink.INK, 0.9))
	canvas.draw_string(font, Vector2(0, y), shout, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, Color(c, 0.95))
	var bar := Rect2(size.x * 0.3, y + 16, size.x * 0.4, 10)
	canvas.draw_rect(bar, Color(0, 0, 0, 0.5))
	canvas.draw_rect(Rect2(bar.position, Vector2(bar.size.x * k, bar.size.y)), Color(c, 0.9))


static func _draw_button(canvas: CanvasItem, controller: TouchController, sc: SkillCaster, font: Font) -> void:
	var center := controller.skill_button_center()
	var r := controller.skill_button_radius
	var slot := sc.preview_slot()
	var def := sc.def_of(slot)
	var base: Color = def.color if def else Color(0.3, 0.3, 0.3)
	var can_use := sc.is_ready(slot)
	canvas.draw_circle(center, r, Color(0, 0, 0, 0.35))
	_draw_face(canvas, def, base, center, r * 0.86, can_use, sc.cooldown_ratio(slot))
	if sc.input.state == SkillInput.State.CHARGING:
		var c := sc.input.charge_ratio(Time.get_ticks_usec() / 1_000_000.0)
		canvas.draw_arc(center, r * 0.95, -PI / 2, -PI / 2 + TAU * maxf(c, 0.02), 40, Color(1, 1, 1, 0.95), 8.0)
	elif sc.input.is_from(SkillInput.Source.BUTTON):
		canvas.draw_arc(center, r * 0.95, 0, TAU, 40, Color(1, 1, 1, 0.5), 4.0)
	canvas.draw_string(font, center + Vector2(-r, 10), Loc.t(sc.display_name(slot)), HORIZONTAL_ALIGNMENT_CENTER,
		r * 2, UiStyle.fit_px(font, sc.display_name(slot), 30, r * 1.9), Color(1, 1, 1, 0.95 if can_use else 0.5))


## 버튼 없이 제스처로 쓸 때: 오른쪽 아래에 기술 3개 쿨타임 (탭 / 튕기고 탭 / 꾹).
static func _draw_status(canvas: CanvasItem, controller: TouchController, sc: SkillCaster, font: Font) -> void:
	var slots := [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE]
	var hints := ["톡", "내닫아 치기", "꾹"]  # 둘째: 내닫기가 적에 닿으면 저절로 (DashAutoSkill)
	var size := controller.viewport_size()
	var r := STATUS_R
	for i in slots.size():
		var slot: SkillCaster.Slot = slots[i]
		var def := sc.def_of(slot)
		if def == null:
			continue
		var c := Vector2(size.x - STATUS_RIGHT - (slots.size() - 1 - i) * STATUS_GAP, size.y - STATUS_BOTTOM)
		_draw_face(canvas, def, def.color, c, r, sc.is_ready(slot), sc.cooldown_ratio(slot))
		canvas.draw_string(font, c + Vector2(-40, -r - 8), Loc.t(def.display_name), HORIZONTAL_ALIGNMENT_CENTER, 80, UiStyle.fit_px(font, def.display_name, 16, 74.0), Color(1, 1, 1, 0.85))
		canvas.draw_string(font, c + Vector2(-40, r + 18), Loc.t(hints[i]), HORIZONTAL_ALIGNMENT_CENTER, 80, UiStyle.fit_px(font, hints[i], 14, 74.0), Color(1, 1, 1, 0.6))


## 기술 얼굴: 아이콘이 있으면 아이콘(쿨타임은 위에서부터 어둡게 덮음), 없으면 색 원 + 부채꼴.
static func _draw_face(canvas: CanvasItem, def: SkillDef, base: Color, center: Vector2, r: float,
		can_use: bool, cooldown: float) -> void:
	_draw_synergy_glow(canvas, def, center, r)
	if def and def.icon:
		var rect := Rect2(center - Vector2(r, r), Vector2(r, r) * 2.0)
		canvas.draw_texture_rect(def.icon, rect, false, Color(1, 1, 1, 1.0 if can_use else 0.55))
		if cooldown > 0.0:
			canvas.draw_rect(Rect2(rect.position, Vector2(rect.size.x, rect.size.y * cooldown)), Color(0, 0, 0, 0.6))
		return
	canvas.draw_circle(center, r, Color(base, 0.85 if can_use else 0.35))
	_draw_cooldown(canvas, center, r, cooldown)


static func _draw_cooldown(canvas: CanvasItem, center: Vector2, r: float, ratio: float) -> void:
	if ratio <= 0.0:
		return
	var pts := PackedVector2Array([center])
	var steps := 24
	for i in steps + 1:
		pts.append(center + Vector2.from_angle(-PI / 2 + TAU * ratio * float(i) / steps) * r)
	canvas.draw_colored_polygon(pts, Color(0, 0, 0, 0.45))


## 짝패 단추 빛남 (SynergyMark.glow_button, 기본 꺼짐): 이 기술이 세게 들어갈 표식 있는 적이 있는 동안 둘레가 숨 쉬듯 빛난다.
static func _draw_synergy_glow(canvas: CanvasItem, def: SkillDef, center: Vector2, r: float) -> void:
	if def == null or not SynergyMarkLayer.any_marked(def.id):
		return
	var col := Color(0.95, 0.97, 1.0, 0.85)
	for s in SynergyState.active:
		var m := s.effect as SynergyMark
		if m and m.glow_button and m.bonus_skill == def.id:
			col = m.glow_color
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * 7.0)
	canvas.draw_circle(center, r * (1.35 + 0.1 * pulse), Color(col, col.a * (0.18 + 0.14 * pulse)))
	canvas.draw_arc(center, r * (1.18 + 0.08 * pulse), 0.0, TAU, 40, col, 3.0, true)
