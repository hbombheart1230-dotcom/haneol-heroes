extends GdUnitTestSuite
## 신라 중장 숨 고르기 (12-28): 창대장 3단 찌르기 둘째·셋째 예고 0.65초, 궁대장 세 발 묶음 뒤 쉼 3.2초 — 모든 난이도, 피해는 그대로.

const SPEAR := preload("res://data/enemies/silla_spear.tres")
const ARCHER := preload("res://data/enemies/silla_archer.tres")


func _built(e: EnemyData, diff: int) -> EnemyData:
	var st := DodgeBuild.stage("silla_relief_400")
	return DodgeBuild.commander(e, st, DodgeBuild.home_of(st.id), diff)


## 게임이 쓰는 목록 (CommanderKit.shape 뒤): 단계 목록까지.
func test_triple_thrust_follow_tells() -> void:
	for diff in 3:
		var b := _built(SPEAR, diff)
		var n := 0
		for p: Dictionary in DodgeBuild.phase_lists(b):
			for a: EnemyAttackData in DodgeBuild.commander_list(b, p["list"], diff):
				if a.move_name != "3단 찌르기":
					continue
				n += 1
				assert_float(a.follow_up.windup).is_equal_approx(0.65, 0.001)
				assert_float(a.follow_up.follow_up.windup).is_equal_approx(0.65, 0.001)
		assert_int(n).is_greater_equal(2)


## 0.45초라 늘 보이던 바닥 예고가 0.65초가 되어도 어려움·지옥에서 그대로 보인다 (독립 검토 12-28).
func test_thrust_floor_tell_stays_visible() -> void:
	var ts := TellShowData.get_default()
	for diff in 3:
		var b := _built(SPEAR, diff)
		for a: EnemyAttackData in DodgeBuild.commander_list(b, b.patterns, diff):
			if a.move_name == "3단 찌르기":
				assert_bool(ts.keeps_floor(a.follow_up)).is_true()
				assert_bool(ts.keeps_floor(a.follow_up.follow_up)).is_true()


## 묶음 둘(방패 세우고 셋·바로 셋) 모두 끝 발의 쉼이 3.2초, 묶음 안 틈은 그대로.
func test_archer_rests_after_three_shots() -> void:
	assert_int(ARCHER.patterns.size()).is_equal(2)
	for a: EnemyAttackData in ARCHER.patterns:  # 본디 자료로 (판에서는 능력치 띠가 쉼을 나눈다)
		var d := a
		while d.follow_up:
			assert_float(d.follow_gap).is_less_equal(0.3)
			d = d.follow_up
		assert_float(d.cooldown).is_equal_approx(3.2, 0.001)
		assert_int(d.damage).is_equal(12)
