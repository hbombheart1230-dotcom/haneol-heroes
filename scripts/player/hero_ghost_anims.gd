class_name HeroGhostAnims
extends RefCounted
## 영웅 잔상이 쓰는 구운 동작 모으기 (판 시작 예열용, 끊김 12-11): 내닫기 잔상 동작 + 영웅 자료에서 닿는
## 잔상 남기는 순간이동 몸 동작(BodyMotionData.blink_ghost)의 동작들. 순수 계산 — 읽기는 DashLookFx.warm이 한다.


## 잔상이 쓸 구운 동작 이름 (시트에 있는 것만, 겹침 없이). 순수 계산.
static func anims(h: HeroData) -> PackedStringArray:
	var out := PackedStringArray()
	var sheet := h.sprite_sheet if h else null
	if sheet == null:
		return out
	if h.dash_look:
		out.append(DashLookFx._anim(sheet, h.dash_look))
	for m in motions(h):
		for a: StringName in m.anims + ([m.pull_sheet] as Array[StringName]):
			if sheet.has_anim(String(a)) and not out.has(String(a)):
				out.append(String(a))
	return out


## h에서 자료 연결을 따라 닿는 잔상 남기는 순간이동 몸 동작 (그림·장면·스크립트·시트로는 내려가지 않는다).
static func motions(h: HeroData) -> Array[BodyMotionData]:
	var out: Array[BodyMotionData] = []
	var seen := {}
	var todo: Array = [h]
	while not todo.is_empty():
		var v: Variant = todo.pop_back()
		if v is Array:
			todo.append_array(v)
			continue
		if v is Dictionary:
			todo.append_array((v as Dictionary).values())
			continue
		if not (v is Resource) or v is Texture or v is PackedScene or v is Script or v is SpriteSheetSet or v is AudioStream or v is Mesh:
			continue
		var id := (v as Object).get_instance_id()
		if seen.has(id):
			continue
		seen[id] = true
		if v is BodyMotionData:
			var m := v as BodyMotionData
			if m.kind == BodyMotionData.Kind.BLINK and m.blink_ghost and not out.has(m):
				out.append(m)
			continue
		for p in (v as Object).get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE and (p["type"] == TYPE_OBJECT or p["type"] == TYPE_ARRAY or p["type"] == TYPE_DICTIONARY):
				todo.append((v as Object).get(p["name"]))
	return out
