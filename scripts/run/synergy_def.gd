class_name SynergyDef
extends Resource
## 강화 패 짝 (맞물림): needs의 패를 모두 가지면 effect가 켜진다 (그 판 동안). 영웅의 UpgradePool.synergies에 둔다.
## 효과 수치는 effect 데이터에. 영웅·짝이 늘어도 데이터만 더한다 (docs/research/upgrade_synergies.md).

@export var id: StringName = &""
@export var title: String = ""
@export_multiline var description: String = ""
## 짝이 맞는 순간 패에 적는 한 줄 (공백 빼고 12자 안).
@export var line: String = ""
## 둘 다(모두) 가져야 하는 패 (UpgradeDef.id).
@export var needs: Array[StringName] = []
@export var effect: SynergyEffect
## 짝 상대 하나를 이미 가졌을 때 나머지 패의 뽑기 가중치 배율 (1 = 보정 없음, 문서 권장 1.2~1.5).
@export var partner_weight: float = 1.0
## 이 난이도(0 보통·1 어려움·2 지옥)부터 짝이 켜지고 패 고르기에 보인다. 기본 0 = 보통부터 (사용자 2026-12-02: 짝패가 잘 보이게 바뀌어), 새 짝 데이터가 빠뜨려도 보통부터.
@export var min_level: int = 0
## 켜질 때 위쪽 "짝이 맞았다" 띠를 띄운다 (변형 카드가 켜는 짝은 고를 때 카드에서 이미 보았으니 끈다).
@export var announce: bool = true


## 지금 판 난이도(SynergyState.level)에서 쓰는 짝인지.
func open() -> bool:
	return SynergyState.level >= min_level


## 고른 패(id → 횟수)로 짝이 맞았는지.
func met(stacks: Dictionary) -> bool:
	if needs.is_empty() or effect == null or not open():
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
