class_name SynergySlowStack
extends SynergyEffect
## 느림 잇기 짝: 이미 느려진 적이 trigger_skill(예: 세종 정음진 글자)에 맞을 때마다 느려짐이 add초 늘어난다 (최대 max_time,
## 우두머리는 boss_mult배만 늘어난다). 예: 정오의 그림자 (해시계 · 긴 그림자 + 정음진 · 긴 울림).

@export var trigger_skill: StringName = &""
@export var add: float = 0.3
@export var max_time: float = 3.0
@export var boss_mult: float = 0.5


func adjust(ctx: SkillContext, en: Enemy, dmg: int) -> int:
	if ctx.skill and ctx.skill.id == trigger_skill and is_instance_valid(en) and en._slow_left > 0.0:
		var more := add * (boss_mult if en.data and en.data.is_boss else 1.0)
		en._slow_left = minf(en._slow_left + more, maxf(max_time, en._slow_left))
		en._slow_total = maxf(en._slow_total, en._slow_left)  # 느려짐 고리 표시 비율
	return dmg
