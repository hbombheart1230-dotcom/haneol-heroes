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


## 명량 지옥 넷째 물결 (메인 12-30): 떠도는 여진 족장이 와도 영웅 그림자를 부리는 모리 다카마사는 남는다 (자리를 내주는 것은 수군 부장).
func test_myeongnyang_hell_keeps_the_shadow_mid() -> void:
	for mode in 3:
		var sp := _spawner("myeongnyang_1597", mode)
		var seen := 0
		for w: WaveData in _st("myeongnyang_1597").waves.waves:
			if w.elite_group.is_empty():
				continue
			seen += 1
			var ids := StageGuests.group(sp, w.elite_group).map(func(d: EnemyData) -> String: return String(d.id))
			var third := "fg_clan_chief" if mode == 2 else "my_vice_admiral"
			assert_array(ids).override_failure_message("난이도 %d: %s" % [mode, str(ids)]).contains_exactly_in_any_order(["myeong_inferno", "myeong_shadow", third])
		assert_int(seen).is_equal(1)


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
		assert_bool(t.min_mode >= DifficultyGate.HELL).is_false()
	var hell := chief.active_traits(9, 6, 2).size()
	assert_int(hell).is_greater_equal(chief.active_traits(9, 6, 0).size())


func test_guest_elite_takes_the_elite_path() -> void:  # 통합 18.8 Codex medium: 객귀 정예도 정예 길 (배율·성질·접사), boss_feel 없어도 제 자료로
	var sp := _spawner("hansan_1592", 2)
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	sp.target = p
	sp.set_process(false)
	sp.set_physics_process(false)
	add_child(sp)
	var bow := load("res://data/enemies/gu_khitan_bow.tres") as EnemyData
	assert_object(bow.boss_feel).is_null()
	var seen: Array = []
	sp.elite_spawned.connect(func(x: Enemy) -> void: seen.append(x.has_meta(StageGuests.GUEST)))
	var e := sp.spawn_elite(Vector2(0, -300), bow, func(x: Enemy) -> void: x.set_meta(StageGuests.GUEST, true))
	assert_str(String(e.data.id)).is_equal("gu_khitan_bow")  # 전엔 elite_data로 바뀌었음
	assert_array(seen).is_equal([true])  # 소개 카드가 보기 전에 meta
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/stage_guests.gd").contains("sp.spawn_elite(")).is_true()


## 이름 (이름 세션 12-10): 모든 객귀가 "칭호 · 이름". 실존 인물이 다른 시대 객귀로 가면 판별 이름으로 가림 (요동의 가토 요시아키),
## 소개 띠는 "객귀"를 한 번만.
const REAL_GUESTS := ["가토 요시아키", "와타나베", "마나베", "와키자카", "모리 다카마사", "도도", "모용귀", "소 사다모리", "소 요시토시"]


func test_guest_names() -> void:
	for id in STAGES:
		for r: StageGuestRow in _st(id).waves.guests.rows:
			var shown := r.shown_enemy().display_name
			assert_bool(shown.begins_with(StageGuests.TAG) or shown.contains(" · ")).override_failure_message("%s %s" % [id, shown]).is_true()
			for n in REAL_GUESTS:
				assert_bool(shown.contains(n)).override_failure_message("%s 실명 객귀 %s" % [id, shown]).is_false()
			assert_int(StageGuests.label(shown).count(StageGuests.TAG)).is_equal(1)
	var yo: StageGuestRow = _st("yodong_402").waves.guests.rows[0]
	assert_str(yo.enemy.display_name).is_equal("왜 수군 부장 · 가토 요시아키")  # 명량에서는 실명
	assert_str(yo.shown_enemy().display_name).is_equal("객귀 왜 수군 부장")
	assert_object(yo.shown_enemy()).is_same(yo.shown_enemy())  # 사본은 한 번만
	var warm := TextWarm.bosses(_st("yodong_402"))  # 판별 이름도 판 시작 예열에
	assert_bool(warm.any(func(d: EnemyData) -> bool: return d.display_name == "객귀 왜 수군 부장")).is_true()
	assert_str(StageGuests.label("여진 족장 · 아다랑가")).is_equal("객귀 여진 족장 · 아다랑가")
	assert_str(StageGuests.label("객귀 거란 무당 · 아쇼")).is_equal("객귀 거란 무당 · 아쇼")
