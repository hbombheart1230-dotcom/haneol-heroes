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


func test_vanish_and_appear_have_bursts() -> void:
	assert_object((load("res://data/enemies/yodong_sapper.tres") as EnemyData).attack.smoke_vfx).is_not_null()
	var ninja := load("res://data/enemies/myeong_dark_ninja.tres") as EnemyData
	var step: EnemyAttackData = null
	for a in [ninja.attack] + ninja.patterns:
		if a and a.leap:
			step = a
	if step == null and ninja.attack:
		step = ninja.attack
	assert_object(step.smoke_vfx).is_not_null()
	assert_object((load("res://data/enemies/noryang_assassin.tres") as EnemyData).clones.puff).is_not_null()
	assert_object((load("res://data/enemies/noryang_dark_ninja.tres") as EnemyData).dash_copy.burst_vfx).is_not_null()
