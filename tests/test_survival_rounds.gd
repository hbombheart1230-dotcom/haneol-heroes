extends GdUnitTestSuite
## 끝없는 바퀴 (12-22 사용자 "말 그대로 무한, 막 조합해서 뺑뺑이"): 씨앗 = 같은 바퀴, 앞 두 바퀴 쉬움, 직전과 다른 조합, 뒤로 갈수록 상황 겹침,
## 체력·공격력·속도 곱 배율 (예고 시간은 그대로).

const FIELD := "res://data/stages/survival_field.tres"


func _data() -> SurvivalData:
	return (load(FIELD) as StageTheme).survival


func test_same_seed_same_rounds() -> void:
	var a := SurvivalRounds.new(_data(), 42)
	var b := SurvivalRounds.new(_data(), 42)
	for k in 20:
		assert_str(a.round_at(k)["sig"]).is_equal(b.round_at(k)["sig"])
	var c := SurvivalRounds.new(_data(), 43)
	var same := 0
	for k in 20:
		same += 1 if c.round_at(k)["sig"] == a.round_at(k)["sig"] else 0
	assert_int(same).is_less(20)


func test_first_rounds_easy_then_mixed() -> void:
	var d := _data()
	var r := SurvivalRounds.new(d, 7)
	for k in d.easy_rounds:
		for e in r.round_at(k)["kinds"]:
			assert_bool(d.easy_pool.has(e)).is_true()
		for a in r.round_at(k)["acts"]:
			assert_bool(SurvivalRounds.EASY_ACTS.has(a)).is_true()
	assert_int(r.round_at(10)["kinds"].size()).is_equal(d.kinds_per_round)
	assert_int(r.round_at(10)["acts"].size()).is_equal(3)  # 뒤로 갈수록 셋 겹침


func test_never_same_combo_twice_in_a_row() -> void:
	for s in 10:
		var r := SurvivalRounds.new(_data(), s)
		for k in range(1, 30):
			assert_str(r.round_at(k)["sig"]).is_not_equal(r.round_at(k - 1)["sig"])


func test_events_stack_and_breather() -> void:
	var d := _data()
	var r := SurvivalRounds.new(d, 3)
	var t := 0.0
	var per_round := {}
	while t < d.round_time * 10:
		for ev in r.due(t):
			per_round[ev[1]] = int(per_round.get(ev[1], 0)) + 1
		t += 0.25
	assert_int(per_round.get(0, 0)).is_equal(1)
	assert_int(per_round.get(8, 0)).is_equal(3)
	assert_bool(r.breathing(d.round_time - 1.0)).is_true()
	assert_bool(r.breathing(d.round_time * 0.5)).is_false()


func test_scale_grows_without_end_but_keeps_tells() -> void:
	var d := _data()
	var r := SurvivalRounds.new(d, 1)
	var sc := SurvivalScale.new()
	var base := load(d.pool[0]) as EnemyData
	var c := sc.enemy(base, 20, r)
	assert_int(c.max_hp).is_equal(maxi(1, roundi(base.max_hp * r.hp(20))))
	assert_float(c.move_speed).is_equal_approx(base.move_speed * pow(d.speed_growth, 20), 0.01)
	if base.attack:
		assert_int(c.attack.damage).is_equal(roundi(base.attack.damage * r.damage(20)))
		assert_float(c.attack.windup).is_equal(base.attack.windup)  # 예고 그대로
	assert_object(sc.enemy(base, 20, r)).is_same(c)  # 같은 바퀴 같은 사본
	assert_float(r.damage(0)).is_equal_approx(d.damage_start, 0.001)
	assert_bool(d.hp_growth > d.damage_growth and d.damage_growth > d.speed_growth).is_true()


func test_load_holds_only_current_round() -> void:
	var d := _data()
	var ld := SurvivalLoad.new()
	ld.prefetch([d.pool[3], d.pool[4]])
	ld.hold([d.pool[0], d.pool[1], ""])
	assert_int(ld.held_count()).is_equal(2)
	assert_object(ld.get_res(d.pool[3])).is_not_null()  # 미리 읽은 것
	ld.hold([d.pool[3]])
	assert_int(ld.held_count()).is_equal(1)  # 지난 바퀴 것은 놓음


## 다음 바퀴 졸병의 그림을 뒤에서 읽어 둔 뒤 (12-25: 새 종류 첫 등장 60~330ms 멈춤) 그 졸병도 그대로 쥘 수 있다.
func test_warm_step_keeps_the_next_round_usable() -> void:
	var d := _data()
	var ld := SurvivalLoad.new()
	ld.warm_step([d.pool[0], ""])  # 부탁 안 한 것·빈 경로는 아무 일 없음
	ld.prefetch([d.pool[0]])
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < 8000 and ResourceLoader.load_threaded_get_status(d.pool[0]) != ResourceLoader.THREAD_LOAD_LOADED:
		await get_tree().process_frame
	ld.warm_step([d.pool[0]])
	ld.hold([d.pool[0]])
	assert_object(ld.get_res(d.pool[0])).is_not_null()
	assert_int(ld.held_count()).is_equal(1)


func test_pool_covers_four_chapters() -> void:
	var d := _data()
	assert_int(d.pool.size()).is_greater_equal(30)
	assert_int(d.formations.size()).is_greater_equal(10)
	assert_int(d.easy_pool.size()).is_equal(4)


func test_no_heal_in_this_mode() -> void:
	assert_float(_data().level_heal).is_equal(0.0)


## 바퀴 배율이 무리 동작의 돌격에도 닿고, 예고 시간은 그대로 (12-23).
func test_round_scale_reaches_group_moves() -> void:
	var st := load("res://data/stages/survival_field.tres") as StageTheme
	var rounds := SurvivalRounds.new(st.survival, 1)
	var e := load("res://data/enemies/jurchen_heavy.tres") as EnemyData
	var c := SurvivalScale.new().enemy(e, 8, rounds)
	var n := 0
	for p in e.behaviour.get_property_list():
		var a: Variant = e.behaviour.get(p["name"])
		if a is EnemyAttackData and (a as EnemyAttackData).damage > 0:
			var b := c.behaviour.get(p["name"]) as EnemyAttackData
			assert_float(float(b.damage)).is_equal_approx((a as EnemyAttackData).damage * rounds.damage(8), 1.0)
			assert_float(b.windup).is_equal((a as EnemyAttackData).windup)
			n += 1
	assert_int(n).is_greater(0)
	assert_int(c.max_hp).is_equal(roundi(e.max_hp * rounds.hp(8)))


## 사용자 12-24 "열두 전장의 졸병 + 정예를 그냥 무작위로": 바구니에 열두 전장의 졸병이 다 있고 (적장 급은 없음), 정예는 쉬운 앞 바퀴
## 뒤부터 바퀴마다 한 종류 무작위 — 수는 천천히 늘어 elite_max까지. 같은 씨앗이면 같은 정예.
func test_all_grunts_and_random_elites() -> void:
	var d := _data()
	assert_int(d.pool.size()).is_greater_equal(49)
	assert_int(d.elites.size()).is_greater_equal(32)
	for p in d.pool:
		var e := load(p) as EnemyData
		assert_bool(e != null and not e.is_boss and e.boss_feel == null and not e.is_elite).override_failure_message(p).is_true()
	for p in d.elites:
		var e := load(p) as EnemyData
		assert_bool(e != null and e.is_elite and not e.is_boss and e.boss_feel == null).override_failure_message(p).is_true()
	for id in ["silla_shieldman", "yodong_sapper", "silla_wae_veteran", "noryang_assassin", "silla_wae_jumper"]:
		assert_bool(d.pool.has("res://data/enemies/%s.tres" % id)).override_failure_message(id).is_true()
	assert_int(d.elites_at(0)).is_equal(0)
	assert_int(d.elites_at(d.easy_rounds)).is_equal(1)
	assert_int(d.elites_at(999)).is_equal(d.elite_max)
	var a := SurvivalRounds.new(d, 42)
	var b := SurvivalRounds.new(d, 42)
	var seen := {}
	for k in 30:
		var el: String = a.round_at(k)["elite"]
		assert_str(el).is_equal(b.round_at(k)["elite"])
		assert_bool(el == "").override_failure_message("바퀴 %d" % k).is_equal(k < d.easy_rounds)
		if el != "":
			assert_bool(d.elites.has(el)).is_true()
			seen[el] = true
	assert_int(seen.size()).is_greater(10)


## 정예는 제 전장의 원소를 입는다 (33): 벌판에는 무대 원소가 없어 군대 색으로만 나왔다. 원본 자료와 다른 전장의 벌은 그대로.
func test_elites_wear_the_element_of_their_home_stage() -> void:
	var d := _data()
	assert_int(d.elite_elements.size()).is_equal(d.elites.size())
	var listed := 0
	for f in DirAccess.get_files_at("res://data/stages"):
		if not f.ends_with(".tres") or f == "survival_field.tres":
			continue
		var text := FileAccess.get_file_as_string("res://data/stages/" + f)
		for p in d.elites:
			if text.contains(p):
				listed += 1
				assert_str(d.element_of(p)).override_failure_message("%s @ %s" % [p, f]).is_equal((load("res://data/stages/" + f) as StageTheme).element.resource_path)
	assert_int(listed).is_greater(20)
	var was := EnemyFxSet.stage_now
	EnemyFxSet.stage_now = null
	var scale := SurvivalScale.new()
	for p in d.elites:
		var e := load(p) as EnemyData
		var el := load(d.element_of(p)) as BossElementSet
		var worn := scale.at_home(e, el)
		assert_object(worn.attack_fx.element_set()).override_failure_message(p).is_same(el)
		assert_object(scale.at_home(e, el)).is_same(worn)
		assert_object(e.attack_fx.element_set()).is_null()
	EnemyFxSet.stage_now = was
