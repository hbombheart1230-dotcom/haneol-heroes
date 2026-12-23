extends GdUnitTestSuite
## 적장 사냥 (FoeHunt): 전장 열둘 모두 세 칸으로 줄어드는지, 적 성질이 원래 물결 번호로 켜지는지, 칸 셈·잠금·이어 가기.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func _hero(id: String) -> HeroData:
	return load("res://data/heroes/%s.tres" % id)


func _stage(id: StringName) -> StageTheme:
	return load("res://data/stages/%s.tres" % id)


func _each(f: Callable) -> void:
	for h: String in HEROES:
		var slots := _hero(h).campaign.slots
		for i in slots.size():
			f.call(_stage(slots[i].id), i)


func after_test() -> void:
	FoeHunt.stop()
	SideMode.stop()
	FullUnlock.rules_override = null
	GameSettings.stage_picked = false


func test_every_stage_becomes_three_steps() -> void:
	var d := FoeHunt.data()
	_each(func(st: StageTheme, i: int) -> void:
		var h := FoeHuntPlan.stage(st, d, i)
		var why := String(st.id)
		assert_object(h).override_failure_message(why).is_not_null()
		assert_int(h.waves.waves.size()).override_failure_message(why).is_equal(2)
		var elites := h.waves.waves[0].enemies.filter(func(e: EnemyData) -> bool: return e.is_elite)
		assert_int(elites.size()).override_failure_message(why).is_between(d.elites_min * d.groups, d.elites_max * d.groups)
		assert_int(h.waves.waves[0].enemies.size() - elites.size()).override_failure_message(why).is_equal(d.grunts * d.groups)
		assert_int(h.waves.waves[1].elite_group.size()).override_failure_message(why).is_equal(3)
		assert_object(h.boss).override_failure_message(why).is_same(st.boss)  # 대장은 그대로
		assert_float(h.waves.wave_clear_heal).is_equal(d.heal)
		assert_float(h.waves.boss_xp_mult).is_equal(st.waves.xp_mult)
		assert_int(h.zones.size()).override_failure_message(why).is_equal(3)
		var plan := ZonePlan.new(h.zones)
		assert_bool(plan.ends_zone(0)).override_failure_message(why).is_true()
		plan.advance()
		assert_bool(plan.ends_zone(0)).override_failure_message(why).is_false()
		assert_bool(plan.ends_zone(1)).override_failure_message(why).is_true()
		plan.advance()
		assert_bool(plan.zone().has_boss_at).override_failure_message(why).is_equal(st.zones[st.zones.size() - 1].has_boss_at))


## 정예 칸: 첫 무리가 거의 남지 않아야 둘째 무리가 나온다.
func test_second_elite_group_waits_for_the_first() -> void:
	var d := FoeHunt.data()
	var h := FoeHuntPlan.stage(_stage(&"manchuria_395"), d, 0)
	h.waves.waves[0].formations = []
	h.waves.waves[0].smarts_formations = []
	var w := WaveRunner.new(h.waves, 0.0)
	w.tick(0.1, 0, false)
	var alive := 0
	for i in 200:
		w.tick(0.2, alive, false)
		if not w.next_spawn(alive, 14).is_empty():
			alive += 1
	var one := h.waves.waves[0].enemies.size() / d.groups
	assert_int(alive).is_equal(one)
	w.tick(0.2, d.next_left + 1, false)
	assert_array(w.next_spawn(d.next_left + 1, 14)).is_empty()
	w.tick(0.2, d.next_left, false)
	assert_array(w.next_spawn(d.next_left, 14)).is_not_empty()


func test_clear_text_is_dropped_but_not_the_next_step() -> void:
	var b := WaveBanner.new()
	b.request_clear(0)
	b.drop_clear()
	assert_bool(b.is_showing()).is_false()
	b.request(1, false)
	b.tick(0.1, false)
	b.drop_clear()
	assert_bool(b.is_showing()).is_true()


func test_banner_says_which_step() -> void:
	var h := FoeHuntPlan.stage(_stage(&"myeongnyang_1597"), FoeHunt.data(), 1)
	var b := WaveBanner.new()
	b.request(1, true, h.waves.waves[1])
	assert_str(b.title()).is_equal("중장")
	assert_str(b._note).is_equal("다섯째 적장")
	b.request_clear(1, h.waves.waves[1])
	assert_str(b.title()).is_equal("중장 끝")
	assert_str(h.zones[0].prompt).is_equal("다음은 중장 · 이쪽으로 내닫기")
	b.request(0, false, _stage(&"hansan_1592").waves.waves[0])  # 보통 판은 그대로
	assert_str(b.title()).is_equal("첫째 물결")


func test_more_picks_per_break_without_touching_the_shared_rules() -> void:
	var src := (load("res://data/runs/default_run.tres") as RunConfig).levels
	var was := src.picks_per_break
	var l := FoeHuntRun.levels_for(src, FoeHunt.data())
	assert_int(l.picks_per_break).is_equal(FoeHunt.data().picks_per_break)
	assert_int(l.plan(12, true).size()).is_equal(FoeHunt.data().last_break_picks)
	assert_int(src.picks_per_break).is_equal(was)
	assert_float(l.level_heal).is_equal(src.level_heal)


func test_source_stage_is_untouched() -> void:
	var st := _stage(&"hansan_1592")
	FoeHuntPlan.stage(st, FoeHunt.data(), 0)
	assert_int(st.waves.waves.size()).is_equal(6)
	assert_int(st.waves.waves[2].number).is_equal(0)
	assert_int(st.zones[0].waves).is_equal(2)
	assert_float(st.waves.wave_clear_heal).is_equal(0.1)


func test_enemies_see_the_original_wave_number() -> void:
	var h := FoeHuntPlan.stage(_stage(&"hansan_1592"), FoeHunt.data(), 0)
	var w := WaveRunner.new(h.waves, 0.0)
	assert_int(w.number()).is_equal(0)
	w.tick(0.1, 0, false)
	assert_int(w.number()).is_equal(6)  # 정예 칸 = 마지막 물결
	w._queue = []
	w.tick(0.1, 0, false)
	w.tick(60.0, 0, false)
	assert_int(w.number()).is_equal(3)  # 중장 칸 = 셋째 물결
	w._queue = []
	w.tick(0.1, 0, false)
	assert_int(w.tick(60.0, 0, false)).is_equal(WaveRunner.Event.BOSS)
	assert_int(w.number()).is_equal(6)


func test_plain_stage_numbers_stay_the_same() -> void:
	var w := WaveRunner.new(_stage(&"hansan_1592").waves, 0.0)
	assert_int(w.number()).is_equal(0)
	w.tick(0.1, 0, false)
	assert_int(w.number()).is_equal(1)
	w.jump_to_boss()
	w.tick(60.0, 0, false)
	assert_int(w.number()).is_equal(6)


func test_step_count_and_flow() -> void:
	FoeHunt.start(_bare("yi_sun_sin"), _hero("yi_sun_sin"))
	assert_bool(FoeHunt.on()).is_true()
	assert_str(String(GameSettings.stage_id)).is_equal("hansan_1592")
	var w := WaveRunner.new(FoeHuntPlan.stage(_stage(&"hansan_1592"), FoeHunt.data(), 0).waves, 0.0)
	assert_int(FoeHunt.steps_won(w, false)).is_equal(0)
	w.tick(0.1, 0, false)
	w._queue = []
	w.tick(0.1, 0, false)
	assert_int(FoeHunt.steps_won(w, false)).is_equal(1)
	w.jump_to_boss()
	assert_int(FoeHunt.steps_won(w, false)).is_equal(2)
	assert_int(FoeHunt.steps_won(w, true)).is_equal(3)
	FoeHunt.advance({"level": 7})
	GameSettings.stage_id = &"hansan_1592"  # 장면을 새로 열면 저장된 전장이 되돌아온다: 그래도 둘째 전장
	assert_str(String(RunPick.run_stage_id(null_main()))).is_equal("myeongnyang_1597")
	assert_int(FoeHunt.steps_won(null, false)).is_equal(3)
	FoeHunt.stop()
	assert_bool(FoeHunt.on()).is_false()


## 둘째 바퀴부터: 네 장 전장 열둘을 한 번씩 섞고, 직전과 같은 전장은 없다. 같은 씨앗이면 같은 차례.
func test_later_rounds_mix_all_twelve_without_repeats() -> void:
	var m := _bare("sejong")
	var have := m.stages.map(func(st: StageTheme) -> StringName: return st.id)
	assert_int(have.size()).is_equal(12)
	for seed_ in [1, 7, 99]:
		assert_bool(FoeHunt.setup(_hero("sejong"), m.heroes, have, seed_)).is_true()
		for i in 63:
			FoeHunt.stage_id_at(i)
			if i > 0:
				assert_str(String(FoeHunt.stages[i])).is_not_equal(String(FoeHunt.stages[i - 1]))
		assert_array(FoeHunt.stages.slice(0, 3)).is_equal([&"gyeongbokgung_1433", &"tsushima_1419", &"four_garrisons_1443"])
		var bag := FoeHunt.stages.slice(3, 15)
		for id: StringName in have:
			assert_bool(bag.has(id)).override_failure_message(String(id)).is_true()
		var again := FoeHunt.stages.duplicate()
		FoeHunt.setup(_hero("sejong"), m.heroes, have, seed_)
		FoeHunt.stage_id_at(62)
		assert_array(FoeHunt.stages).is_equal(again)


## 바퀴 배율: 첫 바퀴는 그대로, 그 뒤 곱으로. 우두머리가 쫓는 속도와 필살에도 닿고, 예고 시간은 안 바뀐다.
func test_rounds_scale_numbers_but_not_warnings() -> void:
	var m := _bare("yi_sun_sin")
	var d := FoeHunt.data()
	FoeHunt.start(m, _hero("yi_sun_sin"))
	assert_dict(FoeHunt.round_mult()).is_empty()
	for sid: StringName in [&"noryang_1598", &"tsushima_1419", &"hansan_1592"]:
		var src := _stage(sid).boss
		var base := StatBands.scaled(src, sid, 0)
		for r in [1, 3]:
			FoeHunt.stage_index = r * 3
			var got := StatBands.scaled(src, sid, 0, false, FoeHunt.round_mult())
			var why := "%s %d" % [sid, r]
			assert_float(float(got.max_hp) / base.max_hp).override_failure_message(why).is_equal_approx(pow(d.hp_growth, r), 0.01)
			assert_float(got.move_speed / base.move_speed).override_failure_message(why).is_equal_approx(pow(d.speed_growth, r), 0.01)
			if base.boss_feel.chase_speed > 0.0:
				assert_float(got.boss_feel.chase_speed / base.boss_feel.chase_speed).override_failure_message(why).is_equal_approx(pow(d.speed_growth, r), 0.01)
			if base.boss_feel.big_beat and base.boss_feel.big_beat.attack:
				assert_float(float(got.boss_feel.big_beat.attack.damage)).override_failure_message(why).is_equal_approx(base.boss_feel.big_beat.attack.damage * pow(d.damage_growth, r), 2.0)
				assert_float(got.boss_feel.big_beat.attack.windup).is_equal(base.boss_feel.big_beat.attack.windup)
			for i in base.patterns.size():
				assert_float(got.patterns[i].windup).is_equal(base.patterns[i].windup)
				assert_float(got.patterns[i].cooldown).is_equal(base.patterns[i].cooldown)
				assert_float(float(got.patterns[i].damage)).override_failure_message(why).is_equal_approx(base.patterns[i].damage * pow(d.damage_growth, r), 2.0)
			var again := StatBands.scaled(got, sid, 0, true, FoeHunt.round_mult())  # 이미 받은 공격은 두 번 곱하지 않는다
			assert_int(again.max_hp).is_equal(got.max_hp)
			assert_int(again.patterns[0].damage).is_equal(got.patterns[0].damage)


## 곁 모드 뼈대와 맞물림: 켜면 이 판이 사냥 판으로 읽히고, 결과 값이 기록 자료의 이름과 맞는다.
func test_side_mode_reads_the_hunt() -> void:
	var m := _bare("yi_sun_sin")
	assert_bool(SideMode.start(SideMode.HUNT, _hero("yi_sun_sin"))).is_true()
	assert_bool(FoeHunt.start(m, _hero("yi_sun_sin"))).is_true()
	assert_str(String(SideMode.of(m))).is_equal("hunt")
	var r := FoeHunt.result(m)
	for k in SideMode.data(SideMode.HUNT).order_keys:
		assert_bool(r.has(k)).override_failure_message(k).is_true()
	assert_int(int(r["n"])).is_equal(0)
	FoeHunt.stop()
	assert_str(String(SideMode.of(m))).is_equal("")


func test_free_players_stop_after_the_first_stage() -> void:
	var r := FullUnlock.rules().duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r
	var owned := GameSettings.full_unlocked
	GameSettings.full_unlocked = false
	FoeHunt.start(null_main(), _hero("yi_sun_sin"))
	assert_bool(FoeHunt.next_locked()).is_true()
	GameSettings.full_unlocked = true
	assert_bool(FoeHunt.next_locked()).is_false()
	GameSettings.full_unlocked = false
	FoeHunt.stage_index = 0
	r.enabled = false
	assert_bool(FoeHunt.next_locked()).is_false()
	GameSettings.full_unlocked = owned


## 이어 가기: 같은 차례로 다시 입히면 영웅 능력치가 똑같다.
func test_carry_rebuilds_the_same_hero() -> void:
	for id: String in HEROES:
		var a := _bare(id)
		var pool := (a.build.hero as HeroData).upgrade_pool.upgrades
		for k in 6:
			a.build.apply(pool[k % pool.size()])
			if k % 2 == 0:
				a.build.apply(a.build.hero.level_up)
		a.progress.level = 8
		a.progress.pending = 2
		a.build.set_level_vfx(a.progress.rules().vfx_bonus(8))
		a.player.health.current = roundi(a.player.health.max * 0.5)
		a.state.elapsed = 91.5
		a.state.kills = 40
		var b := _bare(id)
		FoeHuntCarry.give(b, FoeHuntCarry.take(a, 0))
		assert_int(b.progress.level).is_equal(8)
		assert_int(b.progress.pending).is_equal(2)
		assert_float(b.state.elapsed).is_equal(91.5)
		assert_int(b.state.kills).is_equal(40)
		assert_int(b.player.health.max).override_failure_message(id).is_equal(a.player.health.max)
		assert_int(b.player.health.current).override_failure_message(id).is_equal(a.player.health.current)
		assert_dict(b.build.picked).is_equal(a.build.picked)
		assert_str(JSON.stringify(RushAp._nums(b.build.hero))).override_failure_message(id).is_equal(JSON.stringify(RushAp._nums(a.build.hero)))
		assert_str(JSON.stringify(RushAp._nums(b.build.hero.attack))).override_failure_message(id).is_equal(JSON.stringify(RushAp._nums(a.build.hero.attack)))


class Bare extends Node:
	var player: Player
	var progress: RunProgress
	var build := RunBuild.new()
	var state := GameState.new(0.0)
	var stages: Array[StageTheme] = []
	var heroes: Array[HeroData] = []
	var spawner: EnemySpawner
	var run_config: RunConfig


func _bare(id: String) -> Bare:
	var m: Bare = auto_free(Bare.new())
	add_child(m)
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = _hero(id)
	m.add_child(p)
	p.set_physics_process(false)
	m.player = p
	m.progress = RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
	m.build.begin(p, null, null)
	for hid: String in HEROES:
		m.heroes.append(_hero(hid))
		for slot in _hero(hid).campaign.slots:
			m.stages.append(_stage(slot.id))
	return m


func null_main() -> Node:
	return _bare("yi_sun_sin")
