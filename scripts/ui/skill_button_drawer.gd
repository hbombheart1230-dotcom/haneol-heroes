class_name SkillButtonDrawer
extends RefCounted
## 오른쪽 아래 기술 표시 줄 그리기 (HUD에서 호출): 내닫아 치기 · 반격 · 꾹 (누르는 단추가 아니라 보는 표시, 조작은 손짓).
## 반격 칸은 평소 흐리고, 피해서 반격 시간이 열리면 켜진 얼굴로 (사용자 12-29: 쿨이 없는 톡 대신 반격).


## 표시 줄의 자리 (조작 안내 화면도 이 값으로 가리킨다).
const STATUS_R := 32.0
const STATUS_RIGHT := 60.0
const STATUS_BOTTOM := 74.0
const STATUS_GAP := 84.0
const STATUS_COUNT := 3
const STATUS_SLOTS: Array[SkillCaster.Slot] = [SkillCaster.Slot.DASH, SkillCaster.Slot.COUNTER, SkillCaster.Slot.CHARGE]
const HINTS: Array[String] = ["내닫아 치기", "반격", "꾹"]
const COUNTER_HINT := "톡"  ## 반격 시간이 열렸거나 곧 열릴 때(시마즈 돌진 예고) 반격 칸의 손짓
const HINT_DROP := 30.0  ## 그림 아래 끝 → 조작 글 바닥 줄 (사이에 패 점 한 줄, SkillStepMarks)
const NAME_W := 100.0  ## 나눌 수 없는 긴 한 낱말 이름 (영어 Constellation·Thunderquake)은 옆 이름에 안 닿게 이 폭까지 줄인다
const NAME_MIN := 21
const NAME_LINE := 24.0  ## 두 줄 이름 줄 간격
const STEP_DROP := 5.5   ## 그림 아래 끝 → 패 점 줄 가운데


## 기술 셋 표시 줄 전체 (이름 글자 위·설명 글자 아래 포함).
static func status_rect(vp: Vector2) -> Rect2:
	var right := vp.x - STATUS_RIGHT + STATUS_R + 12.0
	var left := vp.x - STATUS_RIGHT - (STATUS_COUNT - 1) * STATUS_GAP - STATUS_R - 12.0
	var top := vp.y - STATUS_BOTTOM - STATUS_R - 32.0 - (NAME_LINE if Loc.english else 0.0)
	return Rect2(left, top, right - left, vp.y - 4.0 - top)


static func status_center(vp: Vector2, i: int) -> Vector2:
	return Vector2(vp.x - STATUS_RIGHT - (STATUS_COUNT - 1 - i) * STATUS_GAP, vp.y - STATUS_BOTTOM)


## 패 점을 붙일 단추들 (SkillStepMarks): [기술, 가운데, 그림 반 폭, 점 줄까지 거리]. 켜진 반격 얼굴이 떠 있는 동안 그 자리는 뺀다 (둘레 붓 호와 겹친다).
static func step_spots(controller: TouchController) -> Array[Array]:
	var out: Array[Array] = []
	var sc := controller.skill_caster
	var lit := counter_ratio(sc) > 0.0
	for i in STATUS_COUNT:
		var def := sc.def_of(STATUS_SLOTS[i])
		if def and not (lit and STATUS_SLOTS[i] == SkillCaster.Slot.COUNTER):
			out.append([def, status_center(controller.viewport_size(), i), STATUS_R, STATUS_R + STEP_DROP])  # 그림과 조작 글 사이
	return out


static func draw(canvas: CanvasItem, controller: TouchController, font: Font) -> void:
	_draw_status(canvas, controller, controller.skill_caster, font)


## 피한 뒤 반격 시간 신호는 오른쪽 아래 표시 줄의 반격 칸에만 (_draw_counter_face). 사용자 12-16 '추천' 가:
## 화면 가운데 아이콘·외침·막대는 싸움을 가려서 뺐고, 가장자리 띠도 뺐다 (먹 번짐 안은 피함 번쩍임에 묻혀 안 보이고 그리기 +15).


## 반격 시간이 열려 있으면 남은 비율 (0~1), 아니면 0 (누르면 실제로 반격이 나갈 때만).
static func counter_ratio(sc: SkillCaster) -> float:
	if sc.kit == null or sc.kit.counter == null or not sc.is_counter_open():
		return 0.0
	return clampf(sc.counter_time_left() / maxf(sc.kit.counter_window, 0.001), 0.0, 1.0)


## 반격 얼굴: 한지빛 번짐 위에 반격 아이콘이 숨 쉬고, 둘레 붓 호가 남은 시간만큼 (위에서 시계 방향으로 줄어든다).
static func _draw_counter_face(canvas: CanvasItem, sc: SkillCaster, center: Vector2, r: float, k: float) -> void:
	var d := CounterPromptData.get_data()
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * d.pulse_hz)
	var rr := r * (1.0 + d.pulse_amp * pulse)
	InkPaint.wash(canvas, center, rr * d.halo_scale, Color(d.halo_color, d.halo_color.a * (0.6 + 0.4 * pulse)))
	var def := sc.kit.counter
	_draw_face(canvas, def, def.color, center, rr, true, 0.0)
	var ring := r * d.ring_scale
	InkPaint.ring(canvas, center, ring + d.ring_thick * 0.5, d.ring_back)  # 밑칠: 붓 고리 한 장 (그리기 1번)
	var col := d.ring_color
	if k < d.low_k:  # 끝 무렵: 호가 빠르게 깜빡인다 (곧 닫힘)
		col.a *= 1.0 - d.low_dim * (0.5 + 0.5 * sin(Time.get_ticks_msec() / 1000.0 * TAU * d.low_pulse_hz))
	InkPaint.dot_arc(canvas, center, ring, -PI / 2, -PI / 2 + TAU * maxf(k, 0.02), d.ring_thick, col, d.ring_spacing)
	var since := (1.0 - k) * sc.kit.counter_window
	if since < d.burst_time:  # 열린 순간: 한지빛 붓 고리가 단추에서 밖으로 퍼지며 사라진다 (가운데는 비운 채로 눈길을 끈다)
		var u := since / maxf(d.burst_time, 0.001)
		InkPaint.ring(canvas, center, (ring + d.ring_thick) * (1.0 + d.burst_grow * u), Color(d.burst_color, d.burst_color.a * (1.0 - u)))
	var beat := sc.counter_beat_until_ms - GameTime.now_ms()
	if beat > 0:  # 시마즈 박자 띠가 다 찬 순간 (PilsalCounterAnswer): 불빛 금 번짐 + 두 겹 고리가 퍼짐 (빨강·보라 아님)
		var v := clampf((1.0 - float(beat) / float(PilsalCounterAnswer.GLOW_MS)) * 1.3 - 0.3, 0.0, 1.0)  # 첫 0.1초 남짓은 세게 붙잡음 (astra 2차)
		InkPaint.wash(canvas, center, r * lerpf(1.5, 2.1, v), Color(1.0, 0.72, 0.25, 0.55 * (1.0 - v)))
		InkPaint.ring(canvas, center, (ring + d.ring_thick) * (1.0 + 0.9 * v), Color(1.0, 0.88, 0.55, 0.95 * (1.0 - v)))


## 기술 셋. 반격 칸을 먼저 그린다: 켜진 얼굴의 번짐·붓 호가 옆 그림을 덮지 않게.
static func _draw_status(canvas: CanvasItem, controller: TouchController, sc: SkillCaster, font: Font) -> void:
	var size := controller.viewport_size()
	var r := STATUS_R
	for i: int in [1, 0, 2]:
		var slot := STATUS_SLOTS[i]
		var def := sc.def_of(slot)
		if def == null:
			continue
		var c := status_center(size, i)
		var edge := r
		var hint := HINTS[i]
		if slot != SkillCaster.Slot.COUNTER:
			_draw_face(canvas, def, def.color, c, r, sc.is_ready(slot), sc.cooldown_ratio(slot))
		elif counter_ratio(sc) > 0.0:  # 반격 시간: 아무 데나 톡 치면 나간다
			var cp := CounterPromptData.get_data()
			_draw_counter_face(canvas, sc, c, r * cp.hand_face_scale, counter_ratio(sc))
			edge = r * cp.hand_face_scale * cp.ring_scale  # 이름·손짓 글자는 붓 호 밖으로
			hint = COUNTER_HINT
		elif sc.is_counter_shut():  # 시마즈 돌진 예고: 아직 잠김 (대기 중처럼 어둡게 덮어 평소의 흐림과 가른다) — 창이 열리는 순간 위의 켜진 얼굴로 (12-25)
			_draw_face(canvas, def, def.color, c, r, false, 1.0)
			hint = COUNTER_HINT
		else:  # 평소: 흐리게 (피해야 열린다)
			_draw_face(canvas, def, def.color, c, r, false, 0.0)
		var names := name_lines(font, def.display_name)
		for n in names.size():
			_word(canvas, font, c + Vector2(name_shift(font, names[n], i), -edge - 8 - (names.size() - 1 - n) * NAME_LINE), names[n], 0.95, word_px(font, names[n]))
		_word(canvas, font, c + Vector2(0, maxf(edge + 20.0, r + HINT_DROP)), hint, 0.8)


## 순수: 이름을 단추 칸 안에서 두 줄까지 나눈 것 (맨 아래 줄이 단추 바로 위), 줄마다 글자 크기.
static func name_lines(font: Font, s: String) -> PackedStringArray:
	return UpgradeCards.wrap_lines(font, s, UiStyle.NOTE_PX, STATUS_GAP - 4.0, 2)


## 맨 오른쪽 칸 이름이 칸보다 넓으면 (영어 Constellation) 넘친 몫의 반만큼 화면 끝 쪽으로: 가운데 칸 이름에 안 닿게.
static func name_shift(font: Font, line: String, i: int) -> float:
	if i < STATUS_COUNT - 1:
		return 0.0
	return maxf(0.0, font.get_string_size(Loc.t(line), HORIZONTAL_ALIGNMENT_LEFT, -1, word_px(font, line)).x - STATUS_GAP) * 0.25


static func word_px(font: Font, line: String) -> int:
	return UiStyle.shrink_px(font, line, UiStyle.NOTE_PX, NAME_W, NAME_MIN)


## 단추 위 이름·아래 손짓 (가운데 맞춤, 먹 테: 밝은 바닥에서도 읽히게).
static func _word(canvas: CanvasItem, font: Font, mid: Vector2, s: String, a: float, px: int = UiStyle.NOTE_PX) -> void:
	UiStyle.text(canvas, font, mid - Vector2(70, 0), s, px, Color(1, 1, 1, a), 140.0, Color(0, 0, 0, 0.7), 4)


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
