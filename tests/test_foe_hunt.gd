extends GdUnitTestSuite
## 적장 사냥 (FoeHunt): 칸마다 그 칸의 중장·대장만 남는지, 열두 전장이 섞이고 수가 늘어나는지, 적 성질이 원래 물결 번호로 켜지는지,
## 칸 셈·잠금. (차례와 난이도는 test_foe_hunt_course, 이어짐과 치우기는 test_foe_hunt_flow)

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


func _boss_rung(st: StageTheme) -> Dictionary:
	return {"host": st.id, "bosses": [st.id], "mids": []}


func _mid_rung(st: StageTheme, more: Array = []) -> Dictionary:
	return {"host": st.id, "bosses": [], "mids": FoeHuntPlan.mids_of(st).slice(0, 1) + more}


func after_test() -> void:
	FoeHunt.stop()
	SideMode.stop()
	FullUnlock.rules_override = null
	GameSettings.stage_picked = false
	SynergyState.reset()  # 판을 돌린 뒤 켜진 짝 규칙이 다음 시험 묶음으로 새지 않게


## 칸 하나 = 그 칸의 적장만: 대장 칸은 빈 물결 + 제 대장, 중장 칸은 중장 무리 하나 (다른 전장 중장도 같이).
func test_every_stage_makes_a_boss_rung_and_a_mid_rung() -> void:
	var d := FoeHunt.data()
	var guest: EnemyData = load("res://data/enemies/elite_warrior.tres")
	_each(func(st: StageTheme, _i: int) -> void:
		var why := String(st.id)
		var b := FoeHuntPlan.stage(st, _boss_rung(st), d)
		assert_object(b).override_failure_message(why).is_not_null()
		assert_int(b.waves.waves.size()).override_failure_message(why).is_equal(1)
		assert_array(b.waves.waves[0].enemies).override_failure_message(why).is_empty()
		assert_array(b.waves.waves[0].elite_group).override_failure_message(why).is_empty()
		assert_bool(b.waves.waves[0].elite_last).override_failure_message(why).is_false()
		assert_object(b.boss).override_failure_message(why).is_same(st.boss)  # 대장은 그대로
		assert_float(b.waves.wave_clear_heal).is_equal(0.0)  # 칸 끝에 한 번 채운다
		assert_float(b.waves.boss_xp_mult).is_equal(st.waves.xp_mult)
		assert_object(b.waves.guests).override_failure_message(why).is_null()
		assert_int(b.zones.size()).override_failure_message(why).is_equal(0)  # 구역 넘기 없이 한 자리에서
		var mids := FoeHuntPlan.mids_of(st)
		assert_int(mids.size()).override_failure_message(why).is_greater_equal(1)
		for e in mids:
			assert_bool(e.boss_feel != null and not e.is_boss).override_failure_message("%s %s" % [why, e.id]).is_true()
		var more: Array = [] if mids.has(guest) else [guest]
		var m := FoeHuntPlan.stage(st, _mid_rung(st, more), d)
		assert_int(m.waves.waves.size()).override_failure_message(why).is_equal(1)
		assert_array(m.waves.waves[0].elite_group).override_failure_message(why).is_empty()  # 중장도 FoeHuntRun이 세운다
		assert_object(m.boss).override_failure_message(why).is_null()
		assert_int(m.also_warm.size()).override_failure_message(why).is_equal(1 + more.size()))


## 졸병도 정예도 없다 (사용자 12-24 "적장전에는 중장·대장만"): 물결에 졸병·대형·정예가 없고, 대장이 부르는 대형도 없다.
func test_only_mids_and_bosses_in_any_rung() -> void:
	var d := FoeHunt.data()
	_each(func(st: StageTheme, _i: int) -> void:
		var why := String(st.id)
		for h: StageTheme in [FoeHuntPlan.stage(st, _boss_rung(st), d), FoeHuntPlan.stage(st, _mid_rung(st), d)]:
			for w in h.waves.waves:
				assert_array(w.enemies).override_failure_message(why).is_empty()
				for e in w.elite_group:
					assert_bool(e.boss_feel != null).override_failure_message("%s %s" % [why, e.id]).is_true()
				assert_array(w.formations).override_failure_message(why).is_empty()
				assert_array(w.smarts_formations).override_failure_message(why).is_empty()
				assert_array(w.formations_at(2)).override_failure_message(why).is_empty()
			assert_object(h.waves.call_formation).override_failure_message(why).is_null())


## 졸병 가림: 걷는 보통 적만 졸병. 정예·중장·대장과 적장이 세우는 물건 (군기·방패·울타리·필살의 사슬·도장·통)은 아니다.
## 보통 판에서는 아무것도 안 막는다 (사냥 중의 막힘은 test_foe_hunt_field).
func test_only_walking_plain_foes_are_blocked() -> void:
	var grunt: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	assert_bool(FoeHuntOnly.grunt(grunt)).is_true()
	for id: String in ["waegun_flag", "kurushima_flag", "noryang_burning_plank", "silla_boss_shield", "gyeongbok_palisade", "hansan_bamboo_shield",
			"cc_vine_post", "pilsal_chain", "pilsal_ice_seal", "pilsal_powder_keg", "pilsal_horn_caller", "my_vice_admiral", "waegun_commander"]:
		assert_bool(FoeHuntOnly.grunt(load("res://data/enemies/%s.tres" % id))).override_failure_message(id).is_false()
	assert_bool(FoeHuntOnly.blocked(grunt)).is_false()  # 보통 판
	assert_array(FoeHuntOnly.kept([grunt])).has_size(1)


## 부르기 자리: 졸병을 부르기만 하는 기술 (피해 없음)은 사냥에서 안 뽑히고, 때리면서 부르는 기술은 남는다 (졸병만 안 나옴).
func test_call_only_skills_are_not_drawn() -> void:
	var call_only: EnemyAttackData = load("res://data/enemies/draw/noryang_shimazu/gunner_line.tres")
	assert_bool(FoeHuntOnly.call_only(call_only)).is_true()
	assert_bool(FoeHuntOnly.call_only(load("res://data/enemies/draw/hansan/bamboo_wall.tres"))).is_false()  # 방패를 세우는 기술
	var seen := 0
	for path in DirAccess.get_files_at("res://data/enemies"):
		var e := load("res://data/enemies/" + path) as EnemyData if path.ends_with(".tres") else null
		var pool: BossDrawPool = e.boss_feel.draw_pool if e and e.boss_feel else null
		if pool == null:
			continue
		var calls := pool.skills.filter(func(s: Variant) -> bool: return s is EnemyAttackData and FoeHuntOnly.call_only(s))
		if calls.is_empty():
			continue
		seen += 1
		FoeHunt._active = true
		for seed_ in 12:
			for s in BossDraw.pick(pool, 4, seed_, BossDraw.base_attacks(e)):
				assert_bool(FoeHuntOnly.call_only(s)).override_failure_message(String(e.id)).is_false()
		var got := 0  # 부르기 자리에는 다른 기술: 사냥이 아닐 때 뽑히던 진짜 기술 수보다 줄지 않는다
		var plain := 0
		for seed_ in 12:
			got += BossDraw.pick(pool, 2, seed_, BossDraw.base_attacks(e)).size()
			FoeHunt._active = false
			plain += BossDraw.pick(pool, 2, seed_, BossDraw.base_attacks(e)).filter(func(x: EnemyAttackData) -> bool: return not FoeHuntOnly.call_only(x)).size()
			FoeHunt._active = true
		assert_int(got).override_failure_message("%s: 진짜 기술이 줄면 안 됨" % e.id).is_greater_equal(plain)
		FoeHunt._active = false
	assert_int(seen).is_greater(3)


## 이름: 벌판이라 전장 이름 대신 적장 이름. 여럿이면 "앞장선 이름 외 n".
func test_rung_names() -> void:
	var d := FoeHunt.data()
	assert_str(FoeHuntPlan.leader(_stage(&"hansan_1592"))).is_equal("와키자카 야스하루")
	assert_str(FoeHuntPlan.tail("거란 백인장 · 사발로")).is_equal("사발로")
	var mid: EnemyData = load("res://data/enemies/elite_warrior.tres")
	assert_str(FoeHuntPlan.title({"bosses": [&"hansan_1592"], "mids": []}, d)).is_equal("와키자카 야스하루")
	assert_str(FoeHuntPlan.title({"bosses": [&"hansan_1592"], "mids": [mid]}, d)).is_equal("와키자카 야스하루 외 1")
	assert_str(FoeHuntPlan.title({"bosses": [], "mids": [mid]}, d)).is_equal("사발로")
	assert_str(FoeHuntPlan.title({}, d)).is_equal("")


func test_clear_text_is_dropped_but_not_the_next_step() -> void:
	var b := WaveBanner.new()
	b.request_clear(0)
	b.drop_clear()
	assert_bool(b.is_showing()).is_false()
	b.request(1, false)
	b.tick(0.1, false)
	b.drop_clear()
	assert_bool(b.is_showing()).is_true()


## 싸움 뒤 패 규칙: 대장 뒤와 중장 뒤가 다르고, 공유 규칙은 안 건드린다.
func test_picks_after_a_fight_without_touching_the_shared_rules() -> void:
	var d := FoeHunt.data()
	var src := (load("res://data/runs/default_run.tres") as RunConfig).levels
	var was := src.picks_per_break
	for boss in [false, true]:
		var l := FoeHuntRun.levels_for(src, d, boss)
		assert_int(l.plan(12, false).size()).is_equal(FoeHuntData.of(d.picks, boss))
		assert_float(l.level_heal).is_equal(src.level_heal)
	assert_int(d.picks.x + d.majors.x).is_equal(1)  # 중장 뒤 1장
	assert_int(d.picks.y + d.majors.y).is_between(1, 2)  # 대장 뒤 1~2장
	assert_int(d.start_picks).is_equal(4)
	assert_int(src.picks_per_break).is_equal(was)


func test_source_stage_is_untouched() -> void:
	var st := _stage(&"hansan_1592")
	FoeHuntPlan.stage(st, _boss_rung(st), FoeHunt.data())
	FoeHuntPlan.stage(st, _mid_rung(st), FoeHunt.data())
	assert_int(st.waves.waves.size()).is_equal(6)
	assert_int(st.waves.waves[FoeHuntPlan.mid_wave(st.waves)].elite_group.size()).is_equal(3)
	assert_int(st.waves.waves[FoeHuntPlan.mid_wave(st.waves)].number).is_equal(0)
	assert_int(st.zones[0].waves).is_equal(2)
	assert_float(st.waves.wave_clear_heal).is_equal(0.1)


func test_enemies_see_the_original_wave_number() -> void:
	var st := _stage(&"hansan_1592")
	var b := WaveRunner.new(FoeHuntPlan.stage(st, _mid_rung(st), FoeHunt.data()).waves, 0.0)
	b.jump_to_boss()
	b.phase = WaveRunner.Phase.BOSS
	assert_int(b.number()).is_equal(6)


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
	var first := FoeHunt.rung(0)
	assert_str(String(GameSettings.stage_id)).is_equal(String(first["host"]))
	assert_array(first["bosses"]).is_empty()  # 첫 칸은 중장 하나
	assert_int((first["mids"] as Array).size()).is_equal(1)
	assert_int(FoeHunt.steps_won(null, false)).is_equal(0)
	assert_int(FoeHunt.steps_won(null, true)).is_equal(1)
	FoeHunt.advance()
	GameSettings.stage_id = &"hansan_1592"  # 저장된 전장이 무엇이든 지금 싸움의 주인 전장
	assert_str(String(RunPick.run_stage_id(null_main()))).is_equal(String(FoeHunt.rung(1)["host"]))
	assert_int(FoeHunt.steps_won(null, false)).is_equal(1)
	assert_str(FoeHunt.step_name(0)).is_equal("%s · 중장" % FoeHuntPlan.tail(FoeHuntPlan.mids(first)[0].display_name))
	assert_bool(FoeHunt.step_name(2).ends_with(" · 대장")).is_true()
	FoeHunt.stop()
	assert_bool(FoeHunt.on()).is_false()


## 배율: 추가 기술이 다 나오기 전까지는 그대로, 그 뒤 싸움마다 곱으로. 우두머리가 쫓는 속도와 필살에도 닿고, 예고 시간은 안 바뀐다.
func test_rounds_scale_numbers_but_not_warnings() -> void:
	var m := _bare("yi_sun_sin")
	var d := FoeHunt.data()
	FoeHunt.start(m, _hero("yi_sun_sin"))
	assert_dict(FoeHunt.round_mult()).is_empty()
	for sid: StringName in [&"noryang_1598", &"tsushima_1419", &"hansan_1592"]:
		var src := _stage(sid).boss
		var base := StatBands.scaled(src, sid, 0)
		for r in [1, 3]:
			FoeHunt.stage_index = FoeHuntCourse.length(d) + d.top_draws - d.leg_draws[2] - 1 + r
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


## 사냥 도중 환불되면 그 칸까지만 (전부 전체판, 12-25). 맛보기 칸을 다시 두면 (free_steps) 그 수까지.
func test_without_the_full_version_the_hunt_stops_at_this_rung() -> void:
	var r := FullUnlock.rules().duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r
	var owned := GameSettings.full_unlocked
	GameSettings.full_unlocked = false
	FoeHunt.start(null_main(), _hero("yi_sun_sin"))
	assert_bool(FoeHunt.next_locked()).is_true()
	SideMode.data(SideMode.HUNT).free_steps = 3
	assert_bool(FoeHunt.next_locked()).is_false()
	FoeHunt.stage_index = 2  # 맛보기 마지막 칸
	assert_bool(FoeHunt.next_locked()).is_true()
	SideMode.data(SideMode.HUNT).free_steps = 0
	GameSettings.full_unlocked = true
	assert_bool(FoeHunt.next_locked()).is_false()
	GameSettings.full_unlocked = false
	r.enabled = false
	assert_bool(FoeHunt.next_locked()).is_false()
	GameSettings.full_unlocked = owned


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
