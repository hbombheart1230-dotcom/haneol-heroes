extends GdUnitTestSuite
## 적장 사냥: 다음 싸움의 적장만 뒤에서 미리 읽는다. 전장은 처음 하나만 (메인 12-24, 이어 싸우기 12-27).

const STAGES := "res://data/stages/%s.tres"


func after_test() -> void:
	FoeHunt.stop()
	SideMode.stop()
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
		var el := ix.element(StringName(id))
		assert_str(el.resource_path if el else "").override_failure_message(id).is_equal(st.element.resource_path if st.element else "")


## 사냥을 시작하고 스무 칸을 짓고 이름을 물어도 전장은 하나도 안 읽는다.
func test_drawing_rungs_reads_no_stage() -> void:
	var before := _alive()
	var hs := _heroes()
	FoeHunt.setup(hs[0], hs, FoeHuntIndex.get_default().stages.keys().map(func(k: String) -> StringName: return StringName(k)), 7)
	for i in 20:
		assert_str(FoeHunt.step_name(i)).is_not_empty()
	assert_array(_alive(before)).is_empty()


## 다음 싸움을 미리 읽어도 전장은 안 올라오고 적장 자료만 쥔다.
func test_reading_ahead_opens_no_stage() -> void:
	var before := _alive()
	var hs := _heroes()
	FoeHunt.setup(hs[0], hs, FoeHuntIndex.get_default().stages.keys().map(func(k: String) -> StringName: return StringName(k)), 11)
	for i in [0, 3, 20]:
		var files := FoeHuntPlan.files(FoeHunt.rung(i))
		FoeHuntAhead.fetch(files)
		for k in 1200:
			if FoeHuntAhead.poll() == 0 and not FoeHuntAhead._then_art:
				break
			await get_tree().process_frame
		for f in files:
			assert_bool(ResourceLoader.has_cached(f)).override_failure_message(f).is_true()
		assert_array(_alive(before)).is_empty()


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
