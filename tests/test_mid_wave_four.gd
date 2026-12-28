extends GdUnitTestSuite
## 중장 무리는 넷째 물결 (사용자 12-28 "중장들이 너무 빨리 나와서 살짝 답답"): 열두 전장 모두, 셋째는 졸병 물결.
## 졸병·대형의 합은 옮기기 전과 같고, 중장은 졸병이 거의 정리된 뒤 대형 없이 나온다. 물결 번호에 묶인 것(객귀·부채 화살)도 함께.

## 전장 → 옮기기 전 3·4물결의 [졸병 합, 대형 합, 똑똑함 대형 합]
const SUMS := {
	"hansan_1592": [44, 3, 1], "myeongnyang_1597": [44, 3, 1], "noryang_1598": [44, 3, 1], "manchuria_395": [44, 3, 2],
	"yodong_402": [30, 3, 1], "silla_relief_400": [30, 3, 1], "gyeongbokgung_1433": [44, 2, 1], "four_garrisons_1443": [44, 3, 1],
	"tsushima_1419": [44, 3, 1], "chochungdo": [48, 3, 1], "chochungdo2_garden": [48, 3, 1], "mukpodo_garden": [48, 3, 1],
}


func _waves(id: String) -> Array[WaveData]:
	return (load("res://data/stages/%s.tres" % id) as StageTheme).waves.waves


func test_commanders_come_in_wave_four_only() -> void:
	for id: String in SUMS:
		var ws := _waves(id)
		assert_int(ws.size()).override_failure_message(id).is_equal(6)
		for i in 6:
			assert_bool(ws[i].elite_last).override_failure_message("%s w%d" % [id, i + 1]).is_equal(i == 3)
			assert_int(ws[i].elite_group.size()).override_failure_message("%s w%d" % [id, i + 1]).is_equal(3 if i == 3 else 0)
		assert_int(ws[3].elite_when_left).override_failure_message(id).is_equal(2)
		assert_int(ws[3].formations.size() + ws[3].smarts_formations.size()).override_failure_message(id).is_equal(0)
		assert_int(FoeHuntPlan.mid_wave((load("res://data/stages/%s.tres" % id) as StageTheme).waves)).is_equal(3)


func test_sums_stay_and_wave_three_is_a_crowd() -> void:
	for id: String in SUMS:
		var ws := _waves(id)
		var sums: Array = SUMS[id]
		assert_int(ws[2].enemies.size() + ws[3].enemies.size()).override_failure_message(id).is_equal(sums[0])
		assert_int(ws[2].formations.size()).override_failure_message(id).is_equal(sums[1])
		assert_int(ws[2].smarts_formations.size()).override_failure_message(id).is_equal(sums[2])
		if id != "gyeongbokgung_1433":  # 경복궁은 2물결이 41이라 합 44로는 셋째를 더 많게 할 수 없다
			assert_int(ws[2].enemies.size()).override_failure_message(id).is_greater(ws[1].enemies.size())
		for e in ws[3].enemies:  # 중장 앞은 가벼운 졸병만
			assert_bool(e.is_elite).override_failure_message("%s %s" % [id, e.id]).is_false()


## 객귀 정예는 중장 물결과 겹치지 않고, 보통 중장의 부채 화살은 예전처럼 꺼져 있다.
func test_wave_bound_things_moved_along() -> void:
	for id: String in SUMS:
		var ws := (load("res://data/stages/%s.tres" % id) as StageTheme).waves
		var at: Array[int] = []
		for r: StageGuestRow in ws.guests.rows:
			if r.slot == StageGuestRow.Slot.ELITE:
				assert_int(r.wave).override_failure_message(id).is_between(5, 6)
				assert_bool(at.has(r.wave)).override_failure_message(id).is_false()  # 둘이 한 물결에 겹치지 않게
				at.append(r.wave)
		for d: EnemyData in ws.waves[3].elite_group:
			var was := d.active_traits(0, 3, 0).map(func(t: EnemyTraitData) -> StringName: return t.id)
			var now := d.active_traits(0, 4, 0).map(func(t: EnemyTraitData) -> StringName: return t.id)
			assert_array(now).override_failure_message("%s %s" % [id, d.id]).is_equal(was)
