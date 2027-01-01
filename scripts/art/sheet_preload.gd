class_name SheetPreload
extends RefCounted
## 판 시작 때 그 전장에서 나올 수 있는 적 그림만 미리 읽는다 (SpriteSheetSet은 그림을 처음 쓸 때 읽으므로,
## 미리 안 읽으면 그 적이 처음 나오는 틀에 읽느라 끊긴다). 전장 자료(StageTheme)에서 닿는 자료를 모두 따라가 시트를 모은다:
## 물결·우두머리·정예·부르기 대형·소환·중간 우두머리 등 어디에 걸려 있든 (새 칸이 생겨도 따로 적지 않게). 끊김 12-04.


## 지난 판 전장에서 미리 읽은 시트 (전장이 바뀌면 이번 전장에 없는 것은 그림을 놓는다: 판을 거듭해도 쌓이지 않게).
static var _live: Array[SpriteSheetSet] = []


## st에서 닿는 시트를 모두 미리 읽고, 지난 전장에만 있던 시트의 그림은 놓는다. 읽은 시트 수.
static func stage(st: StageTheme) -> int:
	var n := _swap(collect(st, true) if st else ([] as Array[SpriteSheetSet]))
	for s in _live:
		s.shared_sprite_frames()  # 칸 묶음(시트마다 300칸 안팎)도 지금: 그 적이 싸움 중 처음 나오는 틀에 만들던 것
	return n


## 전장은 그대로 두고 적만 바뀔 때 (적장 사냥의 다음 싸움): 이 적들의 시트만 쥐고 지난 싸움 것은 놓는다. 읽은 시트 수.
static func foes(list: Array[EnemyData]) -> int:
	var sheets: Array[SpriteSheetSet] = []
	for d in list:
		for s in collect(d, true):
			if not sheets.has(s):
				sheets.append(s)
	return _swap(sheets)


static func _swap(sheets: Array[SpriteSheetSet]) -> int:
	for old: SpriteSheetSet in _live:
		if not sheets.has(old):
			old.release()
	_live = sheets
	for s: SpriteSheetSet in sheets:
		s.preload_textures()
	return sheets.size()


## root(조작 안내 자료 등)에서 닿는 시트를 미리 읽는다 (놓지 않는다). 읽은 시트 수.
static func preload_from(root: Resource) -> int:
	var sheets := collect(root) if root else ([] as Array[SpriteSheetSet])
	for s: SpriteSheetSet in sheets:
		s.preload_textures()
	return sheets.size()


## root에서 자료 연결(내보낸 속성·배열·사전)을 따라 닿는 SpriteSheetSet 모두. 그림(Texture)·장면(PackedScene)·스크립트는 들어가지 않는다.
## skip_3d: 구운 그림을 안 쓰는 3D 적(EnemySprite3D.sheetless)의 시트는 뺀다 (같은 시트를 쓰는 2D 적이 있으면 그 적을 거쳐 들어온다).
static func collect(root: Resource, skip_3d: bool = false) -> Array[SpriteSheetSet]:
	var out: Array[SpriteSheetSet] = []
	var seen := {}
	var todo: Array = [root]
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v)
			continue
		if v is Dictionary:
			todo.append_array((v as Dictionary).values())
			continue
		if not (v is Resource) or v is Texture or v is PackedScene or v is Script or v is Mesh or v is AudioStream:
			continue
		var id := (v as Object).get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		if v is SpriteSheetSet:
			out.append(v)
			continue
		var bodiless := skip_3d and v is EnemyData and EnemySprite3D.sheetless(v)
		for p in (v as Object).get_property_list():
			if bodiless and p["name"] == "sprite_sheet":
				continue
			if p["usage"] & PROPERTY_USAGE_STORAGE and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY or p["type"] == TYPE_DICTIONARY):
				todo.append((v as Object).get(p["name"]))
	return out


## 지금 쥐고 있는 시트들의 그림 (처음 그리는 틀에 GPU가 멈칫하지 않게 PickFirstDraw가 한 번씩 그린다).
static func live_textures() -> Array[Texture2D]:
	var out: Array[Texture2D] = []
	for s: SpriteSheetSet in _live:
		for i in s.texture_count():
			var t := s.texture(i)
			if t != null and not out.has(t):
				out.append(t)
	return out
