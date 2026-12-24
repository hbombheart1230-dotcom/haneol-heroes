class_name FoeHuntAhead
extends RefCounted
## 적장 사냥: 다음 칸 하나를 싸우는 동안 뒤에서 미리 읽는다 (메인 12-24, 폰에서 칸 넘어갈 때 끊김).
## 두 걸음: ① 다음 주인 전장·대장·중장 자료 (FoeHuntPlan.files) → ② 그 적들의 그림·3D 모델·동작 파일.
## 읽은 것은 쥐고 있다가, 다음 장면이 같은 경로를 읽으면 (StageShelf·SheetPreload·EnemySprite3D.warm) 이미 올라온 것을 받는다.
## 쥐는 것은 다음 칸 하나뿐: 새로 부르면 앞의 것을 놓는다. 그래서 주인 전장은 많아야 둘 (지금 + 다음)이다 (test_foe_hunt_ahead).
## 칸마다 지도로 쓰는 공통 벌판 (FoeHuntData.field)은 작고 늘 같아 사냥 내내 쥔다 (칸마다 다시 읽지 않게).

static var _held: Array = []
static var _asked: PackedStringArray = PackedStringArray()
static var _then_art := false  # 자료를 다 읽으면 그림까지
static var _field: Resource


## 이 자료 파일들과 거기 나오는 적들의 그림을 뒤에서 읽기 시작.
static func fetch(files: PackedStringArray) -> void:
	_held.clear()
	_then_art = true
	_ask(files)
	if _field == null and FoeHunt.data().field != "":
		_field = load(FoeHunt.data().field)


static func _ask(list: PackedStringArray) -> void:
	for p in list:
		if p != "" and not _asked.has(p) and ResourceLoader.exists(p) and ResourceLoader.load_threaded_request(p) == OK:
			_asked.append(p)


## 매 프레임: 다 읽은 것을 받아 쥔다. 남은 수.
static func poll() -> int:
	_take(true)
	if _asked.is_empty() and _then_art:
		_then_art = false
		_ask(paths(_held.filter(func(r: Variant) -> bool: return r is EnemyData)))
	return _asked.size()


static func _take(keep: bool) -> void:
	for i in range(_asked.size() - 1, -1, -1):
		var st := ResourceLoader.load_threaded_get_status(_asked[i])
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			var got := ResourceLoader.load_threaded_get(_asked[i])
			if keep:
				_held.append(got)
		_asked.remove_at(i)


## 사냥이 끝남: 쥔 것을 놓고, 아직 읽는 중인 것은 다 읽히는 대로 받아서 버린다 (안 받으면 엔진에 남는다). 기다리지 않는다.
static func clear() -> void:
	_held.clear()
	_then_art = false
	_field = null
	var tree := Engine.get_main_loop() as SceneTree
	if not _asked.is_empty() and tree and not tree.process_frame.is_connected(_drain):
		tree.process_frame.connect(_drain)


static func _drain() -> void:
	if not _then_art and _held.is_empty():  # 그사이 새 사냥이 읽기 시작했으면 그쪽(poll)이 받는다
		_take(false)
	if _asked.is_empty() or _then_art or not _held.is_empty():
		(Engine.get_main_loop() as SceneTree).process_frame.disconnect(_drain)


## 순수: 이 적들이 쓰는 읽을 파일들 (그림 시트의 그림 · 3D 모델 · 동작 파일). 없는 파일과 3D로만 보이는 적의 구운 시트는 뺀다.
static func paths(foes: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for f in foes:
		var d := f as EnemyData
		if d == null:
			continue
		var found := PackedStringArray()
		for s: SpriteSheetSet in SheetPreload.collect(d, true):
			found.append_array(s.texture_paths)
		var l := EnemySprite3D.live_data(d) if EnemySprite3D.Switch.enabled() else null
		if l:
			found.append(l.model_path)
			for c in l.clips:
				found.append(String((c as Dictionary).get("file", "")))
		for p in found:
			if p != "" and not out.has(p) and ResourceLoader.exists(p):
				out.append(p)
	return out
