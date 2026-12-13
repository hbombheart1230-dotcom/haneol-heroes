extends GdUnitTestSuite
## 대장 기술 이름 붓글씨 (BossMoveName): 필살 크게, 간판 작게, 판마다 처음 몇 번만 크게. 먹 글씨 (빨강·금색 없음).

const RANK := EnemyAttackData.MoveRank


func test_pilsal_big_signature_smaller_then_small() -> void:
	var st := BossMoveName.STYLE
	assert_int(BossMoveName.size_for(RANK.PILSAL, 0)).is_equal(st.pilsal_size)
	assert_int(BossMoveName.size_for(RANK.SIGNATURE, 0)).is_equal(st.signature_size)
	assert_int(st.pilsal_size).is_greater(st.signature_size)
	assert_int(st.signature_size).is_greater(st.small_size)
	assert_int(BossMoveName.size_for(RANK.PILSAL, st.big_count)).is_equal(st.small_size)
	assert_int(BossMoveName.size_for(RANK.SIGNATURE, st.big_count + 3)).is_equal(st.small_size)
	assert_int(BossMoveName.size_for(RANK.NONE, 0)).is_equal(0)


func test_style_time_and_ink_colour() -> void:
	var st := BossMoveName.STYLE
	assert_float(st.time).is_equal_approx(0.8, 0.001)
	var c := st.color
	assert_bool(c.r < 0.3 and c.g < 0.3 and c.b < 0.3).override_failure_message("먹 글씨").is_true()


## 판 시작 예열: 한산 우두머리(와키자카)의 간판 '군기 꽂기'를 큰 크기·작은 크기 둘 다 미리 그린다.
func test_warm_texts_cover_stage_boss_names() -> void:
	var stage := load("res://data/stages/hansan_1592.tres") as StageTheme
	var got := BossMoveName.warm_texts(TextWarm.bosses(stage))
	var sizes := {}
	for t in got:
		if String(t[1]) == Loc.t("군기 꽂기"):
			sizes[int(t[2])] = true
	assert_bool(sizes.has(BossMoveName.STYLE.signature_size)).is_true()
	assert_bool(sizes.has(BossMoveName.STYLE.small_size)).is_true()
