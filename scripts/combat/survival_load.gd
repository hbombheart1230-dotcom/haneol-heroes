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
var _tex_held := {}  # 그림 경로 → Texture (다음 바퀴용으로 거둔 것: 그 바퀴가 열려도 쥐고 있어야 첫 등장이 받는다)
var _drop: Array = []  # 놓을 차례의 지난 바퀴 졸병·대형 데이터 (한 번에 하나씩: 그림 놓기가 한 틀에 몰리지 않게)
var _sheets_memo := {}  # 자료 → 그 자료에서 닿는 시트들 (SheetPreload.collect는 자료 그물을 다 훑어 한 번에 수십 ms: 놓을 줄이 있는 동안 0.25초마다 부르면 전투 틱이 끊긴다, S20 12-25 밤 판)
var _tex_prev := {}  # 지난 바퀴가 거두어 이번 바퀴가 쓰는 것 (다음 hold()가 놓는다. 쓴 것은 시트가 따로 쥔다)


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
		for tp in _art(r):
			if not _tex_asked.has(tp) and not _tex_held.has(tp) and ResourceLoader.load_threaded_request(tp) == OK:
				_tex_asked[tp] = true
		return  # 한 틀에 한 종류 (자료 훑기가 몇 ms)


## 이 자료에서 닿는 그림 파일들: 졸병이면 3D 모델 포함 (FoeHuntAhead.paths), 대형이면 구성원 시트의 그림.
func _art(r: Resource) -> PackedStringArray:
	if r is EnemyData:
		return FoeHuntAhead.paths([r])
	var out := PackedStringArray()
	for s: SpriteSheetSet in SheetPreload.collect(r, true):
		for tp in s.texture_paths:
			if tp != "" and not out.has(tp) and ResourceLoader.exists(tp):
				out.append(tp)
	return out


## 다 읽힌 그림을 거둬 쥔다 (부탁만 하고 거두지 않으면 엔진이 결과를 붙들고 있다). 읽는 중인 것은 기다리지 않는다.
func reap() -> void:
	for tp in _tex_asked.keys():
		var st := ResourceLoader.load_threaded_get_status(tp)
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		_tex_asked.erase(tp)
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_tex_held[tp] = ResourceLoader.load_threaded_get(tp)


## 지난 바퀴 데이터 하나의 시트를 놓는다 (SpriteSheetSet.release: 정적 SpriteFrames 캐시·읽어 둔 그림). 이번 바퀴나 다음 바퀴가 같이
## 쓰는 시트는 남긴다. 살아 있는 졸병은 제 SpriteFrames를 쥐고 있어 그림이 남는다. 다시 나올 종류는 warm_step이 미리 다시 읽는다.
## 한 번에 하나만: 끝없는 모드는 시간이 갈수록 33종 시트가 쌓여 메모리가 오르던 것을 막는다 (S20 12-25, 9분 1426MB·꼭대기 1.6GB).
func _sheets_of(r: Resource) -> Array[SpriteSheetSet]:
	if r is BossElementSet:  # 원소 색 벌에는 시트가 없다: 훑지도 쥐고 있지도 않는다
		return [] as Array[SpriteSheetSet]
	if not _sheets_memo.has(r):
		if _sheets_memo.size() > 160:  # 바퀴마다 새 사본(SurvivalScale)이 생겨 쌓인다: 가끔 비운다
			_sheets_memo.clear()
		_sheets_memo[r] = SheetPreload.collect(r, true)
	return _sheets_memo[r]


func drop_step(extra_live: Array = []) -> void:
	if _drop.is_empty():
		return
	var old: Resource = _drop.pop_front()
	var live := {}  # 이번·다음 바퀴가 쓰는 시트: 놓지 않고 줄에서도 뺀다 (그 바퀴가 끝나면 hold가 다시 줄에 올린다)
	for r in _held.values() + _ready.values():
		for s: SpriteSheetSet in _sheets_of(r):
			live[s] = true
	var alive := {}  # 살아 있는 적 + 줄에 되돌아간 졸병(extra_live)이 닿는 시트 전부: 놓지 않고 기다린다 (줄이 빈 뒤 다시)
	for r in extra_live:
		for s: SpriteSheetSet in _sheets_of(r):
			alive[s] = true
	var seen := {}
	var tree := Engine.get_main_loop() as SceneTree
	for n in (tree.get_nodes_in_group(Enemy.GROUP) if tree else []):
		var e := n as Enemy
		if e and e.data and not seen.has(e.data):
			seen[e.data] = true
			for s: SpriteSheetSet in _sheets_of(e.data):
				alive[s] = true
	var wait := false
	for s: SpriteSheetSet in _sheets_of(old):
		if live.has(s):
			continue
		if alive.has(s):
			wait = true
		else:
			s.release()
	if wait and not _drop.has(old):
		_drop.append(old)  # 살아 있던 것이 쓰러진 뒤 다시


## 이번 바퀴 것을 쥔다 (미리 읽었으면 그것, 아니면 지금 읽기). 목록에 없는 지난 것은 놓는다.
func hold(paths: Array) -> void:
	var keep := {}
	for p in paths:
		var s := String(p)
		if s != "":
			keep[s] = get_res(s)
	for old: Resource in _held.values():  # 이번 바퀴에 없는 지난 것의 시트는 곧 놓는다 (정적 캐시가 쥔 SpriteFrames·그림)
		if old and not keep.values().has(old) and not _drop.has(old):
			_drop.append(old)
	_held = keep
	_ready.clear()
	_tex_prev = _tex_held  # 한 바퀴 더 쥔다 (바로 놓으면 첫 등장이 다시 읽는다 — 12-25 S20 재기), 그 앞 것은 놓는다
	_tex_held = {}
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
