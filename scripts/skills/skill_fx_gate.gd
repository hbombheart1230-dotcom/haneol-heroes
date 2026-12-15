class_name SkillFxGate
extends RefCounted
## 큰 연출이 열리는 성장 단계 (사용자 12-15 '가': "광개토 반격 스킬은 초장부터 너무 레벨이 높은데?").
## 컷인·소리 층·내리꽂는 소리·도장은 기술 데이터의 *_from_stage 칸으로 단계마다 연다 (0 = 처음부터, GrowthStep.on).
## 그림·소리만 — 판정·피해·기절은 그대로. 성장을 안 쓰는 기술(SkillDef.growth 끔)은 늘 열림.
## 이 스크립트는 SkillDef를 읽기만 한다: SkillDef·GrowthStep 쪽에서 이 이름을 가리키지 않는다 (서로 가리키는 타입 고리 금지).


## 이 기술이 from 단계 연출을 열었나.
static func open(d: SkillDef, from: int) -> bool:
	if d == null:
		return false
	return from <= 0 or not d.growth or GrowthStep.on(from, d.vfx_level)


## 컷인을 띄울지 (cutin이 켜져 있고 cutin_from_stage에 닿았나).
static func cutin(d: SkillDef) -> bool:
	return d != null and d.cutin and open(d, d.cutin_from_stage)


## 지금 단계에서 울릴 발동 소리 층 (sfx_layer_stages 같은 칸 = 그 소리가 열리는 단계, 비거나 짧으면 0).
static func cast_layers(d: SkillDef) -> Array[StringName]:
	var out: Array[StringName] = []
	if d == null:
		return out
	for i in d.sfx_layers.size():
		var from := d.sfx_layer_stages[i] if i < d.sfx_layer_stages.size() else 0
		if open(d, from):
			out.append(d.sfx_layers[i])
	return out


## 내리꽂는 순간 소리: impact_sfx_from_stage 전에는 impact_sfx_early (비면 없음).
static func impact_sound(d: SkillDef) -> StringName:
	if d == null:
		return &""
	return d.impact_sfx if open(d, d.impact_sfx_from_stage) else d.impact_sfx_early
