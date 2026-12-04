extends GdUnitTestSuite
## 쓰러짐 → 다시 하기 뒤에도 경지 오름 패에 기술 패가 나온다 (시험판 11 사용자: "죽어서 다시 하기 했는데 기술 패가 안 나오네").
## 장면을 정말 다시 불러오므로 tests/retry_cards_drive.gd를 따로 띄운 Godot에서 돌린다 (sim 줄, 클라우드). 영웅 넷.


func _drive(hero: String, drive := "res://tests/retry_cards_drive.gd", tutorial := false) -> PackedStringArray:
	var out: Array = []
	var args := PackedStringArray(["--headless", "--fixed-fps", "60", "--path", ProjectSettings.globalize_path("res://"), "-s", drive])
	OS.set_environment("HH_RETRY_HERO", hero)
	OS.set_environment("HH_FLOW_TUTORIAL", "1" if tutorial else "0")
	var code := OS.execute(OS.get_executable_path(), args, out, true)
	OS.unset_environment("HH_RETRY_HERO")
	OS.unset_environment("HH_FLOW_TUTORIAL")
	var lines := PackedStringArray()
	for chunk in out:
		for l in String(chunk).split("\n"):
			lines.append(l.strip_edges())
	lines.append("EXIT %d" % code)
	return lines


func _check(hero: String, drive := "res://tests/retry_cards_drive.gd", tutorial := false) -> void:
	var lines := _drive(hero, drive, tutorial)
	var bad: Array[String] = []
	var done := false
	for l in lines:
		if l.begins_with("[retry-") or l.begins_with("STEP"):
			print(hero, " ", l)
		elif l.begins_with("FAIL") or l.contains("SCRIPT ERROR"):
			bad.append(l)
		done = done or l.begins_with("DRIVE DONE")
	assert_array(bad).override_failure_message("\n".join(lines)).is_empty()
	assert_bool(done).override_failure_message("\n".join(lines)).is_true()


## 실제 흐름: 전장 패 눌러 시작 → 저절로 뜨는 패 화면 → 쓰러짐 → 결과 화면 '다시 하기' 단추 → 다시 패 화면 (순신·한산·보통).
func test_flow_yi_sun_sin(timeout := 300000) -> void:
	_check("yi_sun_sin", "res://tests/retry_flow_drive.gd")


## 처음 깐 시험자: 조작 안내 판 도중 쓰러짐 → 다시 하기 → 패 화면.
func test_flow_after_tutorial_death(timeout := 300000) -> void:
	_check("yi_sun_sin", "res://tests/retry_flow_drive.gd", true)


func test_yi_sun_sin(timeout := 300000) -> void:
	_check("yi_sun_sin")


func test_gwanggaeto(timeout := 300000) -> void:
	_check("gwanggaeto")


func test_sejong(timeout := 300000) -> void:
	_check("sejong")


func test_shin_saimdang(timeout := 300000) -> void:
	_check("shin_saimdang")
