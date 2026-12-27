class_name FoeHuntIndex
extends Resource
## 적장 사냥의 바구니 목차 (메모리 다이어트 29): 전장마다 대장·중장 자료의 경로와 이름만. 전에는 사냥을 시작할 때 열두 전장을 통째로 읽어
## 중장을 찾고, 그 중장들을 사냥 내내 쥐었다. 전장의 대장·중장을 바꾸면 여기도 바꾼다 (test_foe_hunt_ahead가 전장과 견준다).

const PATH := "res://data/runs/foe_hunt_index.tres"

## 전장 id → {"boss": 경로, "boss_name": 이름, "mids": 경로들, "mid_names": 이름들, "element": 무대 원소 경로 (없으면 없음)}
@export var stages: Dictionary = {}


static func get_default() -> FoeHuntIndex:
	return load(PATH) as FoeHuntIndex


func has(stage: StringName) -> bool:
	return stages.has(String(stage))


func boss_path(stage: StringName) -> String:
	return String((stages.get(String(stage), {}) as Dictionary).get("boss", ""))


func boss_name(stage: StringName) -> String:
	return String((stages.get(String(stage), {}) as Dictionary).get("boss_name", ""))


func element(stage: StringName) -> BossElementSet:
	var p := String((stages.get(String(stage), {}) as Dictionary).get("element", ""))
	return load(p) as BossElementSet if p != "" else null


func mids(stage: StringName) -> PackedStringArray:
	return (stages.get(String(stage), {}) as Dictionary).get("mids", PackedStringArray())


## 중장 자료 경로의 이름 (없으면 빈 글).
func mid_name(path: String) -> String:
	for k in stages:
		var i := (stages[k]["mids"] as PackedStringArray).find(path)
		if i >= 0:
			return stages[k]["mid_names"][i]
	return ""
