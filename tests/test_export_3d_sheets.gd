extends GdUnitTestSuite
## 3D 몸만 쓰는 적의 구운 시트 그림은 내보내기에서 뺀다 (용량 다이어트 2027-01-02, docs/research/apk_size.md).
## 시트 .tres(동작 길이·맞닿는 칸·무기 끝)는 그대로 담고 그림(png)만 뺀다. 원본은 저장소에 남는다.
## 여기서 지키는 것: 그림이 빠진 시트를 쓰는 적은 모두 몸도 쓰러짐도 3D(EnemySprite3D.sheetless)이고, 실제로 나와서 죽을 때까지 그림을 읽지 않는다.
## 실패하면: 그 시트를 export_presets.cfg의 exclude_filter에서 지운다 (2D 적이 같은 시트를 쓰기 시작했거나 쓰러지는 3D 동작이 빠졌다).

const Refs := preload("res://tests/test_export_exclude_refs.gd")
const ENEMY := preload("res://scenes/enemy.tscn")
const MIN_SHEETS := 25
## 게임이 미리 읽기를 시작하는 자료 (전장·대형·부르기·연습·한 판 방식). 여기서 연결을 따라 끝까지 간다.
const ROOTS := ["stages", "formations", "summon", "tutorial", "modes", "campaigns", "runs"]

var _filters := PackedStringArray()
var _list: Array[EnemyData] = []


func before() -> void:
	_filters = Refs.filters(FileAccess.get_file_as_string(Refs.PRESETS))
	_list = _enemies()


func after() -> void:
	_list.clear()


func _tres(dir: String, into: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".tres") and not Refs.excluded((dir.path_join(f)).trim_prefix("res://"), _filters):
			into.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_tres(dir.path_join(d), into)


## 그림이 하나라도 내보내기에서 빠지는 시트인가.
func _bare(s: SpriteSheetSet) -> bool:
	return s != null and Array(s.texture_paths).any(func(p: String) -> bool: return Refs.excluded(p.trim_prefix("res://"), _filters))


func _enemies() -> Array[EnemyData]:
	var files := PackedStringArray()
	_tres("res://data", files)
	var out: Array[EnemyData] = []
	for f in files:
		if FileAccess.get_file_as_string(f).contains("enemy_data.gd"):
			var d := load(f) as EnemyData
			if d and _bare(d.sprite_sheet):
				out.append(d)
	return out


func test_only_3d_bodies_use_sheets_without_pictures() -> void:
	var sheets := {}
	var bad := PackedStringArray()
	for d in _list:
		sheets[d.sprite_sheet.resource_path] = true
		if not EnemySprite3D.sheetless(d):
			bad.append("%s -> %s" % [d.resource_path, d.sprite_sheet.resource_path])
	assert_int(sheets.size()).is_greater_equal(MIN_SHEETS)
	assert_array(bad).override_failure_message("그림이 빠진 시트를 2D로 그리는 적: %s" % ", ".join(bad)).is_empty()


## 전장·부르기·연습 등 어떤 자료에서 닿든, 게임이 미리 읽는 시트에는 그림이 다 있다 (SheetPreload와 같은 길).
func test_nothing_preloads_a_sheet_without_pictures() -> void:
	var files := PackedStringArray()
	for d: String in ROOTS:
		assert_bool(DirAccess.dir_exists_absolute("res://data/" + d)).override_failure_message(d).is_true()
		_tres("res://data/" + d, files)
	var bad := PackedStringArray()
	for f in files:
		var r := load(f)
		if r == null:
			continue
		for s in SheetPreload.collect(r, true):
			if _bare(s):
				bad.append("%s -> %s" % [f, s.resource_path])
	assert_array(bad).override_failure_message("그림이 빠진 시트를 미리 읽음: %s" % ", ".join(bad)).is_empty()


## 걷기 재생 배율이 칸 크기를 물을 때 그림을 읽지 않게: 시트에 칸 크기가 적혀 있다 (SpriteSheetSet.cell_size).
func test_sheets_without_pictures_know_their_cell_size() -> void:
	for d in _list:
		var s := d.sprite_sheet
		assert_int(s.cell_sizes.size()).override_failure_message(s.resource_path).is_equal(s.anim_names.size())


## 실제로 나와서 움직이고 쓰러질 때까지 그림을 한 장도 읽지 않는다.
func test_3d_bodies_live_and_die_without_the_pictures() -> void:
	var seen := {}
	for d in _list:
		if seen.has(d.id):
			continue
		seen[d.id] = true
		var sheet := d.sprite_sheet
		sheet.release()
		var e: Enemy = ENEMY.instantiate()
		e.data = d
		add_child(e)
		await get_tree().physics_frame
		assert_object(EnemySprite3D.rig_of(e)).override_failure_message("%s: 3D 몸이 안 붙음" % d.id).is_not_null()
		for anim in sheet.anim_names:
			EnemySprite3D.sync(e, anim, Vector2.LEFT, false)
			EnemyMotion.run_rate(e, 80.0)
		assert_bool(EnemyDeathPose.begin(e)).override_failure_message("%s: 쓰러지는 3D 동작이 없음 → 날아가는 시체가 구운 그림을 읽는다" % d.id).is_true()
		await get_tree().process_frame
		for i in sheet.texture_count():
			assert_bool(sheet.is_loaded(i)).override_failure_message("%s: %s 그림을 읽음" % [d.id, sheet.texture_paths[i]]).is_false()
		e.free()
