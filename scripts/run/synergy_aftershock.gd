class_name SynergyAftershock
extends SynergyEffect
## 여진 짝: trigger_skill(QuakeSkill, 예: 광개토 뇌진격 4타 마무리)이 나가는 순간 그 판정 안(앞 금 가르기면 부채)에 이미 기절한 적이 있으면,
## delay초 뒤 같은 자리에 충격파가 한 번 더 (피해 × ratio). 큰 변형 여진(QuakeSkill.AftershockRun)을 그대로 쓴다.
## 큰 변형으로 여진이 이미 있으면 더하지 않는다. 예: 땅울림 마무리 (뇌진격 · 혼절 + 뇌진격 · 마무리 일격).

@export var trigger_skill: StringName = &""
@export var delay: float = 0.35
@export var ratio: float = 0.5
@export var label: String = ""
@export var color: Color = Color(1, 0.88, 0.35)


func on_cast(ctx: SkillContext, _charge: float) -> SkillRun:
	var q := ctx.skill as QuakeSkill
	if q == null or q.id != trigger_skill or q.aftershock_delay > 0.0 or ctx.player == null:
		return null
	var center := ctx.player.global_position
	var dir := q.aim_dir(ctx, center)
	var dazed := false
	for en in q.targets_at(ctx, center, dir):
		if en.is_stunned():
			dazed = true
			break
	if not dazed:
		return null
	var d := q.duplicate() as QuakeSkill
	d.aftershock_delay = delay + (q.land_delay() if BodyMotion.owns(ctx.player, q) else 0.0)  # 뛰어 내리찍기면 착지부터 같은 간격
	d.aftershock_ratio = ratio
	if ctx.fx and label != "":
		ctx.fx.add_label(center - Vector2(0, 120), label, color)
	return QuakeSkill.AftershockRun.new(d, ctx, center, dir)
