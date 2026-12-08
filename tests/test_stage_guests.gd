extends GdUnitTestSuite
## 떠도는 적장 (StageGuestData·StageGuests, 사용자 12-08 "어려움·지옥에서 적들도 다르게 느껴지게. 물론 주적들은 기준을 가지고"):
## 보통은 객귀 없음 (난수도 안 씀), 어려움은 객귀 정예, 지옥은 + 객귀 중간 (중간 셋 한 자리). 졸병은 객귀 안 됨.
## 사임당 그림 세계는 따로 (그림 전장 객귀은 그림에서만, 역사 전장에 그림 벌레 없음).

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo", "myeongnyang_1597", "yodong_402",
	"tsushima_1419", "chochungdo2_garden", "noryang_1598", "silla_relief_400", "four_garrisons_1443", "mukpodo_garden"]
const PAINTING := ["chochungdo", "chochungdo2_garden", "mukpodo_garden"]
const PAINT_IDS := ["gu_ink_", "gu_painted_", "mk_", "cc2_", "cc_"]


func _st(id: String) -> StageTheme:
	return load("res://data/stages/%s.tres" % id) as StageTheme


func _painted(d: EnemyData) -> bool:
	for p in PAINT_IDS:
		if String(d.id).begins_with(p):
			return true
	return false


func test_tables() -> void:
	for id in STAGES:
		var g := _st(id).waves.guests
		assert_object(g).override_failure_message(id).is_not_null()
		assert_int(g.max_guests).is_less_equal(2)
		var mids := 0
		for r: StageGuestRow in g.rows:
			assert_float(r.chance_for(0)).override_failure_message("%s 보통은 객귀 없음" % id).is_equal(0.0)
			assert_bool(r.enemy.is_elite).override_failure_message("%s 졸병 객귀" % id).is_true()
			assert_bool(r.enemy.is_boss).is_false()
			assert_str(r.intro).is_not_empty()
			assert_bool(PAINTING.has(id) == _painted(r.enemy)).override_failure_message("%s 그림 세계 섞임: %s" % [id, r.enemy.id]).is_true()
			if r.slot == StageGuestRow.Slot.MID:
				mids += 1
				assert_float(r.chance_for(1)).is_equal(0.0)  # 객귀 중간은 지옥만
				assert_bool(_in_group(_st(id), r.replace_id)).override_failure_message("%s 바꿀 자리 %s 없음" % [id, r.replace_id]).is_true()
			assert_float(r.chance_for(2)).override_failure_message(id).is_greater(0.0)  # 지옥엔 모든 객귀이 나올 수 있음
		var hard := 0
		for r: StageGuestRow in g.rows:
			if r.slot == StageGuestRow.Slot.ELITE and r.chance_for(1) > 0.0:
				hard += 1
		assert_int(hard).override_failure_message("%s 어려움 객귀 정예 1종" % id).is_equal(1)
		assert_int(mids).is_less_equal(1)


func _in_group(st: StageTheme, rid: StringName) -> bool:
	for w: WaveData in st.waves.waves:
		for e: EnemyData in w.elite_group:
			if e.id == rid:
				return true
	return false


func _spawner(stage: String, mode: int) -> EnemySpawner:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.difficulty_mode = mode
	sp.waves = WaveRunner.new(_st(stage).waves)
	sp.rng.seed = 7
	return sp


func test_normal_rolls_nothing_and_keeps_rng() -> void:
	var sp := _spawner("hansan_1592", 0)
	var before := sp.rng.state
	assert_int(StageGuests.rolled(sp).size()).is_equal(0)
	assert_int(sp.rng.state).is_equal(before)  # 보통 판 등장 순서 그대로


func test_hell_swaps_mid_slot() -> void:
	var sp := _spawner("hansan_1592", 2)
	var g := _st("hansan_1592").waves.guests
	var mid: StageGuestRow = null
	for r: StageGuestRow in g.rows:
		if r.slot == StageGuestRow.Slot.MID:
			mid = r
	var group: Array = []
	for w: WaveData in _st("hansan_1592").waves.waves:
		if not w.elite_group.is_empty():
			group = w.elite_group
	var out := StageGuests.group(sp, group)
	assert_bool(out.has(mid.enemy)).is_true()
	assert_bool(group.has(mid.enemy)).is_false()  # 자료는 그대로
	assert_int(out.size()).is_equal(group.size())


func test_rolls_once_per_run() -> void:
	var sp := _spawner("tsushima_1419", 2)
	var a := StageGuests.rolled(sp)
	var b := StageGuests.rolled(sp)
	assert_bool(a == b).is_true()
	StageGuests.reset(sp)
	assert_bool(sp.has_meta(StageGuests.ROLLED)).is_false()


func test_copies_keep_difficulty_traits() -> void:  # 메인 12-08: 객귀·승급 사본도 그 난이도 성질 (어려움·지옥 영리함), 보통엔 지옥 성질 없음
	var chief := load("res://data/enemies/gu_khitan_chief.tres") as EnemyData
	var src := load("res://data/enemies/boss_general.tres") as EnemyData
	assert_int(chief.traits.size()).is_equal(src.traits.size())
	for t: EnemyTraitData in chief.active_traits(9, 6, 0):
		assert_bool(t.hell_only).is_false()
	var hell := chief.active_traits(9, 6, 2).size()
	assert_int(hell).is_greater_equal(chief.active_traits(9, 6, 0).size())
