extends GdUnitTestSuite
## 이어 싸우는 적장 사냥에서 변형 고르기 (32의 FormSides + 33의 FoeHuntRun, 통합 12-28): 다음 적장으로 넘어가도 고른 변형은 그대로이고,
## 미룬 변형은 손에 나온 횟수까지 이어진다 — 고르기 몫이 없는 손이 또 열리지 않는다. 난이도가 바뀌는 자리에서도 같다.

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
	SkillGrowthData.mode = -1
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
	main.rng.seed = 11
	run = FoeHuntRun.of(main)
	assert_object(run).is_not_null()
	run.set_physics_process(false)  # 손으로 굴린다
	main.player.grant_invulnerability(9999.0)


## 판을 굴린다: 손이 열리거나 (true) 그 걸음이 될 때까지 (false).
func _roll(step: FoeHuntRun.Step) -> bool:
	for i in 400:
		if main.seal_choice.is_open():
			return true
		if run.step == step and not main.is_choosing():
			return false
		if not main.is_choosing():
			run._physics_process(DT)
		await get_tree().process_frame
	fail("걸음 %s가 안 옴 (지금 %s)" % [FoeHuntRun.Step.keys()[step], FoeHuntRun.Step.keys()[run.step]])
	return false


## 손을 거치지 않고 한 기술의 두 줄을 끝까지 입힌다.
func _fill(slot: StringName) -> void:
	for u: UpgradeDef in main.build.hero.upgrade_pool.upgrades:
		if u.weight > 0.0 and u.row in [&"wide", &"many"] and u.mods[0].target == slot:
			while int(main.progress.stacks.get(u.id, 0)) < SkillRows.full():
				main.build.apply(u)
				main.progress.stacks[u.id] = int(main.progress.stacks.get(u.id, 0)) + 1


func _is_forms(slot: StringName) -> bool:
	var h: Array[UpgradeDef] = main.seal_choice.choices
	return h.size() >= 2 and h[0].side == &"sweep" and h[1].side == &"focus" and h[0].form_of == slot and h[1].form_of == slot


func _no_shares() -> void:
	main.break_picks = 0
	main.major_pending = 0
	main.levels.gains = [] as Array[int]


func _state() -> Array:
	var b: RunBuild = main.build
	return [b.picked.duplicate(), b.order.duplicate(), b.form_taken.duplicate(), b.form_shown.duplicate(), b.pending_forms.duplicate(), main.progress.stacks.duplicate()]


func test_the_choice_and_the_count_go_on_to_the_next_commander() -> void:
	for at in [1, 13]:  # 보통 안에서 · 보통에서 어려움으로
		await _open(at)
		while await _roll(FoeHuntRun.Step.FIGHT):  # 판 처음 패
			main.seal_choice._take(main.seal_choice.choices[0])
		for i in 40:
			if run._queue.is_empty():
				break
			run._physics_process(DT)
			await get_tree().process_frame
		_fill(&"tap")
		_fill(&"dash")
		var build: RunBuild = main.build
		assert_array(build.pending_forms).contains([&"tap", &"dash"])
		for e: Node in main.spawner.get_children():
			if e is Enemy and ((e as Enemy).data.is_boss or (e as Enemy).data.boss_feel):
				(e as Enemy).health.kill()
		assert_bool(await _roll(FoeHuntRun.Step.REST)).is_true()  # 쓰러진 자리에서 변형 손
		assert_bool(_is_forms(&"tap")).is_true()
		var form: UpgradeDef = main.seal_choice.choices[1]
		main.seal_choice._take(form)
		assert_bool(_is_forms(&"dash")).is_true()
		_no_shares()
		main.seal_choice._take(main.seal_choice.choices[2])  # 내닫기 변형은 미룬다
		assert_bool(main.is_choosing()).is_false()
		var had := _state()
		assert_str(String(build.form_taken[&"tap"])).is_equal(String(form.id))
		assert_int(int(build.form_shown[&"dash"])).is_equal(1)

		assert_bool(await _roll(FoeHuntRun.Step.REST)).is_false()  # 다음 적장으로
		assert_int(FoeHunt.stage_index).is_equal(at + 1)
		assert_int(main.run_config.difficulty_level).is_equal(int(FoeHunt.rung(at + 1)["level"]))
		assert_object(main.build).is_same(build)
		assert_array(_state()).override_failure_message("싸움 %d 뒤" % at).is_equal(had)
		assert_str(String(FormSides.owed(build))).is_equal("")
		_no_shares()
		main._offer_next()
		assert_bool(main.is_choosing()).is_false()  # 몫 없는 손은 다시 안 열린다
		main.levels.gains = [1] as Array[int]
		main.break_picks = 1
		main._offer_next()
		assert_bool(_is_forms(&"dash")).is_true()  # 둘째 번은 평소 몫으로
		main.free()
		get_tree().paused = false
		await get_tree().process_frame
