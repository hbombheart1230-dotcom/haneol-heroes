extends GdUnitTestSuite
## v05 전장 연결 (메인 2026-12-04, 난이도 세션 발견): 판 장면의 무대 목록(main.stages)에 2·3장 여덟이 없으면
## 전장 고르기에서 "곧 열립니다"로만 보이고, 고른 전장 id를 RunPick이 목록 밖이라 1장으로 되돌렸다.
## 장면은 트리에 붙이지 않고 만들기만 한다 (_ready·미리 읽기 스레드가 돌지 않게).

const V05 := [&"myeongnyang_1597", &"noryang_1598", &"yodong_402", &"silla_relief_400",
	&"tsushima_1419", &"four_garrisons_1443", &"chochungdo2_garden", &"mukpodo_garden"]
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]

var _saved: Array = []


func before_test() -> void:
	_saved = [GameSettings.stage_picked, GameSettings.stage_id]


func after_test() -> void:
	GameSettings.stage_picked = _saved[0]
	GameSettings.stage_id = _saved[1]


func _main() -> Node:
	return auto_free((load("res://scenes/main.tscn") as PackedScene).instantiate())


func test_every_v05_stage_is_in_the_run_scene() -> void:
	var m := _main()
	for id in V05:
		assert_object(m.stage_by_id(id)).override_failure_message("%s 판 장면 무대 목록에 없음" % id).is_not_null()


func test_picking_a_v05_stage_runs_that_stage() -> void:
	var m := _main()
	for id in V05:
		GameSettings.stage_picked = true
		GameSettings.stage_id = id
		assert_str(String(RunPick.run_stage_id(m))).override_failure_message("%s 골랐는데 다른 전장" % id).is_equal(String(id))


func test_no_campaign_slot_is_coming_soon() -> void:
	var m := _main()
	var progress := CampaignProgress.new(m.stages, {})
	for hid in HEROES:
		var h := load("res://data/heroes/%s.tres" % hid) as HeroData
		for slot in h.campaign.slots:
			assert_object(progress.stage_of(slot.id)).override_failure_message("%s %s 곧 열립니다로 남음" % [hid, slot.id]).is_not_null()
