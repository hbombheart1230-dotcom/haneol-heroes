extends GdUnitTestSuite
## 내보내기 빼기 목록 참조 지킴이 (12-18, 20.12 관문): export_presets.cfg의 exclude_filter에 걸린 파일(낱개·글롭 모두)을
## 내보내기에 남는 .tscn/.tres/.gd/.gdshader가 res:// 경로나 uid://로 부르면 실패한다.
## 계기: '안 쓰는 그림'으로 뺀 assets/vfx/scorch.png를 대장 효과(8bb383b7)가 다시 써서 pck에서
## waki_fx → waegun_commander → hansan_1592 → main이 줄줄이 안 열렸다 (폰에서만 깨짐, 편집기·시험은 멀쩡).
## test_export_excludes는 낱개 png·tres만 보고 lane에 안 들어가 못 잡았다 → 이 시험은 lane마다 같이 돈다 (gdunit.yml).

const PRESETS := "res://export_presets.cfg"
const SRC_EXT := ["tscn", "tres", "gd", "gdshader"]
## 경로를 글자 열쇠로만 적고 불러오지 않는 파일 (test_export_excludes와 같은 예외).
const KEYS_ONLY := ["data/feel/stride_table.tres"]
## 알고 두는 참조 (조건부 load, 지금은 안 불림). 조건이 켜지면 아래 시험이 따로 실패한다.
## live3d_rig: Live3DHeroData.rigid가 비어 있지 않을 때만 tools/bake/rigid_weapon.gd를 load — 지금 rigid를 쓰는 데이터 없음.
const LATENT := ["scripts/art/live3d/live3d_rig.gd -> tools/bake/rigid_weapon.gd"]

var _filters := PackedStringArray()


func before() -> void:
	_filters = filters(FileAccess.get_file_as_string(PRESETS))


## 모든 내보내기 판(Android 시험 APK·Play AAB)의 빼기 항목 합 (순수).
static func filters(presets_text: String) -> PackedStringArray:
	var out := PackedStringArray()
	for line in presets_text.split("\n"):
		if not line.begins_with("exclude_filter="):
			continue
		for item in line.trim_prefix("exclude_filter=").trim_prefix("\"").trim_suffix("\"").split(","):
			var p := item.strip_edges()
			if p != "" and not out.has(p):
				out.append(p)
	return out


## res:// 뺀 경로가 빼기 항목에 걸리나 (Godot 내보내기처럼 글롭, 대소문자 무시).
static func excluded(rel: String, flt: PackedStringArray) -> bool:
	for f in flt:
		if rel.matchn(f):
			return true
	return false


## 글 속 참조: res:// 경로와 uid:// (순수, .gd는 줄 전체가 주석인 줄은 뺀다).
static func refs(body: String, is_script: bool) -> PackedStringArray:
	if is_script:
		var keep := PackedStringArray()
		for line in body.split("\n"):
			if not line.strip_edges().begins_with("#"):
				keep.append(line)
		body = "\n".join(keep)
	var out := PackedStringArray()
	var re := RegEx.create_from_string("(res://[^\"'\\s)\\]},]+|uid://[0-9a-z]+)")
	for m in re.search_all(body):
		var r := m.get_string()
		if not out.has(r):
			out.append(r)
	return out


## 시트가 제 그림을 글자 경로로만 적은 참조인가 (SpriteSheetSet.texture_paths: 그릴 때만 읽는다).
## 3D 몸만 쓰는 적의 시트는 그림만 빼고 담는다 — 정말 안 읽는지는 test_export_3d_sheets가 지킨다.
static func lazy_sheet(body: String, path: String) -> bool:
	return body.contains("res://scripts/art/sprite_sheet_set.gd") and path.ends_with(".png") \
			and not body.contains("[ext_resource type=\"Texture2D\"")


func _walk(dir: String, into: PackedStringArray) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d.begins_with("."):
			continue
		var sub := dir.path_join(d)
		if excluded(sub.trim_prefix("res://") + "/", _filters):  # 폴더째 빠짐 (tests/* 등): 안을 볼 필요 없다
			continue
		_walk(sub, into)
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in SRC_EXT:
			into.append(dir.path_join(f))


func test_kept_files_do_not_reference_excluded_ones() -> void:
	assert_bool(_filters.size() > 10).override_failure_message("빼기 목록을 못 읽음").is_true()
	var sources := PackedStringArray()
	_walk("res://", sources)
	assert_int(sources.size()).is_greater(1000)
	var hits := PackedStringArray()
	for src in sources:
		var rel := src.trim_prefix("res://")
		if excluded(rel, _filters) or rel in KEYS_ONLY:
			continue
		var body := FileAccess.get_file_as_string(src)
		for r in refs(body, src.ends_with(".gd")):
			var path := r
			if r.begins_with("uid://"):
				var id := ResourceUID.text_to_id(r)
				if id == ResourceUID.INVALID_ID or not ResourceUID.has_id(id):
					continue
				path = ResourceUID.get_id_path(id)
			var target := path.trim_prefix("res://")
			var hit := "%s -> %s" % [rel, target]
			if excluded(target, _filters) and (FileAccess.file_exists(path) or ResourceLoader.exists(path)) \
					and not hit in LATENT and not lazy_sheet(body, path):
				hits.append(hit)
	assert_array(hits).override_failure_message(
		"내보내기에서 빠지는 파일을 남는 파일이 부릅니다 (폰에서 장면이 안 열림). export_presets.cfg 빼기 목록에서 지우거나 참조를 바꾸세요:\n%s"
		% "\n".join(hits)).is_empty()


## LATENT 조건 지킴: 실시간 3D 영웅 데이터가 rigid(무기 손뼈 고정)를 켜면 폰에서 tools/ 스크립트를 못 찾는다.
func test_no_live3d_data_uses_rigid() -> void:
	var hits := PackedStringArray()
	var files := PackedStringArray()
	_walk("res://data", files)
	for f in files:
		if f.ends_with(".tres"):
			var body := FileAccess.get_file_as_string(f)
			if body.contains("live3d_hero_data.gd") and RegEx.create_from_string("(?m)^rigid = \\{[^}]").search(body):
				hits.append(f)
	assert_array(hits).override_failure_message(
		"rigid를 켠 실시간 3D 데이터: live3d_rig가 tools/bake/rigid_weapon.gd를 부르는데 내보내기에서 빠진다 — 스크립트를 scripts/로 옮기세요: %s"
		% ", ".join(hits)).is_empty()


## 지킴이가 진짜 잡는지: scorch.png를 다시 빼고 대장 효과 데이터가 부르면 걸린다 (20.12 관문에서 놓친 꼴 그대로).
func test_catches_the_scorch_case() -> void:
	var flt := PackedStringArray(["build/*", "assets/vfx/scorch.png", "assets/sprites/old/*"])
	var body := "[ext_resource type=\"Texture2D\" path=\"res://assets/vfx/scorch.png\" id=\"fresh_mark\"]"
	var r := refs(body, false)
	assert_array(r).contains(["res://assets/vfx/scorch.png"])
	assert_bool(excluded("assets/vfx/scorch.png", flt)).is_true()
	assert_bool(excluded("assets/sprites/old/a/walk.png", flt)).is_true()  # 글롭 항목도
	assert_bool(excluded("assets/vfx/scorch_ring.png", flt)).is_false()
	assert_array(refs("# res://assets/vfx/scorch.png 옛 그림\nvar t := 1", true)).is_empty()  # 주석 줄은 안 셈
	assert_array(refs("const T := preload(\"res://assets/vfx/scorch.png\")", true)).contains(["res://assets/vfx/scorch.png"])
