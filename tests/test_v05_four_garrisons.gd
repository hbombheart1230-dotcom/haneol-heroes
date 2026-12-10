extends GdUnitTestSuite
## 0.5 4군 6진 뼈대 (임시 데이터): 구역 셋, 물결 2+2+2, 우두머리 이름, 지도 파일, 아직 길에 안 이어짐.

const STAGE := preload("res://data/stages/four_garrisons_1443.tres")


func test_three_zones_each_two_waves() -> void:
	assert_int(STAGE.zones.size()).is_equal(3)
	for z in STAGE.zones:
		assert_int(z.waves).is_equal(2)
	assert_int(STAGE.waves.waves.size()).is_equal(6)
	assert_bool(STAGE.zones[2].has_boss_at).is_true()


func test_boss_is_named_and_maps_exist() -> void:
	assert_str(STAGE.boss.display_name).is_equal("건주 추장 · 이만주")  # 실명 (사용자 12-05)
	assert_str(String(STAGE.id)).is_equal("four_garrisons_1443")
	assert_bool(ResourceLoader.exists(STAGE.background_path)).is_true()
	for i in [1, 2]:
		assert_bool(ResourceLoader.exists(STAGE.zones[i].background_path)).is_true()
		assert_int(STAGE.zones[i].walk_area.size()).is_greater(5)
	assert_int(STAGE.walk_area.size()).is_greater(5)


func test_linked_into_the_game() -> void:
	var main: PackedScene = load("res://scenes/main.tscn")
	var state := main.get_state()
	var found := false
	for i in state.get_node_count():
		for p in state.get_node_property_count(i):
			if state.get_node_property_name(i, p) == &"stages":
				for s in state.get_node_property_value(i, p):
					found = found or (s is StageTheme and s.id == &"four_garrisons_1443")
	assert_bool(found).override_failure_message("명량 뼈대가 main 장면의 stages에 이어져 있지 않음 (메인 12-04: 2·3장을 판 장면에 이음)").is_true()


func test_v05_music_is_wired() -> void:
	var song: StageSong = STAGE.song
	assert_object(song).is_not_null()
	for part in [song.intro, song.outro, song.stage_takes[0], song.boss_takes[0]]:  # 곡 전체로 틀기 (1절·우두머리 구간 파일 없음)
		assert_object(part).is_not_null()
	assert_str(song.intro.resource_path).contains("/music/v05/")
	assert_object(STAGE.music).is_equal(song.stage_takes[0])
