extends RefCounted
## 피해 출처 엿보기 (12-22 실제 판 견주기용, 손 틀·실제 판 둘 다 같은 셈): 시험용 짝 효과 하나를 SynergyState.active 맨 앞에 넣어
## 맞는 순간의 출처를 적는다 — 기술 피해는 SkillContext.hit가 피해 바로 앞에 부르는 adjust(ctx.skill), 칼 평타는 MeleeStrike의 on_melee.
## 값은 그대로 돌려준다 (게임 동작 같음). 두 길로 안 오는 피해(평타 화살·내닫기 몸·패 규칙 등 Health.damage 바로)는 "기타".
## 노드가 언제 돌든(엔진 차례든 손 틱이든) 같은 셈이라 두 판의 몫을 견줄 수 있다.

const SLOT_NUM := {SkillCaster.Slot.TAP: 1, SkillCaster.Slot.DASH: 2, SkillCaster.Slot.COUNTER: 3, SkillCaster.Slot.CHARGE: 4}


class SpyEffect extends SynergyEffect:
	var spy: RefCounted

	func adjust(ctx: SkillContext, _en: Enemy, dmg: int) -> int:
		if spy:
			spy.pending = spy.label(ctx.skill if ctx else null)
		return dmg

	func on_melee(_player: Player, _en: Enemy, dmg: int) -> int:
		if spy:
			spy.pending = "평타"
		return dmg


var caster: SkillCaster
var tally := {}
var pending := ""
var _def: SynergyDef
var _slots := {}


func install(c: SkillCaster) -> void:
	caster = c
	caster.skill_started.connect(_on_skill)
	_def = SynergyDef.new()
	_def.id = &"dps_spy"
	var fx := SpyEffect.new()
	fx.spy = self
	_def.effect = fx
	SynergyState.active.insert(0, _def)


## 판 사이에 SynergyState가 비워졌으면 다시 맨 앞에 넣는다.
func ensure() -> void:
	if _def and not SynergyState.active.has(_def):
		SynergyState.active.insert(0, _def)


func uninstall() -> void:
	if _def:
		SynergyState.active.erase(_def)
		(_def.effect as SpyEffect).spy = null
	if is_instance_valid(caster) and caster.skill_started.is_connected(_on_skill):
		caster.skill_started.disconnect(_on_skill)


func watch(e: Enemy) -> void:
	e.health.damaged.connect(_on_hit)


func total() -> int:
	var s := 0
	for k in tally:
		s += int(tally[k])
	return s


## 몫 (%) 사전, 큰 것부터 문자열.
func shares() -> String:
	var tot := maxf(float(total()), 1.0)
	var keys := tally.keys()
	keys.sort_custom(func(a: String, b: String) -> bool: return int(tally[a]) > int(tally[b]))
	var parts := PackedStringArray()
	for k in keys:
		parts.append("%s=%d(%.1f%%)" % [k, int(tally[k]), 100.0 * int(tally[k]) / tot])
	return ", ".join(parts)


## 기술 이름: 칸(1~4번) + id. 칸을 모르면 "기술 id" (따라 나오는 기술·아군 등).
func label(def: SkillDef) -> String:
	if def == null:
		return "기술 ?"
	if _slots.has(def):
		return _slots[def]
	var kit: SkillKit = caster.kit if is_instance_valid(caster) else null
	if kit:
		var pairs := [[1, kit.tap], [2, kit.dash], [3, kit.counter], [4, kit.charge]]
		for pr in pairs:
			var kd: SkillDef = pr[1]
			if kd and (kd == def or kd.id == def.id):
				return "%d번 %s" % [int(pr[0]), String(def.id)]
	return "기술 %s" % String(def.id)


func _on_hit(_a: Node, _b: int, _c: int, _d: int, _e: float, applied: int) -> void:
	var k := pending if pending != "" else "기타"
	pending = ""
	tally[k] = int(tally.get(k, 0)) + applied


func _on_skill(slot: int, def: SkillDef) -> void:
	if def:
		_slots[def] = "%d번 %s" % [int(SLOT_NUM.get(slot, 0)), String(def.id)]
