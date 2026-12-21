class_name BossFanFill
extends RefCounted
## 부채꼴 채우기 (12-20 와키 3연 베기, 스위치 '대장 원소' 새로): 지금 그림 초승달(가운데 줄, FAN_SIZE_K)은 그대로 두고, 같은 초승달을 판정 부채
## 반각의 몫 자리(부채 호 쪽)에 거의 나란히 놓아 옆 칸도 채운다 (영웅 쪽 FAN_SIZE_K는 건드리지 않음 — 와키 데이터 BossElementSet.fan_fill). 그림만, 판정 그대로.
## 옆 초승달은 본 그림에서 뒤따르는 겹(stack)을 뺀 가벼운 사본이라 그리기 호출을 덜 쓴다.

static var _light := {}


## 부채꼴 베기 한 번: s = 본 초승달(틀을 입힌 사본), 몸 origin, 겨눈 방향 aim.
static func play(fx: Variant, d: EnemyAttackData, s: SkillVfxData, origin: Vector2, aim: Vector2, tier: int, sc: float,
		boost: float, on_floor: bool) -> void:
	if fx == null or fx.element_set() == null or s == null or d == null or not BossElementSwitch.is_on() or d.kind != EnemyAttackData.Kind.CONE:
		return
	var el: BossElementSet = fx.element_set()
	var offs: Array[float] = []
	offs.append_array(el.fan_fill)
	if tier >= BossFxFrame.BASE_TIER + 1:
		offs.append_array(el.fan_fill_hard)
	if not offs.is_empty():
		var half := deg_to_rad(d.angle_degrees) * 0.5
		var side := _light_of(s)
		for k in offs:
			for sg in [-1.0, 1.0]:
				var ang: float = half * float(k) * float(sg)
				var p := EnemyAttackFx.plan(EnemyFxSet.Slot.STRIKE, d, origin, Vector2.ZERO, aim, sc)
				p["dir"] = aim.rotated(ang * el.fan_fill_tilt)  # 거의 나란히: 돌리면 가운데서 X로 엇갈린다
				p["pos"] = origin + aim.rotated(ang) * d.radius * EnemyAttackFx.FAN_CENTER_K * el.fan_fill_reach
				p["fit"] = float(p["fit"]) * el.fan_fill_size
				EnemyAttackFx.play(side, p, sc, on_floor, boost)
	if tier >= BossFxFrame.BASE_TIER + 1 and el.fan_late != null:
		var dec := EnemyAttackFx.floor_layer()
		if dec != null:
			VfxStack.play(el.fan_late, dec, origin + aim * d.radius * EnemyAttackFx.FAN_CENTER_K, aim, d.radius * 0.5)


## 본 초승달에서 뒤따르는 겹·입자를 뺀 사본 (한 번 만들어 둠).
static func _light_of(s: SkillVfxData) -> SkillVfxData:
	var key := s.get_instance_id()
	var kept: SkillVfxData = _light.get(key)
	if kept == null or not is_instance_valid(kept):
		kept = s.duplicate() as SkillVfxData
		BossBrush.like(kept, s)
		kept.stack = null
		kept.count = 0
		kept.glow = s.glow * 0.7
		_light[key] = kept
	return kept
