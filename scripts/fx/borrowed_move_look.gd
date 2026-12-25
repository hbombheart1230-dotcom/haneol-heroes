class_name BorrowedMoveLook
extends RefCounted
## 무대 원소를 빌리는 정예·중장의 기술 그림 색과 시간: BossElementFx에서 뗌 (30). 제 원소를 가진 대장은 그대로.

## 정예·중장 공용 기술 그림(MoveVfxTable) 색 띠 (12-22): 무대 원소를 빌리는 벌(제 원소 없음)이고 원소에 move_ramp가 있으면 그것,
## 아니면 군대 색(EnemyFxSet.move_ramp) 그대로.
static func move_ramp(fx: EnemyFxSet) -> VfxRamp:
	if fx == null:
		return null
	var el := _borrowed(fx)
	return el.move_ramp if el and el.move_ramp else fx.move_ramp


## 기술 그림 시간 배율 (빌린 무대 원소의 move_time, 서랍 번호마다, 없으면 1).
static func move_time_k(fx: EnemyFxSet, tag: StringName) -> float:
	var el := _borrowed(fx) if fx else null
	return el.move_time_k(tag) if el else 1.0


static func _borrowed(fx: EnemyFxSet) -> BossElementSet:
	return fx.element_set() if fx.element == null and BossElementFx.on(fx) else null


static var _timed := {}


## 무대 원소를 빌리는 정예·중장 기술 그림 시간 (12-22 효과 볼륨): 틀(BossFxFrame)이 세운 본 그림·잔향·바닥 먹의 시간과 시차에
## move_time 배율 (그 공격의 서랍 번호). 크기·판정·예고는 그대로. 1이면 그대로 (한 번 만들어 둠).
static func timed(fx: EnemyFxSet, d: EnemyAttackData, v: SkillVfxData) -> SkillVfxData:
	if v == null or d == null:
		return v
	var k := move_time_k(fx, d.move_tag)
	if k == 1.0:
		return v
	var key := [v, k]
	var out: SkillVfxData = _timed.get(key)
	if out == null:
		out = _scaled(v, k)
		if v.stack:
			out.stack = v.stack.duplicate() as VfxStackData
			var ls: Array[SkillVfxData] = []
			for l in v.stack.layers:
				ls.append(_scaled(l, k) if l else null)
			out.stack.layers = ls
			var dl := PackedFloat32Array()
			for x in v.stack.delays:
				dl.append(x * k)
			out.stack.delays = dl
		_timed[key] = out
	return out


static func _scaled(v: SkillVfxData, k: float) -> SkillVfxData:
	var o := v.duplicate() as SkillVfxData
	for f in ["decal_time", "strip_time", "ground_time"]:
		o.set(f, float(o.get(f)) * k)
	return o
