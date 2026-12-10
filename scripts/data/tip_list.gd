class_name TipList
extends Resource
## 처음 안내 목록 (data/tips/tips.tres). 새 안내는 TipData 한 줄 더하면 된다.

const PATH := "res://data/tips/tips.tres"

@export var tips: Array[TipData] = []


static func get_default() -> TipList:
	return load(PATH) as TipList
