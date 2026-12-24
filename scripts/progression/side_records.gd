class_name SideRecords
extends RefCounted
## 곁 모드 기록 (끝없는 싸움·적장 사냥, 12-23): 모드 × 영웅마다 가장 좋은 판 하나. 폰 안 저장만.
## 있는 저장 칸(GameSettings.run_records) 안의 "side" → 옛 저장은 그대로 읽히고 빈 기록으로 시작한다.
## 무엇이 더 좋은 기록인지는 모드 자료가 정한다 (SideModeData.order_keys). 시뮬·봇은 남기지 않는다 (RunRecords.recording).

const ROOT := "side"


static func _root() -> Dictionary:
	var r: Dictionary = GameSettings.run_records
	if not (r.get(ROOT) is Dictionary):
		r[ROOT] = {}
	return r[ROOT]


## 난이도마다 따로 두는 모드는 difficulty(0~2)를 붙인다 (-1 = 영웅마다 하나).
static func key(mode: StringName, hero_id: StringName, difficulty: int = -1) -> String:
	return "%s/%s" % [mode, hero_id] if difficulty < 0 else "%s/%s/%d" % [mode, hero_id, difficulty]


static func _level(d: SideModeData, difficulty: int) -> int:
	return maxi(difficulty, 0) if d and d.by_difficulty else -1


## 그 판의 기록 자리 (난이도까지 붙인 이름).
static func key_of(d: SideModeData, hero_id: StringName, values: Dictionary) -> String:
	return key(d.id, hero_id, _level(d, int(values.get("difficulty", 0))))


## 기록 자리를 그대로 되돌린다 ({} = 비움). 도중 기록을 거두고 판 끝 기록을 새로 견줄 때 (SideMode.finish).
static func put_back(k: String, value: Dictionary) -> void:
	if value.is_empty():
		_root().erase(k)
	else:
		_root()[k] = value


## 이 영웅의 가장 좋은 기록 (사본, 없으면 {}).
static func best(mode: StringName, hero_id: StringName, difficulty: int = 0) -> Dictionary:
	var v: Variant = _root().get(key(mode, hero_id, _level(SideMode.data(mode), difficulty)), {})
	return (v as Dictionary).duplicate() if v is Dictionary else {}


## 판 끝: 더 좋으면 바꿔 넣는다 (저장은 부른 쪽). 반환 {"new": 새 기록인가, "best": 넣은 뒤 가장 좋은 기록, "before": 그 전 것}.
static func submit(d: SideModeData, hero_id: StringName, values: Dictionary) -> Dictionary:
	var level := _level(d, int(values.get("difficulty", 0)))
	var v: Variant = _root().get(key(d.id, hero_id, level), {})
	var before: Dictionary = (v as Dictionary).duplicate() if v is Dictionary else {}
	var now := d.kept(values)
	var out := {"new": false, "best": before, "before": before}
	if not RunRecords.recording or hero_id == &"" or now.is_empty() or not d.better(now, before):
		return out
	_root()[key(d.id, hero_id, level)] = now
	out["new"] = true
	out["best"] = now.duplicate()
	return out
