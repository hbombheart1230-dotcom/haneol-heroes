extends GdUnitTestSuite
## 판정용 화면 (CameraView, 메인 12-08): 화면 흔들림(Camera2D.offset)을 뺀 중심·영역, 판정 파일은 흔들린 화면을 안 읽는다.
## 같은 씨앗 = 같은 판: 게임 시각을 바꾸는 처치 멈춤 간격도 실제 시각 대신 GameTime (자동 조작 [vs-trace] f550에서 갈림).

## 판정에 쓰는 파일: 흔들린 화면(get_screen_center_position·canvas transform)을 직접 읽으면 안 된다 (CameraView만).
const JUDGES := [
	"res://scripts/combat/spawn_entry.gd",
	"res://scripts/combat/pocket_guard.gd",
	"res://scripts/heroes/sejong/constellation_skill.gd",
	"res://scripts/world/stage_hazards.gd",
	"res://scripts/fx/screen_cull.gd",
	"res://scripts/combat/offscreen_catchup.gd",
]


func _cam() -> Camera2D:
	var cam := Camera2D.new()
	cam.position_smoothing_enabled = false
	cam.position = Vector2(140, -60)
	add_child(cam)
	cam.make_current()
	return cam


func test_center_ignores_shake_offset() -> void:
	var cam := _cam()
	cam.force_update_scroll()
	await get_tree().process_frame
	var c0 := cam.get_screen_center_position()
	cam.offset = Vector2(30, -20)  # Feedback의 흔들림·튕김
	cam.force_update_scroll()
	await get_tree().process_frame
	assert_vector(cam.get_screen_center_position()).is_equal_approx(c0 + cam.offset, Vector2.ONE * 0.01)  # 엔진: 흔들린 중심
	assert_vector(CameraView.center(cam)).is_equal_approx(c0, Vector2.ONE * 0.01)
	var r := CameraView.rect(get_viewport())
	assert_vector(r.get_center()).is_equal_approx(c0, Vector2.ONE * 0.01)
	assert_vector(r.size).is_equal_approx(get_viewport().get_visible_rect().size / cam.zoom, Vector2.ONE * 0.01)
	cam.queue_free()


func test_rect_matches_canvas_view_without_shake() -> void:
	var cam := _cam()
	cam.zoom = Vector2(1.25, 1.25)
	cam.force_update_scroll()
	await get_tree().process_frame
	var vp := get_viewport()
	var canvas := vp.get_canvas_transform().affine_inverse() * vp.get_visible_rect()
	var r := CameraView.rect(vp)
	assert_vector(r.position).is_equal_approx(canvas.position, Vector2.ONE * 0.05)
	assert_vector(r.size).is_equal_approx(canvas.size, Vector2.ONE * 0.05)
	cam.queue_free()


func test_judges_do_not_read_shaken_view() -> void:
	var bad: Array[String] = []
	for path: String in JUDGES:
		var src := FileAccess.get_file_as_string(path)
		assert_bool(src.is_empty()).override_failure_message("못 읽음 " + path).is_false()
		for ln in src.split("\n"):
			var t := ln.strip_edges()
			if not t.begins_with("#") and ("get_screen_center_position" in t or "get_canvas_transform" in t):
				bad.append("%s: %s" % [path, t])
	assert_array(bad).override_failure_message("흔들린 화면으로 판정: %s" % str(bad)).is_empty()


func test_kill_freeze_gap_uses_game_clock() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/fx/feedback_kill.gd")
	assert_bool("GameTime.now_ms()" in src).is_true()
	for ln in src.split("\n"):
		if not ln.strip_edges().begins_with("#"):
			assert_bool("Time.get_ticks" in ln).override_failure_message("처치 멈춤이 실제 시각: " + ln).is_false()
