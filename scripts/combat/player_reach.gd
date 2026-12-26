class_name PlayerReach
extends RefCounted
## 영웅의 지금 손 닿는 거리 (px, 몸 둘레 뺀 중심 거리): 평타 사거리 × 연타 사거리 배율 최대와 4타(탭) 기술 반경 × 성장 배율 중 큰 것.
## 명량 화염 무사 '손 밖에서 드나들기' (EnemyBehaviourData.keep_outside_reach)가 읽는다 — 범위 성장에 맞서는 적.


static func now(p: Player) -> float:
	if p == null or not is_instance_valid(p):
		return 0.0
	var reach := 0.0
	var c := p.get_node_or_null("SkillCaster") as SkillCaster
	var aa := c.auto_attack() if c else (p.get_node_or_null("AutoAttack") as AutoAttack)
	if aa and aa.stats() and aa.stats().use_melee:
		var s := aa.stats()
		var k := 1.0
		for m in s.step_range_mults:
			k = maxf(k, m)
		reach = s.melee_range * k
	if c:
		reach = maxf(reach, tap_radius(c.def_of(SkillCaster.Slot.TAP)))
	return reach


## 탭 기술 반경 × 성장 배율 (반경이 없는 기술은 0).
static func tap_radius(d: SkillDef) -> float:
	if d == null or not ("radius" in d):
		return 0.0
	var r := float(d.get("radius"))
	if d is HaeryongSkill:
		r = (d as HaeryongSkill).fan_reach()  # 부채 파도는 반경 × reach_mult
	elif d is QuakeSkill:
		r = (d as QuakeSkill).reach()  # 앞 금 가르기도 같음
	if SkillGrowthData.applies(d):
		r *= SkillGrowthData.get_default().judge_size(d)
	return minf(r, d.range_end if d.range_end > 0.0 else SkillGrowthData.get_default().free_radius_cap) if CardFree.range_capped() and SkillGrowthData.get_default().free_radius_cap > 0.0 else r
