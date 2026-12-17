extends GdUnitTestSuite
## uid 글 지킴이 (12-17): 세션이 손으로 지어 넣은 uid가 63비트를 넘으면 Godot은 잘라 읽고
## 가져올 때마다 다른 글(같은 id)로 다시 써서 .import가 계속 바뀌었다 (아군 부르기 그림 등 288개).
## 모든 uid://글은 Godot 자신의 text_to_id → id_to_text 를 거쳐도 그대로여야 하고,
## 한 id를 두 파일이 정의하면 안 되며, ext_resource uid는 그 경로 파일의 uid와 같아야 한다.

const SKIP := ["res://addons", "res://.godot", "res://build", "res://.claude"]
const EXTS := ["uid", "import", "tres", "tscn"]

var _uid_re := RegEx.create_from_string("uid://[a-z0-9]+")


func _collect(dir: String, into: PackedStringArray) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in EXTS:
			into.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		var sub := dir.path_join(d)
		if d.begins_with(".") or sub in SKIP:
			continue
		_collect(sub, into)


func _files() -> PackedStringArray:
	var files := PackedStringArray()
	_collect("res://", files)
	return files


## 그 파일이 스스로 정하는 uid (.uid / .import 의 uid= / .tres·.tscn 머리줄). 없으면 "".
static func own_uid(path: String, text: String) -> String:
	var ext := path.get_extension()
	if ext == "uid":
		return text.strip_edges()
	var re := RegEx.create_from_string("(?m)^uid=\"(uid://[a-z0-9]+)\"") if ext == "import" \
		else RegEx.create_from_string("^\\[gd_(?:resource|scene)[^\\]\\n]*uid=\"(uid://[a-z0-9]+)\"")
	var m := re.search(text)
	return m.get_string(1) if m else ""


static func canonical(t: String) -> String:
	return ResourceUID.id_to_text(ResourceUID.text_to_id(t))


func test_canonical_rejects_oversized_text() -> void:
	# 손으로 지은 13자 글: Godot은 잘라 읽어 다른 글로 돌려준다 (실제 있었던 값).
	assert_str(canonical("uid://464qpcqkdd1qm")).is_equal("uid://c5ankxbsexwga")
	assert_str(canonical("uid://c5ankxbsexwga")).is_equal("uid://c5ankxbsexwga")


func test_every_uid_text_is_what_godot_writes() -> void:
	var files := _files()
	assert_int(files.size()).is_greater(1000)
	var bad := PackedStringArray()
	for p in files:
		for m in _uid_re.search_all(FileAccess.get_file_as_string(p)):
			var t := m.get_string()
			if canonical(t) != t:
				bad.append("%s: %s → %s" % [p, t, canonical(t)])
	assert_array(Array(bad)).override_failure_message(
		"Godot이 다시 쓰는 uid (손으로 짓지 말고 Godot이 만들게): " + ", ".join(bad.slice(0, 20))).is_empty()


func test_no_two_files_define_the_same_uid() -> void:
	var seen := {}
	var bad := PackedStringArray()
	for p in _files():
		var u := own_uid(p, FileAccess.get_file_as_string(p))
		if u.is_empty():
			continue
		var id := ResourceUID.text_to_id(u)
		if seen.has(id):
			bad.append("%s = %s (%s)" % [p, seen[id], u])
		seen[id] = p
	assert_array(Array(bad)).override_failure_message("같은 uid를 두 파일이: " + ", ".join(bad)).is_empty()


func test_ext_resource_uids_match_their_files() -> void:
	var ext_re := RegEx.create_from_string("\\[ext_resource[^\\]\\n]*\\]")
	var u_re := RegEx.create_from_string("uid=\"(uid://[a-z0-9]+)\"")
	var p_re := RegEx.create_from_string("path=\"(res://[^\"]+)\"")
	var bad := PackedStringArray()
	for p in _files():
		if p.get_extension() not in ["tres", "tscn"]:
			continue
		for m in ext_re.search_all(FileAccess.get_file_as_string(p)):
			var um := u_re.search(m.get_string())
			var pm := p_re.search(m.get_string())
			if um == null or pm == null:
				continue
			var target := pm.get_string(1)
			var def := ""
			for side in [target + ".import", target + ".uid", target]:
				if FileAccess.file_exists(side):
					def = own_uid(side, FileAccess.get_file_as_string(side))
					if not def.is_empty():
						break
			if not def.is_empty() and def != um.get_string(1):
				bad.append("%s → %s: %s ≠ %s" % [p, target, um.get_string(1), def])
	assert_array(Array(bad)).override_failure_message("가리키는 uid가 대상과 다름: " + ", ".join(bad)).is_empty()
