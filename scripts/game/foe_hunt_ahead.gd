class_name FoeHuntAhead
extends RefCounted
## 적장 사냥: 다음 칸의 적 그림을 싸우는 동안 뒤에서 미리 읽는다 (메인 12-24, 폰에서 칸 넘어갈 때 끊김).
## 그림 시트의 그림 파일 · 3D 모델 · 동작 파일을 ResourceLoader 실 읽기로 부르고, 다 읽은 것은 쥐고 있는다 —
## 다음 장면이 같은 경로를 읽으면 (SheetPreload·EnemySprite3D.warm) 이미 올라온 것을 받는다.
## 쥐는 것은 다음 칸 것 하나뿐: 새로 부르면 앞의 것을 놓는다 (그 칸에서 쓰는 중인 것은 장면이 쥐고 있다).

static var _held: Array = []
static var _asked: PackedStringArray = PackedStringArray()


## 이 적들의 그림을 뒤에서 읽기 시작. 부른 경로 수.
static func fetch(foes: Array) -> int:
	_held.clear()
	for p in paths(foes):
		if not _asked.has(p) and ResourceLoader.load_threaded_request(p) == OK:
			_asked.append(p)
	return _asked.size()


## 매 프레임: 다 읽은 것을 받아 쥔다. 남은 수.
static func poll() -> int:
	for i in range(_asked.size() - 1, -1, -1):
		var st := ResourceLoader.load_threaded_get_status(_asked[i])
		if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS:
			continue
		if st == ResourceLoader.THREAD_LOAD_LOADED:
			_held.append(ResourceLoader.load_threaded_get(_asked[i]))
		_asked.remove_at(i)
	return _asked.size()


static func clear() -> void:
	_held.clear()


## 순수: 이 적들이 쓰는 읽을 파일들 (그림 시트의 그림 · 3D 모델 · 동작 파일). 없는 파일은 뺀다.
static func paths(foes: Array) -> PackedStringArray:
	var out := PackedStringArray()
	for f in foes:
		var d := f as EnemyData
		if d == null:
			continue
		var found := PackedStringArray()
		for s: SpriteSheetSet in SheetPreload.collect(d):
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
