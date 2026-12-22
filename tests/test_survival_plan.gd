extends GdUnitTestSuite
## 끝없는 싸움 진행표 (12-22): 칸마다 상한 비율·가중치·숨 고르기·똑똑함, 2분마다 새 상황 셋, 6분 뒤 되풀이. 영웅 넷 표.

const FIELD := "res://data/stages/survival_field.tres"
const HEROES := [&"yi_sun_sin", &"gwanggaeto", &"sejong", &"shin_saimdang"]


func _plan() -> SurvivalPlan:
	return (load(FIELD) as StageTheme).survival.plan_for(&"yi_sun_sin")


func test_every_hero_has_its_own_plan() -> void:
	var d := (load(FIELD) as StageTheme).survival
	for h in HEROES:
		var p := d.plan_for(h)
		assert_object(p).override_failure_message(str(h)).is_not_null()
		assert_str(String(p.hero_id)).is_equal(String(h))
		assert_int(p.spawn_table.size()).is_equal(3)
		assert_object(p.formation).is_not_null()
		for s in p.steps:
			assert_bool(s.weights.is_empty() or s.weights.size() == p.spawn_table.size()).is_true()


func test_cap_follows_one_value() -> void:
	var r := SurvivalDirector.new(_plan())
	assert_int(r.cap_at(0.0, 28)).is_equal(13)  # 0.43
	assert_int(r.cap_at(400.0, 28)).is_equal(28)
	assert_int(r.cap_at(400.0, 20)).is_equal(20)  # 재기 뒤 cap만 바꾸면 끝 상한이 따라감


func test_events_every_two_minutes_then_repeat() -> void:
	var r := SurvivalDirector.new(_plan())
	var acts: Array[int] = []
	var t := 0.0
	while t < 450.0:
		acts.append_array(r.due(t))
		t += 0.5
	var A := SurvivalDirector.Act
	assert_array(acts.slice(0, 5)).contains_exactly([A.LINE, A.WALL, A.RING, A.TWIN, A.LINE])  # 2:00·4:00(+6초)·6:00·6:30
	assert_int(acts.size()).is_greater_equal(6)


func test_breather_and_smarts() -> void:
	var r := SurvivalDirector.new(_plan())
	assert_bool(r.breathing(115.0)).is_true()   # 1:50~2:00
	assert_bool(r.breathing(100.0)).is_false()
	assert_int(r.smarts_at(30.0)).is_equal(0)
	assert_int(r.smarts_at(370.0)).is_equal(2)
	assert_int(r.smarts_at(2000.0)).is_equal(4)  # smarts_max


func test_weights_carry_forward() -> void:
	var r := SurvivalDirector.new(_plan())
	assert_array(Array(r.weights_at(10.0))).is_equal([1.0, 0.0, 0.0])
	assert_array(Array(r.weights_at(200.0))).is_equal([6.0, 2.0, 1.0])  # 3:00 칸은 비움 = 앞 칸 것


func test_same_plan_same_beats() -> void:
	var a := SurvivalDirector.new(_plan())
	var b := SurvivalDirector.new(_plan())
	for i in 900:
		assert_array(a.due(i * 0.5)).is_equal(b.due(i * 0.5))


func test_own_level_curve_without_heal() -> void:
	var lr := (load(FIELD) as StageTheme).survival.level_rules
	var base := load("res://data/runs/level_rules.tres") as LevelRules
	assert_object(lr).is_not_null()
	assert_float(lr.level_heal).is_equal(0.0)
	for i in 9:
		assert_int(lr.need(i + 1)).is_equal(base.need(i + 1))  # 앞 아홉 칸은 같다
	assert_int(lr.need(20)).is_greater(base.need(20))
