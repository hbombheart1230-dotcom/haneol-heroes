extends GdUnitTestSuite
## 화면 전체 멈춤은 한 입구로만 (메인 12-18 "누가 불렀는지 기록이 없다"): scripts/ 안의 모든 GameTime.stop·stop_world 부름에
## 출처 tag(&"...")가 있고, Engine.time_scale을 쓰는 곳은 game_time.gd뿐이다.

const ENTRY := "res://scripts/game/game_time.gd"


func test_every_stop_call_has_a_source_tag() -> void:
	var missing: PackedStringArray = []
	var seen := 0
	for path in _scripts("res://scripts"):
		if path == ENTRY:
			continue
		var src := FileAccess.get_file_as_string(path)
		for key in ["GameTime.stop(", "GameTime.stop_world("]:
			var i := src.find(key)
			while i >= 0:
				var call := _call_text(src, i + key.length())
				seen += 1
				if not call.contains("&\"") or call.contains("&\"\""):
					missing.append("%s: %s" % [path.get_file(), call.left(80)])
				i = src.find(key, i + key.length())
	assert_int(seen).is_greater(30)
	assert_array(missing).override_failure_message("tag 없는 멈춤:\n" + "\n".join(missing)).is_empty()


func test_only_game_time_writes_time_scale() -> void:
	var stray: PackedStringArray = []
	var re := RegEx.create_from_string("Engine\\.time_scale\\s*[-+*/]?=(?!=)")
	for path in _scripts("res://scripts"):
		if path == ENTRY:
			continue
		if re.search(FileAccess.get_file_as_string(path)):
			stray.append(path)
	assert_array(stray).is_empty()


## 기록: 맞은 적만 멈춤으로 안 건 멈춤도 출처와 까닭이 남는다.
func test_trace_keeps_tag_and_reason() -> void:
	GameTime.reset_all()
	GameTime.tracing = true
	GameTime.stop(get_tree(), 0.1, 0.05, 0.0, false, 0.0, &"kill")
	GameTime.stop(get_tree(), 0.05, 0.05, 0.0, true, 0.0, &"cutin")
	GameTime.tracing = false
	assert_int(GameTime.trace.size()).is_equal(2)
	assert_str(String(GameTime.trace[0][5])).is_equal("kill")
	assert_str(String(GameTime.trace[0][8])).is_equal("enemy_only")
	assert_float(float(GameTime.trace[0][1])).is_equal(0.0)
	assert_str(String(GameTime.trace[1][5])).is_equal("cutin")
	assert_str(String(GameTime.trace[1][8])).is_equal("")
	GameTime.reset_all()


func _call_text(src: String, from: int) -> String:
	var depth := 1
	var i := from
	while i < src.length() and depth > 0:
		var c := src[i]
		if c == "(":
			depth += 1
		elif c == ")":
			depth -= 1
		i += 1
	return src.substr(from, i - from)


func _scripts(dir: String) -> PackedStringArray:
	var out: PackedStringArray = []
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_scripts(dir.path_join(d)))
	return out
