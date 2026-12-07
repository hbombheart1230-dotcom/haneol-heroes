extends GdUnitTestSuite
## 내보내기 제외 목록 지킴이 (docs/research/apk_size.md).
## export_presets.cfg 의 exclude_filter 에 낱개 파일로 적은 그림은 APK 에 안 들어간다.
## 누가 그 그림을 다시 쓰기 시작하면 폰에서만 그림이 비므로, 게임 코드·데이터가 참조하지 않는지 여기서 확인한다.

const PRESETS := "res://export_presets.cfg"
const SCAN_DIRS := ["res://scripts", "res://scenes", "res://data", "res://assets", "res://shaders"]
const SCAN_EXT := ["gd", "tres", "tscn", "gdshader"]


func _excluded_files() -> PackedStringArray:
	var out := PackedStringArray()
	var text := FileAccess.get_file_as_string(PRESETS)
	for line in text.split("\n"):
		if not line.begins_with("exclude_filter="):
			continue
		for item in line.trim_prefix("exclude_filter=").trim_prefix("\"").trim_suffix("\"").split(","):
			var p := item.strip_edges()
			if p != "" and not p.contains("*") and p.get_extension() == "png" and not out.has(p):
				out.append(p)
	return out


func _collect(dir: String, into: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in SCAN_EXT:
			into.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_collect(dir.path_join(d), into)


func test_presets_list_the_unused_images() -> void:
	var files := _excluded_files()
	assert_bool(files.has("assets/props/hansan/wreck_banner.png")).is_true()
	assert_bool(files.has("assets/vfx/sea_dragon.png")).is_true()
	# build/ (미리보기 그림·백업 시트)는 gitignore 지만 Godot 은 가져오므로 내보내기에서 빼야 한다
	assert_str(FileAccess.get_file_as_string(PRESETS)).contains("exclude_filter=\"build/*, ")


func test_excluded_images_are_not_referenced_by_the_game() -> void:
	var excluded := _excluded_files()
	var uids := {}
	for p in excluded:
		var id := ResourceLoader.get_resource_uid("res://" + p)
		if id != ResourceUID.INVALID_ID:
			uids[p] = ResourceUID.id_to_text(id)
	var sources := PackedStringArray()
	for d in SCAN_DIRS:
		_collect(d, sources)
	var hits := PackedStringArray()
	for src in sources:
		var body := FileAccess.get_file_as_string(src)
		for p in excluded:
			if body.contains("res://" + p) or (uids.has(p) and body.contains(uids[p])):
				hits.append("%s -> %s" % [src, p])
	assert_array(hits).override_failure_message(
		"내보내기에서 빠진 그림을 게임이 씁니다. export_presets.cfg 제외 목록에서 지우세요: %s" % ", ".join(hits)
	).is_empty()


## docs/ (연구 그림 docs/research/img 등)는 게임이 안 쓴다 — 시험판 12 APK에 1.2MB가 들어가 있었다 (2026-12-02, 사용자 OK: 손해 없는 크기 줄이기).
func test_docs_are_excluded_and_unused() -> void:
	var text := FileAccess.get_file_as_string(PRESETS)
	var n := 0
	for line in text.split("\n"):
		if line.begins_with("exclude_filter="):
			n += 1
			assert_str(line).contains("docs/*")
	assert_int(n).is_equal(2)  # Android 시험 APK·Play AAB 둘 다
	var refs := PackedStringArray()  # docs 아래 가져온 것의 경로·uid
	_collect_docs("res://docs", refs)
	var sources := PackedStringArray()
	for d in SCAN_DIRS:
		_collect(d, sources)
	var hits := PackedStringArray()
	for src in sources:
		var body := FileAccess.get_file_as_string(src)
		if body.contains("res://docs/"):
			hits.append(src)
			continue
		for r in refs:
			if body.contains(r):
				hits.append("%s -> %s" % [src, r])
	assert_array(hits).override_failure_message("게임이 docs/ 아래 것을 씁니다 (내보내기에서 빠짐): %s" % ", ".join(hits)).is_empty()


## 공통곡 4판(assets/audio/music/common/)은 아직 어디에도 안 붙어 내보내기에서 뺐다 (2026-12-05). 붙이면 제외 목록에서 지운다.
func test_common_songs_are_excluded_and_unused() -> void:
	var n := 0
	for line in FileAccess.get_file_as_string(PRESETS).split("\n"):
		if line.begins_with("exclude_filter="):
			n += 1
			assert_str(line).contains("assets/audio/music/common/*")
	assert_int(n).is_equal(2)
	var sources := PackedStringArray()
	for d in SCAN_DIRS:
		_collect(d, sources)
	var hits := PackedStringArray()
	for src in sources:
		var body := FileAccess.get_file_as_string(src)
		if body.contains("audio/music/common") or body.contains("common_field_") or body.contains("common_boss_"):
			hits.append(src)
	assert_array(hits).override_failure_message("게임이 공통곡을 씁니다 (내보내기에서 빠짐): %s" % ", ".join(hits)).is_empty()


## 안 쓰는 방패 왜병 69 시트 (방패병은 56판만 씀, 12-07 크기 조사 0.9MB): 폴더째 내보내기에서 뺀다. 시트 파일은 굽기 도구·시험용으로 둔다.
func test_unused_shield_wa_69_sheet_is_excluded_and_unused() -> void:
	var text := FileAccess.get_file_as_string(PRESETS)
	var n := 0
	for line in text.split("
"):
		if line.begins_with("exclude_filter="):
			n += 1
			assert_str(line).contains("assets/sprites/shield_wa_69/*")
	assert_int(n).is_equal(2)
	var sources := PackedStringArray()
	for d in SCAN_DIRS:
		_collect(d, sources)
	var hits := PackedStringArray()
	for src in sources:
		if src.begins_with("res://assets/sprites/shield_wa_69/"):
			continue
		if FileAccess.get_file_as_string(src).contains("sprites/shield_wa_69/"):
			hits.append(src)
	assert_array(hits).override_failure_message("게임이 shield_wa_69 시트를 씁니다 (내보내기에서 빠짐): %s" % ", ".join(hits)).is_empty()

func _collect_docs(dir: String, into: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		var id := ResourceLoader.get_resource_uid(dir.path_join(f))
		if id != ResourceUID.INVALID_ID:
			into.append(ResourceUID.id_to_text(id))
	for d in DirAccess.get_directories_at(dir):
		_collect_docs(dir.path_join(d), into)
