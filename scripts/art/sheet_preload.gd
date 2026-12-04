class_name SheetPreload
extends RefCounted
## 판 시작 때 그 전장에서 나올 수 있는 적 그림만 미리 읽는다 (SpriteSheetSet은 그림을 처음 쓸 때 읽으므로,
## 미리 안 읽으면 그 적이 처음 나오는 틀에 읽느라 끊긴다). 전장 자료(StageTheme)에서 닿는 자료를 모두 따라가 시트를 모은다:
## 물결·우두머리·정예·부르기 대형·소환·중간 우두머리 등 어디에 걸려 있든 (새 칸이 생겨도 따로 적지 않게). 끊김 12-04.


## st에서 닿는 시트를 모두 미리 읽는다. 읽은 시트 수.
static func stage(st: StageTheme) -> int:
	var sheets := collect(st)
	for s: SpriteSheetSet in sheets:
		s.preload_textures()
	return sheets.size()


## root에서 자료 연결(내보낸 속성·배열·사전)을 따라 닿는 SpriteSheetSet 모두. 그림(Texture)·장면(PackedScene)·스크립트는 들어가지 않는다.
static func collect(root: Resource) -> Array[SpriteSheetSet]:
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
		for p in (v as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY or p["type"] == TYPE_DICTIONARY):
				todo.append((v as Object).get(p["name"]))
	return out
