class_name BuiltRules
extends RefCounted
## 만든 AAB·APK에서 전체판 규칙(FullUnlockRules)을 꺼내 읽는다 (tools/build/check_built_rules.gd와 시험).
## 묶음 안 자리: …/assets/data/monetization/full_unlock_rules.tres.remap이 …/assets/.godot/exported/…의 .res를 가리킨다.

const TMP := "user://built_rules_check.res"


## 문제 글 목록 (비면 통과): 출시 관문(ReleaseGate) + 저장소 파일과 다른 값.
static func problems(pack: String, want: FullUnlockRules = null) -> PackedStringArray:
	var got := read(pack)
	if got == null:
		return PackedStringArray(["묶음에서 전체판 규칙을 읽지 못함: %s" % pack])
	var out := ReleaseGate.problems(got)
	if want == null:
		want = load(FullUnlock.RULES_PATH) as FullUnlockRules
	for p in want.get_property_list():
		var n: String = p["name"]
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE and int(p["usage"]) & PROPERTY_USAGE_STORAGE and got.get(n) != want.get(n):
			out.append("묶음의 %s = %s, 저장소는 %s (묵은 내보내기 캐시?)" % [n, got.get(n), want.get(n)])
	return out


## 묶음 속 규칙. 못 읽으면 null.
static func read(pack: String) -> FullUnlockRules:
	var z := ZIPReader.new()
	if z.open(pack) != OK:
		return null
	var bytes := _bytes(z)
	z.close()
	if bytes.is_empty():
		return null
	var f := FileAccess.open(TMP, FileAccess.WRITE)
	if f == null:
		return null
	f.store_buffer(bytes)
	f.close()
	var r := ResourceLoader.load(TMP, "", ResourceLoader.CACHE_MODE_IGNORE) as FullUnlockRules
	DirAccess.remove_absolute(TMP)
	return r


static func _bytes(z: ZIPReader) -> PackedByteArray:
	var tail := "assets/" + FullUnlock.RULES_PATH.trim_prefix("res://") + ".remap"
	for name in z.get_files():
		if not name.ends_with(tail):
			continue
		var cfg := ConfigFile.new()
		if cfg.parse(z.read_file(name).get_string_from_utf8()) != OK:
			return PackedByteArray()
		var at := name.trim_suffix(tail) + "assets/" + String(cfg.get_value("remap", "path", "")).trim_prefix("res://")
		return z.read_file(at) if z.file_exists(at) else PackedByteArray()
	return PackedByteArray()
