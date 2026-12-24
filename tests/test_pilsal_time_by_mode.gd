extends GdUnitTestSuite
## 필살 답 시간이 난이도마다 다른 대장은 모두 '고른 난이도'로 읽는다 (12-25). 와키 깃발만 time_by_mode가 빠져 똑똑함 단계 (어려움 1장 = 2)로 읽혔고,
## 어려움이 정한 11초가 아니라 지옥의 10초였다.

const DIR := "res://data/combat/pilsal_answer/"


func test_every_answer_with_a_time_table_reads_the_picked_difficulty() -> void:
	var seen := 0
	for f in DirAccess.get_files_at(DIR):
		var d := load(DIR + f.trim_suffix(".remap")) as PilsalAnswerData
		if d == null or d.time_by_level.size() < 2:
			continue
		seen += 1
		assert_bool(d.time_by_mode).override_failure_message("%s: time_by_level이 있는데 time_by_mode가 꺼짐" % f).is_true()
	assert_int(seen).is_greater_equal(7)


func test_waki_flags_twelve_eleven_ten() -> void:
	var d := load(DIR + "waki_banners.tres") as PilsalAnswerData
	for c in [[0, 12.0], [1, 11.0], [2, 10.0]]:
		assert_float(d.time_for(c[0])).is_equal(c[1])
