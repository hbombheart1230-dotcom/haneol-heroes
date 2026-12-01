extends GdUnitTestSuite
## 쓰러짐 → 다시 하기 뒤에도 경지 오름 패에 기술 패가 나온다 (시험판 11 사용자: "죽어서 다시 하기 했는데 기술 패가 안 나오네").
## 장면을 정말 다시 불러오므로 tests/retry_cards_drive.gd를 따로 띄운 Godot에서 돌린다 (sim 줄, 클라우드). 영웅 넷.


func _drive(hero: String) -> PackedStringArray:
	var out: Array = []
	var args := PackedStringArray(["--headless", "--path", ProjectSettings.globalize_path("res://"), "-s", "res://tests/retry_cards_drive.gd"])
	OS.set_environment("HH_RETRY_HERO", hero)
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	OS.unset_environment("HH_RETRY_HERO")
	var lines := PackedStringArray()
	for chunk in out:
		for l in String(chunk).split("\n"):
			lines.append(l.strip_edges())
	lines.append("EXIT %d" % code)
	return lines


func _check(hero: String) -> void:
	var lines := _drive(hero)
	var bad: Array[String] = []
	var done := false
	for l in lines:
		if l.begins_with("[retry-cards]"):
			print(hero, " ", l)
		elif l.begins_with("FAIL") or l.contains("SCRIPT ERROR"):
			bad.append(l)
		done = done or l.begins_with("DRIVE DONE")
	assert_array(bad).override_failure_message("\n".join(lines)).is_empty()
	assert_bool(done).override_failure_message("\n".join(lines)).is_true()


func test_yi_sun_sin(timeout := 300000) -> void:
	_check("yi_sun_sin")


func test_gwanggaeto(timeout := 300000) -> void:
	_check("gwanggaeto")


func test_sejong(timeout := 300000) -> void:
	_check("sejong")


func test_shin_saimdang(timeout := 300000) -> void:
	_check("shin_saimdang")
