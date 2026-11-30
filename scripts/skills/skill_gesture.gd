class_name SkillGesture
extends RefCounted
## 한 손 제스처 (이동 손가락, SkillCaster에서 나눔). 바깥에서 부르는 이름은 SkillCaster.gesture_* 그대로 (한 줄 위임).
##   제자리 짧게 탭            → tap (대시 직후면 dash 기술)
##   제자리 꾹 누르기 → 충전   → 끌면 조준만 (걷지 않음) → 떼면 charge, 튕기면(내닫기) 모으기 취소 + 내닫기
##   tap_slop 이상 움직이면 그 누름은 이동이므로 스킬 없음

var origin: Vector2 = Vector2.ZERO


func down(c: SkillCaster, index: int, pos: Vector2, time: float) -> bool:
	if c.player == null or c.kit == null or c.player.is_dead():
		return false
	if not c.input.press(index, time, SkillInput.Source.GESTURE, c.kit.gesture_hold_threshold):
		return false
	origin = pos
	return true


func move(c: SkillCaster, index: int, pos: Vector2, time: float) -> void:
	if not c.input.is_from(SkillInput.Source.GESTURE) or c.input.index != index:
		return
	c.input.update(time)
	if c.input.state == SkillInput.State.PRESSED and pos.distance_to(origin) > c.kit.gesture_tap_slop:
		c.input.reset()


func up(c: SkillCaster, index: int, time: float) -> SkillCaster.Slot:
	if not c.input.is_from(SkillInput.Source.GESTURE) or c.input.index != index:
		return SkillCaster.Slot.NONE
	return c.on_release(index, time)


## 이동 손가락을 뗄 때 대시 중·직후면 dash 기술, 반격 시간이면 반격
## (실기기 피드백: 튕기고 탭은 너무 안 나옴). 반환: 발동했으면 true.
func dash_release(c: SkillCaster) -> bool:
	if c.player == null or c.player.is_dead():
		return false
	var slot := SkillCaster.Slot.COUNTER if c.is_counter_open() and c._dash_link() else SkillCaster.Slot.NONE
	if slot == SkillCaster.Slot.NONE and c._dash_link_casts() and c.is_ready(SkillCaster.Slot.DASH):
		slot = SkillCaster.Slot.DASH
	if slot == SkillCaster.Slot.NONE:
		return false
	c.cast(slot)
	# 판정 전인 버튼 누름은 이 파도격에 합쳐진다 (손 뗄 때 해룡참 추가 발동 방지, Codex dc73e07 지적).
	if c.input.is_from(SkillInput.Source.BUTTON) and c.input.state == SkillInput.State.PRESSED:
		c.input.consume()
	return true


## 플릭(대시) 등으로 이 제스처를 스킬 없이 끝낸다.
func cancel(c: SkillCaster, index: int) -> void:
	if c.input.is_from(SkillInput.Source.GESTURE) and c.input.index == index:
		c.input.reset()


func is_charging(c: SkillCaster) -> bool:
	return c.input.is_from(SkillInput.Source.GESTURE) and c.input.state == SkillInput.State.CHARGING
