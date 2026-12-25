class_name SurvivalLoad
extends RefCounted
## 끝없는 싸움 그림 읽기: 바퀴마다 이번 바퀴 졸병·대형만 쥐고, 다음 바퀴 것은 뒤에서 미리 읽는다 (ResourceLoader 실 읽기).
## 지난 바퀴 것은 놓는다 — 아직 살아 있거나 줄에 되돌아간 졸병은 제 데이터를 쥐고 있어 그림도 남는다.
## 한꺼번에 쥐는 졸병 종류 ≈ (이번 3 + 대형 1) + (다음 3 + 1) ≈ 8종 ≈ 160MB 안 (33종 모두 ≈ 670MB 대신).

var _held := {}  # 경로 → Resource (이번 바퀴)
var _asked := {}  # 경로 → true (뒤에서 읽는 중)
var _ready := {}  # 경로 → Resource (다 읽혀 다음 바퀴를 기다리는 졸병 데이터: 그림 읽기를 뒤에서 시작한 것)
var _warmed := {}  # 경로 → true (그 졸병의 시트 그림 읽기를 이미 부탁함)
var _tex_asked := {}  # 그림 경로 → true (뒤에서 읽는 중: 다 읽히면 reap이 거둔다)
var _tex_held := {}  # 그림 경로 → Texture (거둔 것: 다음 hold()가 놓는다. 시트가 쓰면 시트가 따로 쥔다)


## 다음 바퀴 것을 뒤에서 읽기 시작.
func prefetch(paths: Array) -> void:
	for p in paths:
		var s := String(p)
		if s == "" or _held.has(s) or _asked.has(s):
			continue
		if ResourceLoader.load_threaded_request(s) == OK:
			_asked[s] = true


## 다음 바퀴 졸병의 시트 그림을 뒤에서 읽기 시작 (한 번에 한 종류씩, 다 읽힌 졸병 데이터부터).
## 그림은 SpriteSheetSet이 처음 쓸 때 load()로 읽는데 (종류마다 60~330ms, S20 12-25 재기), 뒤에서 부탁해 두면 그 load()가
## 읽힌 것을 그대로 받는다 — 새 종류가 처음 나오는 틀의 멈춤이 사라진다.
func warm_step(paths: Array) -> void:
	for p in paths:
		var s := String(p)
		if s == "" or _warmed.has(s) or not _asked.has(s):
			continue
		if ResourceLoader.load_threaded_get_status(s) != ResourceLoader.THREAD_LOAD_LOADED:
			continue
		_warmed[s] = true
		_asked.erase(s)
		var r := ResourceLoader.load_threaded_get(s)
		if r == null:
			continue
		_ready[s] = r
		for tp in FoeHuntAhead.paths([r]):
			if not _tex_asked.has(tp) and not _tex_held.has(tp) and ResourceLoader.load_threaded_request(tp) == OK:
				_tex_asked[tp] = true
		return  # 한 틀에 한 종류 (자료 훑기가 몇 ms)


## 다 읽힌 그림을 거둬 쥔다 (부탁만 하고 거두지 않으면 엔진이 결과를 붙들고 있다). 읽는 중인 것은 기다리지 않는다.
func reap() -> void:
	for tp in _tex_asked.keys():
		var st := ResourceLoader.load_threaded_get_status(tp)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_tex_asked.erase(tp)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_tex_held[tp] = ResourceLoader.load_threaded_get(tp)


func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		reap()  # 판을 나갈 때: 다 읽힌 것은 거둔다 (읽는 중인 것은 기다리지 않는다)


## 이번 바퀴 것을 쥔다 (미리 읽었으면 그것, 아니면 지금 읽기). 목록에 없는 지난 것은 놓는다.
func hold(paths: Array) -> void:
	var keep := {}
	for p in paths:
		var s := String(p)
		if s != "":
			keep[s] = get_res(s)
	_held = keep
	_ready.clear()
	_tex_held.clear()  # 지난 바퀴에 거둔 그림은 놓는다 (쓰인 것은 시트가 쥐고 있다)
	_warmed.clear()  # 지난 바퀴 표시는 버린다 (다음 prefetch가 새로 부탁)


func get_res(path: String) -> Resource:
	if _held.has(path):
		return _held[path]
	if _ready.has(path):
		return _ready[path]
	if _asked.has(path):
		_asked.erase(path)
		var r := ResourceLoader.load_threaded_get(path)
		if r:
			return r
	return load(path) if path != "" and ResourceLoader.exists(path) else null


func held_count() -> int:
	return _held.size()
