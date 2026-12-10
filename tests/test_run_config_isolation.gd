extends GdUnitTestSuite
## 판(main)이 물려 받은 RunConfig는 캐시된 공유 자원이다. 무대를 입힐 때(StageApply) 쓰는 stage가 자원에 남아
## 다음 판·다음 시험으로 새지 않는다 (조각 실행에서 test_audio가 앞 스위트가 만든 판 때문에 실패했다).

const DEFAULT_RUN := preload("res://data/runs/default_run.tres")
## 이 시험이 바꾸는 GameSettings 전역(정적 변수)과 나무 멈춤 — 끝나면 모두 되돌린다 (같은 조각의 다음 스위트로 새지 않게, Codex e1fc19a7)
var _saved: Array = []


func before_test() -> void:
	_saved = [GameSettings.settings_path, GameSettings.title_seen, GameSettings.opening_seen, GameSettings.hero_picked,
		GameSettings.tutorial_done, GameSettings.tutorial_enabled, GameSettings.stage_picked, GameSettings.stage_id, get_tree().paused]


func after_test() -> void:
	get_tree().paused = _saved[8]
	GameSettings.settings_path = _saved[0]
	GameSettings.title_seen = _saved[1]
	GameSettings.opening_seen = _saved[2]
	GameSettings.hero_picked = _saved[3]
	GameSettings.tutorial_done = _saved[4]
	GameSettings.tutorial_enabled = _saved[5]
	GameSettings.stage_picked = _saved[6]
	GameSettings.stage_id = _saved[7]


func test_main_does_not_write_the_shared_run_config() -> void:
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.stage_picked = true
	var before: StageTheme = DEFAULT_RUN.stage
	var other: StageTheme = load("res://data/stages/hansan_1592.tres") if before.resource_path.contains("manchuria") else load("res://data/stages/manchuria_395.tres")
	# 앞 스위트가 같은 시험용 설정 파일에 다른 무대를 저장해 두고 간 상황을 일부러 만든다: Main의 TouchController._ready가
	# GameSettings.load_settings()로 그 파일을 읽어 와 메모리 값(stage_id 등)을 덮는다 (관련 묶음 순서에서 가끔 실패하던 원인, 2026-12-01).
	GameSettings.stage_id = StringName(before.resource_path.get_file().get_basename())
	GameSettings.save_settings()
	# 이 시험이 고른 무대를 파일에도 적어, Main이 읽어 와도 같은 값이 되게 한다 (다른 main 시험처럼 정한 뒤 저장).
	GameSettings.stage_id = StringName(other.resource_path.get_file().get_basename())
	GameSettings.save_settings()
	var main: Node = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	var got: StageTheme = main.run_config.stage
	var in_scene: bool = main.stages.has(other)  # 판 장면의 무대 목록에 이 객체가 있나 (캐시에서 새로 읽은 것과 장면이 쥔 것이 갈렸는지)
	assert_object(got).override_failure_message(
		"고른 무대가 다른 객체: stage_id=%s picked=%s hero=%s | got=%s(#%d) other=%s(#%d) before=%s | 장면 목록에 other 있음=%s, 캐시에 other 있음=%s" % [
			GameSettings.stage_id, GameSettings.stage_picked, GameSettings.hero_id,
			got.resource_path if got else "null", got.get_instance_id() if got else 0,
			other.resource_path, other.get_instance_id(), before.resource_path, in_scene, ResourceLoader.has_cached(other.resource_path)]
	).is_same(other)  # 이 판은 고른 무대 (실패하면 위 값으로 앞 스위트가 남긴 상태를 가려낸다)
	assert_object(DEFAULT_RUN.stage).is_same(before)  # 공유 자원은 그대로
	assert_bool(main.run_config != DEFAULT_RUN).is_true()  # 판 몫 사본
	main.queue_free()
