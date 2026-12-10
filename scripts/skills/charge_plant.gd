class_name ChargePlant
extends RefCounted
## 모으기 박힘 (사용자 12-09 '이동하다가 딱 박히지가 않는다'): 걷다 모으기를 시작하면 미끄러짐 없이 그 자리에 서고,
## 놓으면 release_plant초 동안 발이 박혀 스틱을 쥐고 있어도 걷지 않는다 (그 순간 먹 먼지 한 번).
## 예전: 모으기 잠금(walk_locked)이 걷기 감속(move_decel_time 0.08~0.13초)으로 13~27px 미끄러졌고,
## 놓자마자 잠금이 풀려 쥔 스틱대로 걸어 나갔다 (0.3초에 60~100px). 맞아서 밀리는 것(피격 반동·넉백)은 그대로 둔다.


## 걷던 빠르기가 이 몫(이동 속도 대비)보다 크면 모으기 시작에 먼지. 모양 값이라 여기 둔다.
const DUST_SPEED_FRAC := 0.3
## 누름 반 걸음 하한 (데이터에 0이 들어와도 누르는 동안 멈추지 않게, Codex 19.1.1).
const PRESS_WALK_MIN := 0.2
static var _default_scaling: ChargeScaling


## 놓은 뒤 박힘 초 (모으기 값이 없으면 ChargeScaling 기본값).
static func plant_sec(cs: ChargeScaling) -> float:
	if cs == null:
		if _default_scaling == null:
			_default_scaling = ChargeScaling.new()
		cs = _default_scaling
	return cs.release_plant


## 단추를 누르고 아직 모으기 전(PRESSED, 단추 입력만)이면 모으기 기술의 press_walk, 아니면 1.
## 이동 손가락 몸짓(GESTURE)은 걷는 손가락 자체라 늦추지 않는다.
static func press_mult(c: SkillCaster) -> float:
	if c.input.state != SkillInput.State.PRESSED or c.input.source != SkillInput.Source.BUTTON or c.kit == null:
		return 1.0
	var d: SkillDef = c.kit.charge
	if d == null:
		return 1.0
	var cs := d.charge_scaling
	if cs == null:
		if _default_scaling == null:
			_default_scaling = ChargeScaling.new()
		cs = _default_scaling
	return clampf(cs.press_walk, PRESS_WALK_MIN, 1.0)


## 걷기·내닫기 끝 미끄러짐을 지우고 sec초 제자리. dust면 발밑 먼지 (걷던 쪽으로).
static func stop(p: Player, sec: float, dust: bool) -> void:
	if p == null:
		return
	var v := p.walk_velocity()
	p._walk_vel = Vector2.ZERO
	p.velocity = Vector2.ZERO
	p._glide_left = 0.0
	if not p._recoil_hurt:
		p._recoil_left = 0.0
	p.stand_left = maxf(p.stand_left, sec)
	p.walk_locked = true
	if dust:
		_dust(p, v)


## 이번 틱 모으기가 막 시작됐으면 바로 선다 (SkillFlow.tick이 잠금을 켜기 전에 부른다).
static func on_tick(p: Player, charging: bool) -> void:
	if p and charging and not p.walk_locked:
		stop(p, 0.0, p.walk_velocity().length() > p.move_speed * DUST_SPEED_FRAC)


static func _dust(p: Player, v: Vector2) -> void:
	var parent := p.get_parent()
	if parent == null:
		return
	for n in parent.get_children():
		if n is PlayerGroundFx and (n as PlayerGroundFx).player == p:
			(n as PlayerGroundFx).plant_dust(v)
