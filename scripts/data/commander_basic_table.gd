class_name CommanderBasicTable
extends Resource
## 적장 id(대장·중장·정예, EnemyData.id) → 평타 자료 (CommanderBasicData). 줄이 없으면 예전처럼 기술만.
## 12-22 사용자: "필요하면 중장 정예도 써도 되고" — 지금은 시마즈 시안 한 줄뿐, 누구에게 넣을지는 시안을 본 뒤 정한다. 광폭 값은 대장만 쓴다.

@export var rows: Dictionary[StringName, CommanderBasicData] = {}


func row(id: StringName) -> CommanderBasicData:
	var d: CommanderBasicData = rows.get(id)
	return d if d and d.enabled and not d.swings.is_empty() else null


## 끈(enabled=false) 줄도 칼붓 값은 읽는다: 평타는 보류여도 있는 기술 베기 그림은 그린다.
func raw(id: StringName) -> CommanderBasicData:
	return rows.get(id)
