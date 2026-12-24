extends GdUnitTestSuite
## 적장 사냥 (FoeHunt): 칸마다 그 칸의 중장·대장만 남는지, 열두 전장이 섞이고 수가 늘어나는지, 적 성질이 원래 물결 번호로 켜지는지,
## 칸 셈·잠금·이어 가기.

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


## 칸 하나 = 그 칸의 적장만: 대장 칸은 빈 물결 + 제 대장, 중장 칸은 중장 무리 하나 (다른 전장 중장도 같이).
func test_every_stage_makes_a_boss_rung_and_a_mid_rung() -> void:
	var d := FoeHunt.data()
	var guest: EnemyData = load("res://data/enemies/elite_warrior.tres")
	_each(func(st: StageTheme, i: int) -> void:
		var why := String(st.id)
		var b := FoeHuntPlan.stage(st, _boss_rung(st), d, i)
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
		var m := FoeHuntPlan.stage(st, _mid_rung(st, more), d, i)
		assert_int(m.waves.waves.size()).override_failure_message(why).is_equal(1)
		assert_int(m.waves.waves[0].elite_group.size()).override_failure_message(why).is_equal(1 + more.size())
		assert_bool(m.waves.waves[0].elite_last).override_failure_message(why).is_true())


## 졸병도 정예도 없다 (사용자 12-24 "적장전에는 중장·대장만"): 물결에 졸병·대형·정예가 없고, 대장이 부르는 대형도 없다.
func test_only_mids_and_bosses_in_any_rung() -> void:
	var d := FoeHunt.data()
	_each(func(st: StageTheme, i: int) -> void:
		var why := String(st.id)
		for h: StageTheme in [FoeHuntPlan.stage(st, _boss_rung(st), d, i), FoeHuntPlan.stage(st, _mid_rung(st), d, i)]:
			for w in h.waves.waves:
				assert_array(w.enemies).override_failure_message(why).is_empty()
				for e in w.elite_group:
					assert_bool(e.boss_feel != null).override_failure_message("%s %s" % [why, e.id]).is_true()
				assert_array(w.formations).override_failure_message(why).is_empty()
				assert_array(w.smarts_formations).override_failure_message(why).is_empty()
				assert_array(w.formations_at(2)).override_failure_message(why).is_empty()
			assert_object(h.waves.call_formation).override_failure_message(why).is_null()
			var run := WaveRunner.new(h.waves, 0.0)  # 차례 줄에는 중장 무리 자리(null)뿐
			run.tick(0.1, 0, false)
			for q in run._queue:
				assert_object(q).override_failure_message(why).is_null())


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


func test_banner_says_which_step() -> void:
	var st := _stage(&"myeongnyang_1597")
	var h := FoeHuntPlan.stage(st, _mid_rung(st), FoeHunt.data(), 4)
	var b := WaveBanner.new()
	b.request(0, true, h.waves.waves[0])
	assert_str(b.title()).is_equal("중장")
	assert_str(b._note).is_equal("다섯째 적장")
	b.request_clear(0, h.waves.waves[0])
	assert_str(b.title()).is_equal("중장 끝")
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
	FoeHuntPlan.stage(st, _boss_rung(st), FoeHunt.data(), 0)
	FoeHuntPlan.stage(st, _mid_rung(st), FoeHunt.data(), 0)
	assert_int(st.waves.waves.size()).is_equal(6)
	assert_int(st.waves.waves[2].elite_group.size()).is_equal(3)
	assert_int(st.waves.waves[2].number).is_equal(0)
	assert_int(st.zones[0].waves).is_equal(2)
	assert_float(st.waves.wave_clear_heal).is_equal(0.1)


func test_enemies_see_the_original_wave_number() -> void:
	var st := _stage(&"hansan_1592")
	var w := WaveRunner.new(FoeHuntPlan.stage(st, _mid_rung(st), FoeHunt.data(), 0).waves, 0.0)
	assert_int(w.number()).is_equal(0)
	w.tick(0.1, 0, false)
	assert_int(w.number()).is_equal(3)  # 중장 칸 = 셋째 물결
	var b := WaveRunner.new(FoeHuntPlan.stage(st, _boss_rung(st), FoeHunt.data(), 2).waves, 0.0)
	b.jump_to_boss()  # 대장 칸: 빈 물결을 건너 바로 (FoeHuntRun)
	assert_int(b.tick(60.0, 0, false)).is_equal(WaveRunner.Event.BOSS)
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
	FoeHunt.advance({"level": 7})
	GameSettings.stage_id = &"hansan_1592"  # 장면을 새로 열면 저장된 전장이 되돌아온다: 그래도 둘째 칸의 주인 전장
	assert_str(String(RunPick.run_stage_id(null_main()))).is_equal(String(FoeHunt.rung(1)["host"]))
	assert_int(FoeHunt.steps_won(null, false)).is_equal(1)
	assert_str(FoeHunt.step_name(0)).is_equal("%s · 중장" % FoeHuntPlan.tail((first["mids"][0] as EnemyData).display_name))
	assert_bool(FoeHunt.step_name(2).ends_with(" · 대장")).is_true()
	FoeHunt.stop()
	assert_bool(FoeHunt.on()).is_false()


## 늘어나는 차례와 섞기 (사용자 12-24): 중장 하나 → 중장 둘 → 대장 하나 → 대장 + 중장 → 대장 둘 → 대장 둘 + 중장, 그 뒤 그대로.
## 열두 전장을 모두 섞고 (제 전장부터 나오는 차례 없음), 대장 둘 칸에는 혼자만 나오는 대장이 없고 거인은 하나까지.
## 같은 씨앗이면 같은 차례.
func test_ladder_grows_and_mixes_all_twelve() -> void:
	var m := _bare("sejong")
	var d := FoeHunt.data()
	var have := m.stages.map(func(st: StageTheme) -> StringName: return st.id)
	assert_int(have.size()).is_equal(12)
	assert_array(d.ladder).is_equal([Vector2i(0, 1), Vector2i(0, 2), Vector2i(1, 0), Vector2i(1, 1), Vector2i(2, 0), Vector2i(2, 1)])
	assert_int(d.over(5)).is_equal(0)
	assert_int(d.over(8)).is_equal(3)
	for seed_ in [1, 7, 99]:
		assert_bool(FoeHunt.setup(_hero("sejong"), m.heroes, have, seed_)).is_true()
		var bosses_seen := {}
		var mids_seen := {}
		var homes := {}
		for i in 40:
			var g := FoeHunt.rung(i)
			var why := "seed %d 칸 %d" % [seed_, i]
			var bs: Array = g["bosses"]
			var ms: Array = g["mids"]
			assert_int(bs.size()).override_failure_message(why).is_equal(d.shape(i).x)
			assert_int(ms.size()).override_failure_message(why).is_equal(d.shape(i).y)
			var giants := 0
			for k in bs.size():
				var b := FoeHunt.boss_of(bs[k])
				assert_bool(bs.find(bs[k]) == k).override_failure_message(why + " 같은 대장 둘").is_true()
				assert_bool(bs.size() > 1 and d.solo_bosses.has(b)).override_failure_message("%s %s" % [why, b]).is_false()
				giants += 1 if d.giants.has(b) else 0
				bosses_seen[bs[k]] = true
			assert_int(giants).override_failure_message(why).is_less_equal(1)
			for k in ms.size():
				assert_bool(ms.find(ms[k]) == k).override_failure_message(why + " 같은 중장 둘").is_true()
				assert_bool(bs.has(FoeHunt._mid_home[ms[k]])).override_failure_message(why + " 대장과 같은 전장 중장").is_false()
				mids_seen[ms[k]] = true
				homes[FoeHunt._mid_home[ms[k]]] = true
			assert_str(String(g["host"])).override_failure_message(why).is_equal(String(bs[0] if not bs.is_empty() else FoeHunt._mid_home[ms[0]]))
		assert_int(bosses_seen.size()).override_failure_message("seed %d 대장 %d" % [seed_, bosses_seen.size()]).is_greater_equal(9)  # 혼자만 나오는 셋은 한 대장 칸에서만
		assert_int(mids_seen.size()).is_greater_equal(30)
		assert_int(homes.size()).is_equal(12)
		var again := JSON.stringify(FoeHunt.rungs.map(func(g: Dictionary) -> Array: return [g["host"], g["bosses"], (g["mids"] as Array).map(func(e: EnemyData) -> StringName: return e.id)]))
		FoeHunt.setup(_hero("sejong"), m.heroes, have, seed_)
		FoeHunt.rung(39)
		assert_str(JSON.stringify(FoeHunt.rungs.map(func(g: Dictionary) -> Array: return [g["host"], g["bosses"], (g["mids"] as Array).map(func(e: EnemyData) -> StringName: return e.id)]))).is_equal(again)


## 칸 배율: 늘어나는 차례 안은 그대로, 넘은 칸마다 곱으로. 우두머리가 쫓는 속도와 필살에도 닿고, 예고 시간은 안 바뀐다.
func test_rounds_scale_numbers_but_not_warnings() -> void:
	var m := _bare("yi_sun_sin")
	var d := FoeHunt.data()
	FoeHunt.start(m, _hero("yi_sun_sin"))
	assert_dict(FoeHunt.round_mult()).is_empty()
	for sid: StringName in [&"noryang_1598", &"tsushima_1419", &"hansan_1592"]:
		var src := _stage(sid).boss
		var base := StatBands.scaled(src, sid, 0)
		for r in [1, 3]:
			FoeHunt.stage_index = d.ladder.size() - 1 + r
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


func test_free_players_stop_after_the_free_rungs() -> void:
	var r := FullUnlock.rules().duplicate() as FullUnlockRules
	r.enabled = true
	FullUnlock.rules_override = r
	var owned := GameSettings.full_unlocked
	GameSettings.full_unlocked = false
	var free := SideMode.data(SideMode.HUNT).free_steps
	FoeHunt.start(null_main(), _hero("yi_sun_sin"))
	assert_bool(FoeHunt.next_locked()).is_equal(free <= 1)
	FoeHunt.stage_index = free - 1  # 맛보기 마지막 칸
	assert_bool(FoeHunt.next_locked()).is_true()
	GameSettings.full_unlocked = true
	assert_bool(FoeHunt.next_locked()).is_false()
	GameSettings.full_unlocked = false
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
