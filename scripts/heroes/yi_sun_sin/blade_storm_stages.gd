class_name BladeStormStages
extends RefCounted
## 칼바람 넓게 장 수마다의 닿는 끝·각·칼 피해·완성 졸병 몫 (32): 성장·한계가 다 정해진 뒤 덮는다. 표는 BladeStormSkill 자료.


static func apply(d: BladeStormSkill) -> BladeStormSkill:
	if d == null or (d.stage_reach.is_empty() and d.stage_deg.is_empty() and d.stage_dmg_k.is_empty() and d.done_crowd_k == 1.0 and d.stage_crowd_k.is_empty() and d.done_dmg_k <= 0.0):
		return d
	var c := d.duplicate() as BladeStormSkill
	if not d.stage_reach.is_empty():
		c.radius = GrowthStep.k(d.stage_reach, d.vfx_level, d.radius)
	if not d.stage_deg.is_empty():
		c.cone_deg = GrowthStep.k(d.stage_deg, d.vfx_level, d.cone_deg)
	var done := SkillRows.wide_of(d.vfx_level) >= SkillRows.full() and SkillRows.many_of(d.vfx_level) >= SkillRows.full()
	var k := 1.0
	if d.done_dmg_k > 0.0 and done:
		k = d.done_dmg_k
	elif not d.stage_dmg_k.is_empty():
		k = GrowthStep.k(d.stage_dmg_k, d.vfx_level, 1.0)
	if done and d.done_crowd_k != 1.0:
		c.crowd_k = d.done_crowd_k
	elif not d.stage_crowd_k.is_empty():
		c.crowd_k = GrowthStep.k(d.stage_crowd_k, d.vfx_level, 1.0)
	if k != 1.0:
		c.min_damage = roundi(d.min_damage * k)
		c.max_damage = roundi(d.max_damage * k)
	return c
