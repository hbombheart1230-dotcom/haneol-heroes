extends GdUnitTestSuite
## 적장 사냥: 다음 전장 하나만 뒤에서 미리 읽고, 넘어가면 앞의 것을 놓는다 (메인 12-24, 전장을 하나씩 읽게 된 29).

const STAGES := "res://data/stages/%s.tres"


func after_test() -> void:
	FoeHunt.stop()
	SideMode.stop()
	FoeHuntRun.reload = Callable()
	CardFree.on = false
	SynergyState.reset()
	get_tree().paused = false
	GameTime.reset()
	GameSettings.stage_picked = false
	GameSettings.stage_id = &""
	StageShelf._held = null


func _heroes() -> Array:
	return ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"].map(func(h: String) -> HeroData: return load("res://data/heroes/%s.tres" % h))


## 지금 메모리에 있는 주인 전장들. 시험 앞에 이미 있던 것 (다른 묶음이 쥔 것)은 뺀다.
func _alive(before: Array = []) -> Array:
	return FoeHuntIndex.get_default().stages.keys().filter(func(k: String) -> bool: return ResourceLoader.has_cached(STAGES % k) and not before.has(k))


## 목차가 전장과 같다 (전장의 대장·중장·이름을 바꾸고 목차를 안 바꾸면 여기서 잡힌다).
func test_index_matches_the_stages() -> void:
	var ix := FoeHuntIndex.get_default()
	assert_int(ix.stages.size()).is_equal(12)
	for id: String in ix.stages:
		var st := FoeHuntPlan.theme(StringName(id))
		assert_bool(FoeHuntPlan.usable(st)).override_failure_message(id).is_true()
		assert_str(ix.boss_path(id)).is_equal(st.boss.resource_path)
		assert_str(ix.boss_name(id)).is_equal(st.boss.display_name)
		var ms := FoeHuntPlan.mids_of(st)
		assert_array(Array(ix.mids(id))).override_failure_message(id).is_equal(ms.map(func(e: EnemyData) -> String: return e.resource_path))
		for e in ms:
			assert_str(ix.mid_name(e.resource_path)).is_equal(e.display_name)


## 사냥을 시작하고 스무 칸을 짓고 이름을 물어도 전장은 하나도 안 읽는다.
func test_drawing_rungs_reads_no_stage() -> void:
	var before := _alive()
	var hs := _heroes()
	FoeHunt.setup(hs[0], hs, FoeHuntIndex.get_default().stages.keys().map(func(k: String) -> StringName: return StringName(k)), 7)
	for i in 20:
		assert_str(FoeHunt.step_name(i)).is_not_empty()
	assert_array(_alive(before)).is_empty()


func _read_ahead() -> void:
	for i in 1200:
		if FoeHuntAhead.poll() == 0 and not FoeHuntAhead._then_art:
			return
		await get_tree().process_frame
	fail("미리 읽기가 안 끝난다")


## 진짜 판으로 다섯 칸을 넘어가 본다: 넘어가기 전에 다음 전장이 올라와 있고, 전장은 늘 둘까지다.
func test_never_three_stages_in_memory() -> void:
	SheetPreload.stage(null)
	StageShelf._held = null
	var before := _alive()
	var hs := _heroes()
	FoeHunt.setup(hs[0], hs, FoeHuntIndex.get_default().stages.keys().map(func(k: String) -> StringName: return StringName(k)), 11)
	FoeHunt.difficulty_id = &"normal"
	SideMode.active = SideMode.HUNT
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.hero_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_done = true
	GameSettings.save_settings()
	for i in 5:
		FoeHunt._aim()
		var main: Node = load("res://scenes/main.tscn").instantiate()
		add_child(main)
		await get_tree().process_frame
		assert_object(FoeHuntRun.of(main)).override_failure_message("사냥 판이 열려야 한다").is_not_null()
		assert_int(_alive(before).size()).override_failure_message("칸 %d 시작: %s" % [i, _alive(before)]).is_less_equal(2)
		FoeHuntAhead.fetch(FoeHuntPlan.files(FoeHunt.rung(i + 1)))
		await _read_ahead()
		var next := String(FoeHunt.rung(i + 1)["host"])
		assert_bool(ResourceLoader.has_cached(STAGES % next)).override_failure_message("칸 %d: 다음 전장 %s를 못 읽었다" % [i, next]).is_true()
		assert_int(_alive(before).size()).override_failure_message("칸 %d 미리 읽은 뒤: %s" % [i, _alive(before)]).is_less_equal(2)
		main.free()
		await get_tree().process_frame
		FoeHunt.advance({})


## 읽는 도중에 사냥이 끝나도 엔진에 남지 않는다.
func test_stopping_midway_leaves_nothing() -> void:
	var before := _alive()
	if before.has("tsushima_1419"):
		return  # 다른 묶음이 쥐고 있으면 볼 수 없다
	FoeHuntAhead.fetch(PackedStringArray([STAGES % "tsushima_1419"]))
	FoeHuntAhead.clear()
	for i in 600:
		if FoeHuntAhead._asked.is_empty():
			break
		await get_tree().process_frame
	await get_tree().process_frame
	assert_int(FoeHuntAhead._asked.size()).is_equal(0)
	assert_bool(ResourceLoader.has_cached(STAGES % "tsushima_1419")).is_false()
