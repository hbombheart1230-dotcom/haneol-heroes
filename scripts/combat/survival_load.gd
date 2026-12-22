class_name SurvivalLoad
extends RefCounted
## 끝없는 싸움 그림 읽기: 바퀴마다 이번 바퀴 졸병·대형만 쥐고, 다음 바퀴 것은 뒤에서 미리 읽는다 (ResourceLoader 실 읽기).
## 지난 바퀴 것은 놓는다 — 아직 살아 있거나 줄에 되돌아간 졸병은 제 데이터를 쥐고 있어 그림도 남는다.
## 한꺼번에 쥐는 졸병 종류 ≈ (이번 3 + 대형 1) + (다음 3 + 1) ≈ 8종 ≈ 160MB 안 (33종 모두 ≈ 670MB 대신).

var _held := {}  # 경로 → Resource (이번 바퀴)
var _asked := {}  # 경로 → true (뒤에서 읽는 중)


## 다음 바퀴 것을 뒤에서 읽기 시작.
func prefetch(paths: Array) -> void:
	for p in paths:
		var s := String(p)
		if s == "" or _held.has(s) or _asked.has(s):
			continue
		if ResourceLoader.load_threaded_request(s) == OK:
			_asked[s] = true


## 이번 바퀴 것을 쥔다 (미리 읽었으면 그것, 아니면 지금 읽기). 목록에 없는 지난 것은 놓는다.
func hold(paths: Array) -> void:
	var keep := {}
	for p in paths:
		var s := String(p)
		if s != "":
			keep[s] = get_res(s)
	_held = keep


func get_res(path: String) -> Resource:
	if _held.has(path):
		return _held[path]
	if _asked.has(path):
		_asked.erase(path)
		var r := ResourceLoader.load_threaded_get(path)
		if r:
			return r
	return load(path) if path != "" and ResourceLoader.exists(path) else null


func held_count() -> int:
	return _held.size()
