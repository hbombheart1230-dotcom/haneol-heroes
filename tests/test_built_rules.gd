extends GdUnitTestSuite
## 만든 묶음(AAB) 속 전체판 규칙 확인 (BuiltRules, 12-25): 진짜 AAB와 같은 자리에 넣은 작은 묶음으로 본다.

const PACK := "user://built_rules_test.zip"
const RES := "user://built_rules_test.res"
const INNER := ".godot/exported/133200997/export-7e26-full_unlock_rules.res"


func after_test() -> void:
	for p: String in [PACK, RES]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(p)


func _rules(on: bool) -> FullUnlockRules:
	var r := (load(FullUnlock.RULES_PATH) as FullUnlockRules).duplicate() as FullUnlockRules
	r.enabled = on
	return r


func _put(z: ZIPPacker, name: String, bytes: PackedByteArray) -> void:
	z.start_file(name)
	z.write_file(bytes)
	z.close_file()


func _pack(r: FullUnlockRules, with_res: bool = true) -> void:
	assert_int(ResourceSaver.save(r, RES)).is_equal(OK)
	var z := ZIPPacker.new()
	z.open(PACK)
	var root := "assetPackInstallTime/assets/"
	_put(z, "base/manifest/AndroidManifest.xml", "x".to_utf8_buffer())
	_put(z, root + "data/monetization/full_unlock_rules.tres.remap", ("[remap]\n\npath=\"res://%s\"\n" % INNER).to_utf8_buffer())
	if with_res:
		_put(z, root + INNER, FileAccess.get_file_as_bytes(RES))
	z.close()


func test_release_pack_passes() -> void:
	_pack(_rules(true))
	assert_array(Array(BuiltRules.problems(PACK, _rules(true)))).is_empty()


## 저장소는 켰는데 묶음에는 묵은 값: 두 줄 (관문 + 값이 다름).
func test_stale_pack_is_caught() -> void:
	_pack(_rules(false))
	var probs := BuiltRules.problems(PACK, _rules(true))
	assert_int(probs.size()).is_equal(2)
	assert_str(probs[0]).contains("enabled=false")
	assert_str(probs[1]).contains("묶음의 enabled = false")


func test_other_values_must_match_the_repo_too() -> void:
	var r := _rules(true)
	r.free_slots = {"*": PackedInt32Array([0, 1, 2])}
	_pack(r)
	var probs := BuiltRules.problems(PACK, _rules(true))
	assert_int(probs.size()).is_equal(1)
	assert_str(probs[0]).contains("free_slots")


func test_unreadable_pack_fails() -> void:
	assert_int(BuiltRules.problems("user://no_such.aab").size()).is_equal(1)
	_pack(_rules(true), false)
	assert_int(BuiltRules.problems(PACK).size()).is_equal(1)


func test_both_release_scripts_call_it_after_the_export() -> void:
	for p: String in ["res://tools/build/export_aab.ps1", "res://tools/build/export_aab_official.ps1"]:
		var s := FileAccess.get_file_as_string(p)
		assert_int(s.find("check_built_rules.gd")).override_failure_message(p).is_greater(s.find("--export-release"))
		assert_int(s.find(".godot/exported")).override_failure_message(p).is_between(0, s.find("--export-release"))
