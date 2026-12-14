extends GdUnitTestSuite
## 3D 적 모델 미리 읽기 (EnemySprite3D.warm, 2026-12-02 우두머리 등장 띠 끊김): 판 시작에 그 무대 3D 적 모델을
## 뒤에서 읽어 쥐고, 우두머리가 나올 때는 디스크에서 읽지 않는다 (캐시에서 받음).

const COMMANDER := "res://data/enemies/waegun_commander.tres"
const HANSAN := "res://data/stages/hansan_1592.tres"

var _switch_was: Variant


func before_test() -> void:
	_switch_was = ProjectSettings.get_setting(EnemySprite3D.Switch.SETTING, false)


func after_test() -> void:
	ProjectSettings.set_setting(EnemySprite3D.Switch.SETTING, _switch_was)
	EnemySprite3D.warm([])


func test_stage_candidates_include_the_3d_boss() -> void:
	var st := load(HANSAN) as StageTheme
	var list := StageApply._live_candidates(st)
	assert_bool(list.has(st.boss)).is_true()
	assert_bool(list.all(func(d: Variant) -> bool: return d is EnemyData)).is_true()


func test_warm_holds_the_boss_model_in_cache() -> void:
	var d := load(COMMANDER) as EnemyData
	var path := EnemySprite3D.live_data(d).model_path
	EnemySprite3D.warm([d, null])
	assert_array(EnemySprite3D.warmed()).contains([path])
	var ps := EnemySprite3D._pre.keep(path)
	assert_object(ps).is_instanceof(PackedScene)
	assert_bool(ResourceLoader.has_cached(path)).override_failure_message("쥐고 있으면 캐시에 남아 load가 디스크를 읽지 않는다").is_true()


func test_warm_again_clears_the_old_stage() -> void:
	EnemySprite3D.warm([load(COMMANDER)])
	EnemySprite3D.warm([])
	assert_array(EnemySprite3D.warmed()).is_empty()


func test_warm_with_the_same_models_keeps_what_was_read() -> void:
	if not EnemySprite3D.Switch.enabled():
		return
	var d := load(COMMANDER) as EnemyData
	var path := EnemySprite3D.live_data(d).model_path
	EnemySprite3D.warm([d])
	var first := EnemySprite3D._pre.keep(path)
	EnemySprite3D.warm([d, d.duplicate()])  # begin_run이 같은 무대로 다시 (복사본도 같은 모델)
	assert_object(EnemySprite3D._pre.keep(path)).is_same(first)


func test_nothing_is_warmed_when_3d_is_off() -> void:
	ProjectSettings.set_setting(EnemySprite3D.Switch.SETTING, false)
	EnemySprite3D.warm([load(COMMANDER)])
	assert_array(EnemySprite3D.warmed()).is_empty()


func test_spawn_takes_the_warmed_model_without_reading_disk() -> void:
	if not EnemySprite3D.Switch.enabled():
		return
	var d := load(COMMANDER) as EnemyData
	EnemySprite3D.warm([d])
	var path := EnemySprite3D.live_data(d).model_path
	EnemySprite3D._pre.keep(path)
	var t0 := Time.get_ticks_usec()
	var m: Node3D = (load(EnemySprite3D.RIG_SCRIPT) as GDScript).call("load_model", path)
	var ms := (Time.get_ticks_usec() - t0) / 1000.0
	assert_object(m).is_not_null()
	m.free()
	assert_float(ms).override_failure_message("모델 만들기 %.1fms (읽기 없이 만들기만이면 수 ms)" % ms).is_less(20.0)


func test_warm_also_holds_the_rig_script() -> void:
	ProjectSettings.set_setting(EnemySprite3D.Switch.SETTING, true)  # after_test가 되돌린다
	if not EnemySprite3D.Switch.enabled():
		return  # 3D를 끈 엔진
	EnemySprite3D.warm([load(COMMANDER)])
	var rig := load(EnemySprite3D.RIG_SCRIPT)
	assert_bool(EnemySprite3D._keep.has(rig)).override_failure_message("리그 스크립트를 판 시작에 쥐어 첫 3D 적이 생길 때 디스크를 읽지 않게 (Codex 5251b784)").is_true()


func test_warm_also_holds_the_clip_files() -> void:
	ProjectSettings.set_setting(EnemySprite3D.Switch.SETTING, true)  # after_test가 되돌린다
	if not EnemySprite3D.Switch.enabled():
		return  # 3D를 끈 엔진
	var d := load(COMMANDER) as EnemyData
	EnemySprite3D.warm([d])
	for c in EnemySprite3D.live_data(d).clips:
		var f := String((c as Dictionary).get("file", ""))
		if f != "":
			assert_bool(EnemySprite3D._keep.has(load(f))).override_failure_message("동작 파일 %s를 판 시작에 쥔다" % f).is_true()


## 원정 판에 불려 올 영웅 (첫 부르기 멈칫 12-10): 모델을 같은 예열에 넣고, 리그 일감(jobs)이 생긴다. 3D를 끄면 없음.
func test_summoned_hero_model_is_warmed_with_the_stage() -> void:
	ProjectSettings.set_setting(EnemySprite3D.Switch.SETTING, true)
	var yi := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var l: Live3DHeroData = EnemySprite3D.PV3D.live_data(yi)
	if l == null:
		print("[skip] test_summoned_hero_model_is_warmed_with_the_stage: 순신 3D 모델 없음")  # 모델 파일 빠진 PC
		return
	EnemySprite3D.warm([])
	EnemySprite3D.warm_hero(yi)
	assert_array(EnemySprite3D._pre_hero.pending()).contains([l.model_path])
	assert_object(EnemySprite3D._jobs[0][0]).is_same(l)  # 영웅 리그를 먼저
	EnemySprite3D.warm_hero(null)  # 부를 영웅 없는 판: 쥔 모델을 놓는다
	assert_array(EnemySprite3D._pre_hero.pending()).is_empty()
	ProjectSettings.set_setting(EnemySprite3D.Switch.SETTING, false)
	EnemySprite3D.warm([])
	EnemySprite3D.warm_hero(yi)
	assert_bool(EnemySprite3D._jobs.is_empty()).is_true()
