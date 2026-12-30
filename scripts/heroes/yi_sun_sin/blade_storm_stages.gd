class_name BladeStormStages
extends RefCounted
## 칼바람 넓게 장 수마다의 닿는 끝·각·칼 피해·완성 졸병 몫 (32): 성장·한계가 다 정해진 뒤 덮는다. 표는 BladeStormSkill 자료.
## 변형 카드(긴·번지는 바람)의 닿는 끝·각 몫(reach_add·cone_k·cone_add)은 표 위에 얹는다 — 표가 카드를 지우지 않는다 (아스트라 12-27 1번).


static func apply(d: BladeStormSkill) -> BladeStormSkill:
	if d == null or (d.stage_reach.is_empty() and d.stage_deg.is_empty() and d.stage_dmg_k.is_empty() and d.done_crowd_k == 1.0 and d.stage_crowd_k.is_empty() and d.done_dmg_k <= 0.0 and d.reach_add == 0.0 and d.cone_k == 1.0 and d.cone_add == 0.0):
		return d
	var c := d.duplicate() as BladeStormSkill
	if not d.stage_reach.is_empty():
		c.radius = GrowthStep.k(d.stage_reach, d.vfx_level, d.radius)
	var deg := d.narrow_deg if d.cone_k < 1.0 and not d.narrow_deg.is_empty() else d.stage_deg
	if not deg.is_empty():
		c.cone_deg = GrowthStep.k(deg, d.vfx_level, d.cone_deg)
	c.radius += d.reach_add
	c.cone_deg = c.cone_deg * d.cone_k + d.cone_add
	if d.reach_add > 0.0 and c.is_line():  # 외줄기 막타도 그려진 끝까지 (완성 때 맞던 자리가 변형 뒤 340에서 끊기지 않게)
		c.line_len = maxf(d.line_len, c.radius)
	var form := d.side_cuts > 0 or d.line_k > 0  # 완성 몫은 변형(번지는·긴 바람)의 덤을 셈한 값: 다 찼어도 고르기 전에는 장 수의 몫 그대로 (다섯 장보다 약해지지 않게, 12-27)
	var done := form and SkillRows.wide_of(d.vfx_level) >= SkillRows.full() and SkillRows.many_of(d.vfx_level) >= SkillRows.full()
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
