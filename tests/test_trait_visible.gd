extends GdUnitTestSuite
## 재주 적 자주·잘 보이게 (12-09 사용자): 물결마다 하나 이상 (첫 무리에도), 처음 만남 안내, 사라짐·나타남 먹/흙 터짐.

const PLAN := {
	"myeongnyang_1597": ["myeong_dark_ninja", "myeong_skull_ninja"],
	"noryang_1598": ["noryang_assassin", "noryang_dark_ninja"],
	"yodong_402": ["yodong_sapper"],
	"silla_relief_400": ["silla_wae_jumper"],
	"tsushima_1419": ["tsushima_wako", "tsushima_wako_a"],
}
const TIPPED := ["myeong_dark_ninja", "myeong_skull_ninja", "noryang_assassin", "noryang_dark_ninja", "yodong_sapper",
	"yodong_spear", "silla_wae_jumper", "tsushima_wako", "tsushima_wako_a"]


func _file(e: EnemyData) -> String:
	return e.resource_path.get_file().get_basename()


func test_every_wave_has_each_trait_and_the_first_group_too() -> void:
	for stage: String in PLAN:
		var th := load("res://data/stages/%s.tres" % stage) as StageTheme
		for wi in th.waves.waves.size():
			var w: WaveData = th.waves.waves[wi]
			var names: Array[String] = []
			for e in w.enemies:
				names.append(_file(e))
			var first := names.slice(0, w.first_count)
			for t: String in PLAN[stage]:
				var msg := "%s 물결 %d %s" % [stage, wi + 1, t]
				assert_bool(names.has(t)).override_failure_message(msg).is_true()
				assert_bool(first.has(t)).override_failure_message(msg + " (첫 무리)").is_true()


func test_meet_tips_exist_once_each() -> void:
	var tl := TipList.get_default()
	for id: String in TIPPED:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		assert_str(String(e.meet_tip)).override_failure_message(id).is_equal("meet_" + id)
		var n := 0
		for t: TipData in tl.tips:
			if t.event == e.meet_tip:
				n += 1
				assert_bool(t.text.contains("\n")).is_true()  # 이름 + 한 줄
		assert_int(n).override_failure_message(id).is_equal(1)


func test_each_trait_has_its_own_mark_not_dust() -> void:  # 12-09 Codex: 재주마다 모양 하나 (그림자 = 검은 잔상, 땅굴 = 금, 분신 = 먹 사본)
	var sapper := (load("res://data/enemies/yodong_sapper.tres") as EnemyData).attack
	assert_int(sapper.leap_style).is_equal(EnemyAttackData.LeapStyle.BURROW)
	assert_object(sapper.smoke_vfx).is_null()  # 흙먼지 없이 금만
	var step := (load("res://data/enemies/myeong_dark_ninja.tres") as EnemyData).attack
	assert_float(step.leap_behind_px).is_greater(0.0)
	assert_object(step.smoke_vfx).is_null()  # 연기 없이 검은 잔상만
	assert_object((load("res://data/enemies/noryang_assassin.tres") as EnemyData).clones.puff).is_null()
	var parent: Node2D = auto_free(Node2D.new())
	add_child(parent)
	var c := CrackMark.spawn(parent, Vector2(10, 20))
	assert_object(c).is_not_null()
	assert_vector(c.global_position).is_equal(Vector2(10, 20))
	c._process(c.life + 0.01)
	assert_bool(c.is_queued_for_deletion()).is_true()
