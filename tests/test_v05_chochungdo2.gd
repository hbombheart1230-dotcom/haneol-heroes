extends GdUnitTestSuite
## 0.5 초충도 다른 폭 뼈대 (임시 데이터): 구역 셋, 물결 2+2+2, 우두머리 이름, 지도 파일, 아직 길에 안 이어짐.

const STAGE := preload("res://data/stages/chochungdo2_garden.tres")


func test_three_zones_each_two_waves() -> void:
	assert_int(STAGE.zones.size()).is_equal(3)
	for z in STAGE.zones:
		assert_int(z.waves).is_equal(2)
	assert_int(STAGE.waves.waves.size()).is_equal(6)
	assert_bool(STAGE.zones[2].has_boss_at).is_true()


func test_boss_is_named_and_maps_exist() -> void:
	assert_str(STAGE.boss.display_name).is_equal("당랑 대왕 · 죽림공")
	assert_str(String(STAGE.id)).is_equal("chochungdo2_garden")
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
					found = found or (s is StageTheme and s.id == &"chochungdo2_garden")
	assert_bool(found).override_failure_message("명량 뼈대가 main 장면의 stages에 이어져 있지 않음 (메인 12-04: 2·3장을 판 장면에 이음)").is_true()


func test_v05_music_is_wired() -> void:
	var song: StageSong = STAGE.song
	assert_object(song).is_not_null()
	# 2장 새 곡 (12-07): 평소·우두머리 모두 A판 하나만 반복 (사용자 12-07: B판 뺌). 전주·후주 구간 없음
	assert_int(song.stage_takes.size()).is_equal(1)
	assert_int(song.boss_takes.size()).is_equal(1)
	assert_str(song.stage_takes[0].resource_path).ends_with("/music/full/chochungdo2_a.ogg")
	assert_str(song.boss_takes[0].resource_path).ends_with("/music/full/chochungdo2_boss_a.ogg")
	assert_object(STAGE.music).is_equal(song.stage_takes[0])
