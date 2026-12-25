class_name SkillGesture
extends RefCounted
## 한 손 제스처 (이동 손가락, SkillCaster에서 나눔). 바깥에서 부르는 이름은 SkillCaster.gesture_* 그대로 (한 줄 위임).
##   제자리 짧게 탭            → tap (대시 직후면 dash 기술)
##   제자리 꾹 누르기 → 충전   → 끌면 조준만 (걷지 않음) → 떼면 charge, 튕기면(내닫기) 모으기 취소 + 내닫기
##   tap_slop 이상 움직이면 그 누름은 이동이므로 스킬 없음

var origin: Vector2 = Vector2.ZERO
## 마지막 제스처 탭(제자리 짧게 떼기) 시각 — 연타 중 보호 (SkillKit.gesture_mash_window).
var last_tap: float = -INF
## 판정 중 최근 자리 [시각, 자리] (gesture_still_time보다 오래된 것은 하나만).
var _trail: Array = []


func down(c: SkillCaster, index: int, pos: Vector2, time: float) -> bool:
	if c.player == null or c.kit == null or c.player.is_dead():
		return false
	if not c.input.press(index, time, SkillInput.Source.GESTURE, threshold(c, time)):
		return false
	c.knock_release.drop(c)  # 새 누름: 날며 뗀 옛 모으기는 버린다 (마지막 입력이 이긴다, 흩어짐으로 보임)
	origin = pos
	_trail = [[time, pos]]
	return true


func move(c: SkillCaster, index: int, pos: Vector2, time: float) -> void:
	if not c.input.is_from(SkillInput.Source.GESTURE) or c.input.index != index:
		return
	if c.input.state == SkillInput.State.PRESSED and _moving(c, pos, time):
		c.input.start_no_sooner(time + c.kit.gesture_still_time, c.kit.gesture_still_max)
	c.input.update(time)
	if c.input.state == SkillInput.State.PRESSED and pos.distance_to(origin) > slop(c, time):
		c.input.reset()
	elif c.input.state == SkillInput.State.CHARGING and far_before_stage(c, pos, time):
		c.scatter.burst(c)  # M1 (12-13): 첫 마디 전 멀리 끌기 = 이동하려던 것 → 모으기를 버리고 걷는다
		c.input.reset()


## 판정 중 손가락이 움직이고 있는지: 최근 gesture_still_time초 넘게 앞 자리부터의 빠르기 (이벤트 하나의 떨림에 흔들리지 않게).
func _moving(c: SkillCaster, pos: Vector2, time: float) -> bool:
	_trail.append([time, pos])
	while _trail.size() > 2 and time - float(_trail[1][0]) >= c.kit.gesture_still_time:
		_trail.pop_front()
	var from: Array = _trail[0]
	var since := maxf(float(from[0]), float(_trail[1][0]) - 0.02)  # 멈춘 동안은 이벤트가 없다: 그 다음 이벤트 바로 앞에 움직이기 시작했다
	var v := pos.distance_to(from[1]) / maxf(time - since, c.kit.gesture_still_time)
	return c.kit.gesture_still_speed > 0.0 and v > c.kit.gesture_still_speed


## M1: 모으기 첫 1/stages 동안(drag_cancel_time) 누른 곳에서 gesture_charge_cancel_drag 넘게 끌었는지.
## 첫 칸은 더 일찍 차지만(first_stage_time: 떼면 나감) 이동하려던 손을 거르는 이 시간은 그대로다. 그 뒤(다 모은 조준 포함)엔 늘 false: 그때 끌기는 조준만. 날거나 쓰러진 동안도 false (걸을 수 없고, 쥔 모으기는 살아 있음).
func far_before_stage(c: SkillCaster, pos: Vector2, time: float) -> bool:
	if c.player.knock.active():
		return false
	var lim := c.kit.gesture_charge_cancel_drag
	var d := c.def_of(SkillCaster.Slot.CHARGE)
	var sc := d.charge_scaling if d else null
	if lim <= 0.0 or sc == null or pos.distance_to(origin) <= lim:
		return false
	return c.input.charged_time(time) < drag_cancel_time(c)


## 멀리 끌면 모으기를 버리는 동안 (모으기 시작 뒤 초). 봇·시험이 쓴다.
static func drag_cancel_time(c: SkillCaster) -> float:
	var d := c.def_of(SkillCaster.Slot.CHARGE)
	var sc := d.charge_scaling if d else null
	return c.input.full_charge_time / float(maxi(sc.stages, 1)) if sc else 0.0


## 이동으로 바뀌는 거리: 누른 직후(gesture_slop_grace)는 gesture_tap_slop (빠른 끌기 = 이동), 그 뒤 판정 중은 gesture_hold_slop.
static func slop(c: SkillCaster, time: float) -> float:
	if c.input.held(time) < c.kit.gesture_slop_grace:
		return c.kit.gesture_tap_slop
	return maxf(c.kit.gesture_hold_slop, c.kit.gesture_tap_slop)


## 제자리 누름 판정 중 (제스처, 모으기 시작 전): 이동 손가락이 영웅을 걷게 하지 않는다.
static func pending(c: SkillCaster, index: int) -> bool:
	return c.input.is_from(SkillInput.Source.GESTURE) and c.input.index == index and c.input.state == SkillInput.State.PRESSED


func up(c: SkillCaster, index: int, time: float) -> SkillCaster.Slot:
	if not c.input.is_from(SkillInput.Source.GESTURE) or c.input.index != index:
		return SkillCaster.Slot.NONE
	c.input.update(time)
	if c.input.state == SkillInput.State.PRESSED:
		last_tap = time
	elif c.input.state == SkillInput.State.CHARGING:
		# 모으기 첫 1/stages 안에 뗐고 내닫기 연계 안이면 예전처럼 파도격·반격 (첫 칸이 일찍 차도 연계를 빼앗지 않는다)
		var early := c.kit.gesture_min_stage > 0 and c.input.charged_time(time) < drag_cancel_time(c)
		var linked := link_slot(c) if early else SkillCaster.Slot.NONE
		if linked != SkillCaster.Slot.NONE:
			c.input.reset()
			c.cast(linked)
			return linked
		if too_short(c, time):
			c.input.reset()  # 첫 마디 전에 뗌: 모으기는 안 나가고 재사용 대기도 그대로
			c.scatter.burst(c)  # 안 나감이 보이게 (12-13)
			return SkillCaster.Slot.NONE
	return c.on_release(index, time)


## 이번 제스처 누름의 모으기 시작 시간: 직전 탭이 gesture_mash_window 안이면 더 길게 (연타 중 보호). 설정 단계만큼 더하거나 뺀다.
func threshold(c: SkillCaster, time: float) -> float:
	var off := InputSensitivity.hold_offset()  # 설정 "기 모으기 시작" (영웅 값에 더한다, 보통 0)
	var t := c.kit.gesture_hold_threshold + off
	if time - last_tap <= c.kit.gesture_mash_window:
		t = maxf(t, c.kit.gesture_mash_hold_threshold + off)
	return maxf(t, InputSensitivity.hold_floor())


## 제스처 모으기가 아직 gesture_min_stage 마디 전인지 (그때 떼면 아무것도 안 나감). 마디 정보가 없는 기술은 예전대로.
static func too_short(c: SkillCaster, time: float) -> bool:
	var n := c.kit.gesture_min_stage
	var d := c.def_of(SkillCaster.Slot.CHARGE)
	var sc := d.charge_scaling if d else null
	if n <= 0 or sc == null:
		return false
	return sc.stage_of(c.input.charge_ratio(time)) < mini(n, maxi(sc.stages, 1))


## 첫 마디(gesture_min_stage)가 차는 데 걸리는 모으기 시간(초, 시작 시간 뒤). 봇·시험이 쓴다.
static func min_charge_time(c: SkillCaster) -> float:
	var d := c.def_of(SkillCaster.Slot.CHARGE)
	var sc := d.charge_scaling if d else null
	if c.kit.gesture_min_stage <= 0 or sc == null:
		return 0.0
	var n := mini(c.kit.gesture_min_stage, maxi(sc.stages, 1))
	var t := c.input.full_charge_time * float(n) / float(maxi(sc.stages, 1))
	return minf(t, sc.first_stage_time) if n == 1 and sc.stages > 1 and sc.first_stage_time > 0.0 else t


## 이동 손가락을 뗄 때 대시 중·직후면 dash 기술, 반격 시간이면 반격
## (실기기 피드백: 튕기고 탭은 너무 안 나옴). 반환: 발동했으면 true.
func dash_release(c: SkillCaster) -> bool:
	var slot := link_slot(c)
	if slot == SkillCaster.Slot.NONE:
		return false
	c.cast(slot)
	# 판정 전인 버튼 누름은 이 파도격에 합쳐진다 (손 뗄 때 해룡참 추가 발동 방지, Codex dc73e07 지적).
	if c.input.is_from(SkillInput.Source.BUTTON) and c.input.state == SkillInput.State.PRESSED:
		c.input.consume()
	return true


## 지금 손을 떼면 나갈 내닫기 연계 기술 (반격 시간이면 반격, 대시 중·직후면 dash 기술), 없으면 NONE.
static func link_slot(c: SkillCaster) -> SkillCaster.Slot:
	if c.player == null or c.player.is_dead() or c.player.hinder.locked():
		return SkillCaster.Slot.NONE
	if c.is_counter_open() and c._dash_link():
		return SkillCaster.Slot.COUNTER
	if c._dash_link_casts() and c.is_ready(SkillCaster.Slot.DASH):
		return SkillCaster.Slot.DASH
	return SkillCaster.Slot.NONE


## 플릭(대시) 등으로 이 제스처를 스킬 없이 끝낸다.
func cancel(c: SkillCaster, index: int) -> void:
	if c.input.is_from(SkillInput.Source.GESTURE) and c.input.index == index:
		c.input.reset()


func is_charging(c: SkillCaster) -> bool:
	return c.input.is_from(SkillInput.Source.GESTURE) and c.input.state == SkillInput.State.CHARGING
