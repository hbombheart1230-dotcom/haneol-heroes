class_name TitleList
extends Resource
## 칭호 목록 (쉬운 것부터 순서대로 — '다음에 노릴 것'은 이 순서에서 처음 못 딴 것).

const PATH := "res://data/titles/titles.tres"
static var _default: TitleList

@export var titles: Array[TitleDef] = []


static func get_default() -> TitleList:
	if _default == null:
		_default = load(PATH) as TitleList
	return _default


func by_id(id: StringName) -> TitleDef:
	for t in titles:
		if t.id == id:
			return t
	return null
