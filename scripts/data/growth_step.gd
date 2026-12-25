class_name GrowthStep
extends RefCounted
## 기술 모습 단계 배열 읽기 (사용자 12-10 '단계 발전이 안 보여'): 배열 칸 = 성장 단계 0~4 (SkillGrowthData.stage_of(vfx_level)).
## 비면 기본값, 칸이 모자라면 마지막 칸. 판정·피해와 무관한 그림 값에만 쓴다 (판정은 SkillGrowthData.size 그대로).


static func stage(level: int) -> int:
	var g := SkillGrowthData.get_default()
	return g.stage_of(level) if g else 0


static func k(arr: PackedFloat32Array, level: int, def: float = 1.0) -> float:
	if arr.is_empty():
		return def
	return arr[mini(SkillRows.wide_of(level) if SkillRows.packed(level) else stage(level), arr.size() - 1)]


static func n(arr: PackedInt32Array, level: int, def: int) -> int:
	if arr.is_empty():
		return def
	return arr[mini(SkillRows.many_of(level) if SkillRows.packed(level) else stage(level), arr.size() - 1)]


## 이 단계부터 켬 (from < 0이면 끔).
static func on(from: int, level: int) -> bool:
	return from >= 0 and stage(level) >= from
