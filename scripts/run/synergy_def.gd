class_name SynergyDef
extends Resource
## 강화 패 짝 (맞물림): needs의 패를 모두 가지면 effect가 켜진다 (그 판 동안). 영웅의 UpgradePool.synergies에 둔다.
## 효과 수치는 effect 데이터에. 영웅·짝이 늘어도 데이터만 더한다 (docs/research/upgrade_synergies.md).

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
## 둘 다(모두) 가져야 하는 패 (UpgradeDef.id).
@export var needs: Array[StringName] = []
@export var effect: SynergyEffect
## 짝 상대 하나를 이미 가졌을 때 나머지 패의 뽑기 가중치 배율 (1 = 보정 없음, 문서 권장 1.2~1.5).
@export var partner_weight: float = 1.0


## 고른 패(id → 횟수)로 짝이 맞았는지.
func met(stacks: Dictionary) -> bool:
	if needs.is_empty() or effect == null:
		return false
	for n in needs:
		if int(stacks.get(n, 0)) <= 0:
			return false
	return true


## id 말고 다른 필요한 패를 하나라도 가졌는지.
func holds_other(id: StringName, stacks: Dictionary) -> bool:
	for n in needs:
		if n != id and int(stacks.get(n, 0)) > 0:
			return true
	return false


## id 말고 다른 필요한 패를 모두 가졌는지 (id를 고르면 맞는다).
func holds_all_but(id: StringName, stacks: Dictionary) -> bool:
	if not needs.has(id):
		return false
	for n in needs:
		if n != id and int(stacks.get(n, 0)) <= 0:
			return false
	return true
