class_name VfxStackData
extends Resource
## 효과 겹 쌓기 (연구 12-13 '효과 자연스러움'): 큰 그림 하나(SkillVfxData) 뒤에 붓 그림 겹을 조금씩 시차를 두고 더 터뜨린다.
## 번쩍임 → 큰 그림 → 불똥 → 연기 → 바닥 자국처럼 한 순간이 4~5겹으로 나뉘어 터져 자연스럽다 (한 장을 키우고 돌리기만 하던 것 대신).
## 겹 하나 = layers[i] (SkillVfxData 그대로: 그림·빛·입자·바닥 자국), delays[i]초 뒤, 크기 = 큰 그림 반지름 × sizes[i].
## 겉모습만: 판정·시간·피해는 그대로. SkillVfxData.stack에 걸고 EnemyAttackFx.play가 VfxStack으로 터뜨린다.
## 시험 스위치 '순신 효과' 지금/겹 (test_toggles.tres → 묶음 스위치 gate.on, 기본 겹).

## 끄면 겹 없이 큰 그림만 (예전 그대로).
@export var enabled: bool = true
## 여러 겹 묶음을 한꺼번에 켜고 끄는 스위치 (영웅 하나의 모든 겹). 비면 늘 켬.
@export var gate: VfxStackGate
@export var layers: Array[SkillVfxData] = []
## 겹마다 큰 그림 뒤 몇 초에 (비거나 짧으면 0).
@export var delays: PackedFloat32Array = PackedFloat32Array()
## 겹마다 크기 = 큰 그림의 칠해진 반지름 × 이 값 (비거나 짧으면 1, 0이면 겹 제 데이터 크기).
@export var sizes: PackedFloat32Array = PackedFloat32Array()


## 터뜨릴 차례 (순수 계산, 시험용): [{vfx, delay, fit}], fit = 그림 반지름(px, 0이면 데이터 크기). 끔이면 빈 배열.
func plan(fit: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not enabled or (gate != null and not gate.on):
		return out
	for i in layers.size():
		var v := layers[i]
		if v == null:
			continue
		var k := sizes[i] if i < sizes.size() else 1.0
		out.append({"vfx": v, "delay": maxf(delays[i] if i < delays.size() else 0.0, 0.0),
			"fit": fit * k if fit > 0.0 and k > 0.0 else 0.0})
	return out
