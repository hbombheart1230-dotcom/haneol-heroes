extends "res://tests/lock_app.gd"
## 정식 판 설정 (enabled = true)에서 시험용 문이 하나도 없는지 (12-25).


## 정식 판 모양: 시험용 단추·모두 열기·가짜 구매가 하나도 없다 (디버그가 아니면 켤 길도 없다), 출시 관문은 enabled = true를 본다.
func test_release_shape_has_no_test_doors() -> void:
	_save_all_free()
	GameSettings.test_open_all = true  # 시험판에서 켜 둔 저장이 넘어와도
	GameSettings.fake_store = true
	BossRush.armed = true
	assert_bool(HitRecordLog.force).is_false()  # headless = 정식 판처럼 TestToggles.enabled()가 거짓
	assert_bool(TestToggles.enabled()).is_false()
	for on: bool in [OpenAll.on(), PurchaseLockTest.on(), BossRush.on(), StageSelectRush.shown()]:
		assert_bool(on).is_false()
	assert_str(ReleaseLookMode.badge()).is_empty()
	assert_array(SettingsScreen.rows_for(false)).not_contains([&"stats"])
	assert_bool(GameSettings.dev_stats(true, false)).is_false()
	for allowed: bool in [OpenAll.allowed(false), PurchaseLockTest.allowed(false)]:
		assert_bool(allowed).is_false()
	for play: bool in [false, true]:
		assert_str(PurchaseService.pick_backend(true, false, play)).is_not_equal(PurchaseService.BACKEND_FAKE)
	await _launch()
	_sel().queue_redraw()
	main.settings.open()
	main.settings.handle_touch(0, main.settings.test_rect().get_center(), true)
	main.settings.handle_touch(0, main.settings.test_rect().get_center(), false)
	assert_bool(main.settings.tests.is_open()).is_false()
	main.settings.close()
	assert_int(_sel().what_at(StageSelectRush.rect(_sel()._vp()).get_center())).is_not_equal(-5)
	BossRush.armed = false
	assert_array(Array(ReleaseGate.problems(FullUnlock.rules()))).is_empty()
	var off := FullUnlock.rules().duplicate() as FullUnlockRules
	off.enabled = false
	assert_str(ReleaseGate.problems(off)[0]).contains("enabled=false")
	# 시험을 강제로 켜는 값은 게임 코드 어디서도 켜지 않는다 (도구·시험만)
	assert_array(_who_sets("res://scripts", "HitRecordLog.force = ")).is_empty()
	assert_array(_who_sets("res://scripts", "force = true")).is_empty()


## 시험판(파일 규칙 enabled = false)은 안 사도 끝없는 싸움·적장 사냥까지 모두 열려 있다.
func test_trial_build_locks_nothing() -> void:
	var r := FullUnlock.rules().duplicate() as FullUnlockRules
	r.enabled = false
	FullUnlock.rules_override = r
	for m: StringName in SideMode.ORDER:
		assert_bool(SideMode.locked(m)).is_false()
	assert_bool(FullUnlock.enforcing()).is_false()
	assert_bool(FullUnlock.expedition_locked()).is_false()


func _who_sets(dir: String, text: String) -> Array:
	var out := []
	for d in DirAccess.get_directories_at(dir):
		out.append_array(_who_sets(dir.path_join(d), text))
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd") and FileAccess.get_file_as_string(dir.path_join(f)).contains(text):
			out.append(f)
	return out
