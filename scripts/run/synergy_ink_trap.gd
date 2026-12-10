class_name SynergyInkTrap
extends SynergyEffect
## 가두면 번지는 짝: trigger_skill(예: 사임당 화폭)에 맞은 적 둘레에 작은 먹 웅덩이 (피해 0, 느려짐만, DamageZone).
## 적 하나에 cooldown초에 한 번 (여러 번 조이는 화폭이 웅덩이를 쌓지 않게). 예: 그림 속 먹 (화폭 · 오래 가둠 + 발묵 · 진한 먹).

@export var trigger_skill: StringName = &""
@export var radius: float = 70.0
@export var duration: float = 2.0
@export var interval: float = 0.4
@export var slow_factor: float = 0.5
@export var cooldown: float = 1.5
@export var color: Color = Color(0.25, 0.22, 0.3)


func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
	if ctx.skill == null or ctx.skill.id != trigger_skill or not is_instance_valid(en) or ctx.world == null:
		return dmg
	var now := SynergyMark.now()
	if float(en.get_meta(&"syn_ink_trap", -1.0)) > now:
		return dmg
	en.set_meta(&"syn_ink_trap", now + cooldown)
	var z := DamageZone.new()
	z.ctx = ctx
	z.radius = radius
	z.duration = duration
	z.interval = interval
	z.damage = 0
	z.slow_factor = slow_factor
	z.color = color
	ctx.add_to_world(z, en.global_position)
	return dmg
