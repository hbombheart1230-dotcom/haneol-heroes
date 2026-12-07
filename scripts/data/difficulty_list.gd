class_name DifficultyList
extends Resource
## 난이도 단계 목록 (data/difficulty/list.tres). 전장 고르기의 난이도 단추와 저장 값이 읽는다.
## curve.tres(DifficultyCurve)는 전장 순서에 따른 바탕 곡선이라 따로다.

const PATH := "res://data/difficulty/list.tres"

@export var entries: Array[DifficultyData] = []
## 켜면 모든 단계가 열려 있다 (시험·디버그용). 끄면 단계마다 opens_after_level 조건 (DifficultyUnlock).
@export var all_open: bool = false


static func get_default() -> DifficultyList:
	return load(PATH) as DifficultyList


func entry(id: StringName) -> DifficultyData:
	for e in entries:
		if e and e.id == id:
			return e
	return entries[0] if not entries.is_empty() else null


## 저장된 id의 단계 (모르는 id는 첫 단계 = 보통).
func level_of(id: StringName) -> int:
	var e := entry(id)
	return e.level if e else 0


## 단추를 한 번 누르면 이어지는 단계의 id (끝이면 처음으로). 닫힌 단계는 건너뛴다.
## open_check(e: DifficultyData) -> bool가 있으면 그것으로 열림을 본다 (전장마다, DifficultyUnlock).
func next_id(id: StringName, open_check: Callable = Callable()) -> StringName:
	if entries.is_empty():
		return id
	var i := 0
	for k in entries.size():
		if entries[k] and entries[k].id == id:
			i = k
			break
	for step in range(1, entries.size() + 1):
		var e := entries[(i + step) % entries.size()]
		if e and (bool(open_check.call(e)) if open_check.is_valid() else is_open(e)):
			return e.id
	return id


## 조건 없이 볼 때의 열림: 모두 열기가 켜져 있거나 처음부터 열린 단계.
func is_open(e: DifficultyData) -> bool:
	return all_open or e.opens_after_level < 0 or OpenAll.on()
