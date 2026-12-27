extends GdUnitTestSuite
## 적장 사냥이 끊기지 않고 이어지나 (사용자 12-26 "이어 싸우게", 12-27): 진짜 판으로 싸움을 넘긴다. 장면·영웅은 그대로,
## 앞 적장의 것은 하나도 안 남고, 난이도는 다음 적장부터 바뀐다.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]
const DT := 0.1

var main: Node
var run: FoeHuntRun


func after_test() -> void:
	get_tree().paused = false
	if is_instance_valid(main):
		main.free()
	FoeHunt.stop()
	SideMode.stop()
	CardFree.on = false
	SkillGrowthData.mode = -1  # 지옥까지 간 판이 다음 시험 묶음의 기술 단계로 새지 않게
	SkillGrowthData.top_open = false
	SynergyState.level = 0
	SynergyState.reset()
	GameTime.reset()
	GameSettings.stage_picked = false
	GameSettings.stage_id = &""
	StageShelf._held = null


func _open(at: int) -> void:
	var hs: Array = HEROES.map(func(h: String) -> HeroData: return load("res://data/heroes/%s.tres" % h))
	var have: Array = FoeHuntIndex.get_default().stages.keys().map(func(k: String) -> StringName: return StringName(k))
	FoeHunt.setup(hs[0], hs, have, 11)
	FoeHunt.stage_index = at
	FoeHunt._aim()
	SideMode.active = SideMode.HUNT
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_done = true
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	await get_tree().process_frame
	main.rng.seed = 11  # 패가 돌 때마다 다르게 나오지 않게
	run = FoeHuntRun.of(main)
	assert_object(run).override_failure_message("사냥 판이 열려야 한다").is_not_null()
	run.set_physics_process(false)  # 손으로 굴린다
	main.player.grant_invulnerability(9999.0)


## 그 걸음이 될 때까지 (패는 첫 장). 고른 패 수를 돌려준다.
func _until(step: FoeHuntRun.Step) -> int:
	var picks := 0
	for i in 400:
		if run.step == step and not main.is_choosing():
			return picks
		if main.is_choosing():
			if main.seal_choice.is_open():
				main.seal_choice.pick(0)
				picks += 1
			main.offer_wait = false if not SceneBeat.busy() else main.offer_wait
		else:
			run._physics_process(DT)
		await get_tree().process_frame
	fail("걸음 %s가 안 옴 (지금 %s, 싸움 %d)" % [FoeHuntRun.Step.keys()[step], FoeHuntRun.Step.keys()[run.step], FoeHunt.stage_index])
	return picks


func _foes() -> Array:
	return main.spawner.get_children().filter(func(c: Node) -> bool: return c is Enemy and not c.is_queued_for_deletion() and not (c as Enemy).health.is_dead())


func _all_in() -> void:
	for i in 40:
		if run._queue.is_empty():
			return
		run._physics_process(DT)
		await get_tree().process_frame


func _kill() -> void:
	for e: Enemy in _foes():
		if e.data.is_boss or e.data.boss_feel:
			e.health.kill()


## 이 싸움의 적장이 차례에 적힌 그대로 다 섰나.
func _assert_line_up() -> void:
	var g := FoeHunt.rung(FoeHunt.stage_index)
	var bosses := _foes().filter(func(e: Enemy) -> bool: return e.data.is_boss)
	var why := "싸움 %d %s" % [FoeHunt.stage_index, ", ".join(FoeHuntPlan.names(g))]
	assert_int(bosses.size()).override_failure_message(why).is_equal((g["bosses"] as Array).size())
	assert_int(FoeHunt.commanders_left(main.spawner)).override_failure_message(why).is_equal((g["bosses"] as Array).size() + (g["mids"] as Array).size())
	for e: Enemy in bosses:
		assert_int(e.difficulty_mode).override_failure_message(why).is_equal(int(g["level"]))
		assert_object(e.data.boss_feel.big_beat).override_failure_message(why).is_null()
	assert_int(main.spawner.difficulty_mode).override_failure_message(why).is_equal(int(g["level"]))
	assert_int(main.run_config.difficulty_level).override_failure_message(why).is_equal(int(g["level"]))
	assert_str(String(main.run_config.stage.id)).override_failure_message(why).is_equal(String(g["host"]))


## 처음: 패 네 장 → 중장 하나 → 그 자리에서 패 한 장 → 중장 둘 → 대장. 장면도 영웅도 그대로, 판 시각도 이어진다.
func test_the_run_goes_on_in_the_same_place() -> void:
	await _open(0)
	var hero: Player = main.player
	var ground: Node = main.get_node("Arena")
	assert_int(await _until(FoeHuntRun.Step.FIGHT)).is_equal(FoeHunt.data().start_picks)
	for i in 3:
		await _all_in()
		assert_int(FoeHunt.stage_index).is_equal(i)
		_assert_line_up()
		assert_bool(run.won_stage).is_false()
		var from := hero.global_position
		_kill()
		run._physics_process(DT)
		assert_int(run.step).is_equal(FoeHuntRun.Step.FALL)
		assert_int(FoeHunt.steps_won(null, run.won_stage)).is_equal(i + 1)
		var picks := await _until(FoeHuntRun.Step.REST)
		assert_int(picks).override_failure_message("싸움 %d 뒤 패 %d장" % [i, picks]).is_between(1, 3)  # 한 줄이 먼저 차 남은 단계는 고르기 하나로 돌아온다 (RunOffers): 두 장이 셋이 될 수 있다
		assert_int(FoeHunt.steps_won(null, run.won_stage)).is_equal(i + 1)  # 넘어가도 두 번 세지 않는다
		assert_bool(main.state.is_playing()).is_true()
		assert_bool(get_tree().paused).is_false()
		assert_float(from.distance_to(hero.global_position)).is_less(5.0)
		await _until(FoeHuntRun.Step.FIGHT)
	assert_object(main.player).is_same(hero)
	assert_object(main.get_node("Arena")).is_same(ground)


## 쉬는 동안: 1.5초 뒤에야 다음 적장이 나오고, 그 사이 아무것도 저절로 안 나온다. 화면 밖에서 들어온다.
func test_next_commander_walks_in_after_a_short_rest() -> void:
	await _open(2)
	await _until(FoeHuntRun.Step.REST)
	var t := 0.0
	while run.step == FoeHuntRun.Step.REST and t < 5.0:
		assert_array(_foes()).is_empty()
		run._physics_process(DT)
		t += DT
	assert_float(t).is_equal_approx(FoeHunt.data().rest_time, 0.15)
	var half: Vector2 = main.spawner.view_half()
	var off: Vector2 = _foes()[0].global_position - CameraView.center(get_viewport().get_camera_2d())
	assert_bool(absf(off.x) > half.x or absf(off.y) > half.y or half.x >= INF).override_failure_message("%s 안쪽 %s" % [off, half]).is_true()


## 난이도가 바뀌는 자리: 보통 끝 → 어려움 첫 싸움, 어려움 끝 → 지옥 첫 싸움. 다음 적장부터 바뀌고, 글은 그때 한 번.
func test_the_level_changes_with_the_next_commander() -> void:
	for at in [13, 25]:
		await _open(at)
		await _until(FoeHuntRun.Step.FIGHT)
		await _all_in()
		_assert_line_up()
		assert_float(run.words._level_t).is_greater(100.0)
		_kill()
		run._physics_process(DT)
		assert_int(main.spawner.difficulty_mode).is_equal(int(FoeHunt.rung(at)["level"]))  # 쓰러지는 동안은 그대로
		await _until(FoeHuntRun.Step.REST)
		await _until(FoeHuntRun.Step.FIGHT)
		await _all_in()
		_assert_line_up()
		assert_str(run.words._level).is_equal(["어려움", "지옥"][int(at == 25)])
		var ground := HuntFloorData.of(FoeHunt.rung(at + 1)["host"])  # 바닥도 그 난이도 첫 대장의 전장 바닥으로 (HuntFloor, 12-27)
		await get_tree().create_timer(FoeHunt.data().floor_time + 0.4).timeout  # 스스로 끝나야 한다
		assert_object(main.get_node(^"Arena").get_node_or_null(^"FloorSpread")).is_null()
		assert_str((main.get_node(^"Arena") as Arena).map.texture.resource_path).is_equal(ground.tile)
		run._floor_due = true  # 예고 때문에 밀렸으면 예고가 걷힌 다음 틱에
		EnemyAttack.active_windups = 1
		run._physics_process(DT)
		assert_bool(run._floor_due).is_true()
		EnemyAttack.active_windups = 0
		EnemyAttack.volley_windups = 0
		run._physics_process(DT)
		assert_bool(run._floor_due).is_false()
		assert_object(main.get_node(^"Arena").get_node_or_null(^"FloorSpread")).is_not_null()
		for e: Enemy in _foes():
			if e.data.is_boss:
				assert_int(BossDraw.picks_of(e.data).size()).override_failure_message(String(e.data.id)).is_equal(1 + int(at == 25))
		main.free()
		await get_tree().process_frame


## 앞 적장의 것이 하나도 안 남는다: 화살·장판·표시·부하·예고 셈·영웅에게 걸린 것·정적 값.
func test_nothing_of_the_last_commander_is_left() -> void:
	await _open(26)
	await _until(FoeHuntRun.Step.FIGHT)
	await _all_in()
	var sp: EnemySpawner = main.spawner
	var flag := sp.spawn_at(load("res://data/enemies/waegun_flag.tres"), Vector2(200, 0))
	var made: Array = [flag, EnemyArrow.new(), GroundPatch.new(), TideLinger.new(), Node.new()]
	for n: Node in made.slice(1):
		if n is Node2D:
			(n as Node2D).visible = false  # 자료 없이 세운 껍데기라 그리지 않는다
		sp.add_child(n)
		n.set_process(false)
		n.set_physics_process(false)
	var arrow := EnemyArrow.new()
	main.add_child(arrow)
	arrow.set_physics_process(false)
	EnemyAttack.active_windups = 3
	EnemyAttack.volley_windups = 2
	EnemyLeap.live = 1
	sp._warnings = 2
	var gen := sp.zone_gen
	var floor_was := PhaseLook.current(sp)
	PhaseLook.apply(sp, load("res://data/stages/looks/noryang_dawn.tres"), 0.0)
	_kill()
	run._physics_process(DT)
	assert_int(sp._warnings).is_equal(0)
	assert_int(sp.zone_gen).is_greater(gen)
	assert_bool(arrow.is_queued_for_deletion()).is_true()  # 맞을 수 있는 것은 쓰러진 바로 뒤에
	await _until(FoeHuntRun.Step.REST)
	await get_tree().process_frame
	await get_tree().process_frame
	var left: Array = sp.get_children().filter(func(c: Node) -> bool: return not (c is FoePairs or c is LandingRead))
	assert_array(left).override_failure_message(str(left)).is_empty()
	assert_int(EnemyAttack.active_windups + EnemyAttack.volley_windups + EnemyLeap.live).is_equal(0)
	assert_bool(main.player.hinder.active() or main.player.hinder.locked()).is_false()
	assert_bool(sp.boss_spawned_once).is_false()
	assert_dict(PhaseLook.current(sp)).is_equal(floor_was)
	assert_bool(sp.active).is_true()
	assert_bool(main.has_meta(BossNoCards.SEEN)).is_false()
	assert_int(sp.get_children().filter(func(c: Node) -> bool: return c is FoePairs).size()).is_less_equal(1)


## 부르기: 한 판 내내 한 영웅이고, 대장이 나올 때마다 이미 썼으면 다시 하나.
func test_ally_call_refills_with_every_commander() -> void:
	await _open(2)
	await _until(FoeHuntRun.Step.FIGHT)
	var rules: HomeSummonRules = main.hud.summon_button.rules
	assert_bool(rules.active()).is_true()
	var who := rules.home
	for i in 3:
		assert_int(rules.charges).override_failure_message("싸움 %d" % FoeHunt.stage_index).is_equal(1)
		rules.use()
		_kill()
		run._physics_process(DT)
		await _until(FoeHuntRun.Step.REST)
		await _until(FoeHuntRun.Step.FIGHT)
	assert_object(rules.home).is_same(who)
	assert_object(StageSmarts.current).is_null()
	assert_array(main.spawner.stage_traits).is_empty()


## 영웅이 부른 풀벌레는 치우지 않는다.
func test_the_heros_own_things_stay() -> void:
	var c: SummonCritter = auto_free(SummonCritter.new())
	assert_bool(FoeHuntSweep.keep(c)).is_true()
	assert_bool(FoeHuntSweep.keep(auto_free(Node2D.new()))).is_false()


## 등장 연출이 없다: 큰 띠도, 조작 멈춤도. 이름만 작은 붓글씨로 약 1초.
func test_no_entrance_show() -> void:
	await _open(2)
	await _until(FoeHuntRun.Step.FIGHT)
	var d := FoeHunt.data()
	assert_str(run.words._name).is_equal(" · ".join(FoeHuntPlan.names(run.rung)))
	assert_float(d.name_time).is_equal_approx(1.0, 0.3)
	assert_float(FoeHuntWords.alpha(0.5, d.name_time)).is_equal(1.0)
	assert_float(FoeHuntWords.alpha(d.name_time, d.name_time)).is_equal(0.0)
	var tc: Node = main.get_node_or_null("TouchController")
	if tc:
		assert_bool(tc.is_processing_unhandled_input()).is_true()
