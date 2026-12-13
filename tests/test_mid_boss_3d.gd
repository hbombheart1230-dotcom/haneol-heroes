extends GdUnitTestSuite
## 한산 중간 우두머리 실시간 3D (사용자 12-13 "추천": 중간 = 3D, 잡몹·정예 = 다시 굽기): 와타나베·마나베·북잡이가 대장과 같은
## live3d 길로, 공격은 3D 휘두름(l1_attack, strike_i), 화면 늘림 1.25 이하의 고해상. 시험 스위치 '중간 우두머리 그림'이 구운 그림이면 끔.

## 적 → 고해상 render_scale (S20 늘림 1.24~1.25, 크기 기준표 120 → 중장 조금 크게 130 = 자료 값 × 1.08, 12-13).
const MIDS := {
	"res://data/enemies/waegun_elite.tres": 3.09375,
	"res://data/enemies/waegun_gunner_captain.tres": 3.0625,
	"res://data/enemies/waegun_drummer.tres": 3.125,
}
const BOSS := "res://data/enemies/waegun_commander.tres"


func after_test() -> void:
	HitRecordLog.force = false
	GameSettings.test_toggles.erase("mid_boss_art")
	TestToggles.restore_all()


func test_hansan_mids_are_live3d_at_hires() -> void:
	for path: String in MIDS:
		var e: EnemyData = load(path)
		assert_bool(MidBossArt.is_mid(e)).override_failure_message(path).is_true()
		var d := EnemySprite3D.live_data(e)
		assert_object(d).override_failure_message(path).is_not_null()
		assert_bool(ResourceLoader.exists(d.model_path)).is_true()
		assert_float(d.render_scale).override_failure_message(path).is_equal(MIDS[path])


## 공격 (돌진 말고) 모두 3D 휘두름 동작, 그 동작은 맞닿는 칸(strike_i)이 있다.
func test_attacks_use_live_swing() -> void:
	for path: String in MIDS:
		var e: EnemyData = load(path)
		var d := EnemySprite3D.live_data(e)
		var c := d.clip("l1_attack")
		assert_bool(c.is_empty()).override_failure_message(path).is_false()
		assert_int(int(c.get("strike_i", -1))).is_equal(4)
		var n := 0
		for a: EnemyAttackData in (e.patterns if not e.patterns.is_empty() else [e.attack]):
			if a.kind == EnemyAttackData.Kind.CHARGE:
				continue
			assert_str(String(a.live_anim)).override_failure_message("%s %s" % [path, a.anim]).is_equal("l1_attack")
			n += 1
		assert_int(n).is_greater(0)


## 잡몹(철포병·졸병)은 구운 그림 그대로 (같은 모델을 써도 설정 파일이 없다).
func test_grunts_stay_baked() -> void:
	for id in ["waegun_gunner", "waegun_soldier", "waegun_heavy"]:
		assert_object(EnemySprite3D.live_data(load("res://data/enemies/%s.tres" % id))).is_null()


## 북잡이: 북(몸)·북채 둘(두 손뼈)이 3D 모델에 붙어 있다 (굽기와 같은 뼈 소품).
func test_drummer_model_carries_drum_and_sticks() -> void:
	var d := EnemySprite3D.live_data(load("res://data/enemies/waegun_drummer.tres"))
	var model: Node = auto_free((load(d.model_path) as PackedScene).instantiate())
	var bones := model.find_children("*", "BoneAttachment3D", true, false).map(func(b: Node) -> String: return String((b as BoneAttachment3D).bone_name))
	bones.sort()
	assert_array(bones).is_equal(["Hips", "LeftHand", "RightHand"])


## 스위치 '구운 그림': 중간 우두머리는 3D 끔, 대장은 그대로 3D.
func test_switch_baked_turns_mids_off_only() -> void:
	HitRecordLog.force = true
	GameSettings.test_toggles["mid_boss_art"] = 1
	TestToggles.apply()
	for path: String in MIDS:
		assert_object(EnemySprite3D.live_data(load(path))).override_failure_message(path).is_null()
	assert_object(EnemySprite3D.live_data(load(BOSS))).is_not_null()
	GameSettings.test_toggles["mid_boss_art"] = 0
	TestToggles.apply()
	assert_object(EnemySprite3D.live_data(load(MIDS.keys()[0]))).is_not_null()


## 설정의 모든 동작이 실제 파일을 가리킨다 (빈 file이면 그 동작이 3D로 안 나온다, 클라우드 검토 12-13).
func test_every_clip_file_exists() -> void:
	for path: String in MIDS:
		var d := EnemySprite3D.live_data(load(path))
		for c: Dictionary in d.clips:
			var f := String(c.get("file", ""))
			assert_str(f).override_failure_message("%s %s" % [path, c["key"]]).is_not_empty()
			assert_bool(ResourceLoader.exists(f)).override_failure_message(f).is_true()
