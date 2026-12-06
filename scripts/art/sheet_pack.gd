class_name SheetPack
extends RefCounted
## 빽빽하게 담은 시트(tools/art/pack_sheets.gd)의 여유 계산: 적 테두리 셰이더(enemy_rim)가 그림 밖으로 그리고 읽는 거리.
## 테두리(rim_width) + 정예 변종 테두리 더함 + 우두머리 먹 테두리(BossInk, 적 자료 override가 마지막)를 지나, 번짐은 그 두 배까지 읽는다 (번짐 0이면 한 배). 끊김 12-04.


## 적 d의 테두리 셰이더가 그림 가장자리에서 닿는 거리 (텍스처 px, 올림 + 여유).
static func reach(d: EnemyData, affix_add: float) -> int:
	var o := BossInk.data().outline(BossInk.tier(d))
	var px := d.ink_px_override if d.ink_px_override >= 0.0 else o.x  # 적 자료가 정한 먹 테두리가 마지막 (EnemyLook._override)
	var alpha := d.ink_alpha_override if d.ink_alpha_override >= 0.0 else o.y
	var ink := px if px > 0.0 and alpha > 0.0 else 0.0
	var c := BossInk.data().contrast(BossInk.tier(d))  # 우두머리·중간 우두머리 대비색이 테두리를 넓힌다 (BossInk.apply_contrast, 검토 6b14c98c)
	var wide := float(c.get("width_add", 0.0)) if not c.is_empty() else 0.0
	var far := 1.0 if d.halo_override == 0.0 else 2.0  # 바깥 번짐(두 배 거리)을 끈 적은 테두리 거리까지만 읽는다
	return ceili(far * (d.rim_width + affix_add + ink + wide)) + 3  # +3: 끝 칸 + 줄여 그릴 때 엔진이 조각 안쪽 반 칸으로 UV를 묶는 몫 (번짐이 조각 끝에 닿지 않게)


## 시트 경로 → 그 시트를 쓰는 적들 중 가장 먼 닿는 거리 (영웅 시트·쓰는 적이 없는 시트는 없음).
static func reach_by_sheet() -> Dictionary:
	var add := max_affix_add()
	var out := {}
	for d: EnemyData in all_enemies():
		if d.sprite_sheet == null or d.sprite_sheet.resource_path == "":
			continue
		var p := d.sprite_sheet.resource_path
		out[p] = maxi(int(out.get(p, 0)), reach(d, add))
	return out


## data/ 아래 모든 EnemyData (전장 사본 포함).
static func all_enemies() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for p in _files("res://data", ".tres"):
		if FileAccess.get_file_as_string(p).contains('script_class="EnemyData"'):
			var d := load(p) as EnemyData
			if d:
				out.append(d)
	return out


## 정예 변종 테두리 더함 중 가장 큰 것.
static func max_affix_add() -> float:
	var m := 0.0
	for p in _files("res://data", ".tres"):
		if FileAccess.get_file_as_string(p).contains('script_class="EliteAffixData"'):
			var a := load(p) as EliteAffixData
			if a:
				m = maxf(m, a.rim_width_add)
	return m


## assets/sprites 아래 SpriteSheetSet .tres.
static func sheet_files() -> Array:
	return _files("res://assets/sprites", ".tres").filter(func(p: String) -> bool:
		return FileAccess.get_file_as_string(p).contains('script_class="SpriteSheetSet"'))


static func _files(dir: String, ext: String) -> Array:
	var out: Array = []
	var todo := [dir]
	while not todo.is_empty():
		var d: String = todo.pop_back()
		for f in DirAccess.get_files_at(d):
			if f.ends_with(ext):
				out.append(d.path_join(f))
		for sub in DirAccess.get_directories_at(d):
			todo.append(d.path_join(sub))
	return out
