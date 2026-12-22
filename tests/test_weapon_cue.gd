extends GdUnitTestSuite
## 받아치기 신호 = 무기 끝 흰 붓 빛살 (12-23): 와키만 먼저 (고리 둘 없음). 창 길이·게이지·휘청 값은 그대로.


func test_only_waki_for_now_and_values_kept() -> void:
	var d := BossCounter.DATA
	assert_array(Array(d.weapon_cue)).is_equal(["waegun_commander"])
	assert_float(d.window).is_equal(0.5)
	assert_float(d.cue_time).is_equal(0.25)
	assert_float(d.chip_frac).is_equal(0.3)


## 신호 자리 = 왼손 부채 (칼끝 띠의 오른손이 아님), 그 뼈가 모델에 있다.
func test_cue_sits_on_the_fan() -> void:
	var c: Dictionary = BladeTrailFx.load_data().enemies["waegun_commander"]["cue"]
	assert_str(String(c["bone"])).is_equal("LeftHand")
	var l := load("res://data/live3d/waegun_commander.tres") as Live3DHeroData
	var m: Node = auto_free((load(l.model_path) as PackedScene).instantiate())
	assert_int((m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).find_bone("LeftHand")).is_greater_equal(0)


## 확 뻗고 (0.06초 안에 다 뻗음) 가늘어지며 사라진다.
func test_flash_opens_fast_then_thins() -> void:
	assert_float(WeaponCueFx.shape(0.0).x).is_equal(0.0)
	assert_float(WeaponCueFx.shape(0.06 / 0.25).x).is_equal_approx(1.0, 0.01)
	assert_float(WeaponCueFx.shape(0.2).y).is_equal(1.0)
	assert_float(WeaponCueFx.shape(1.0).y).is_equal(0.0)


## 목록에 없는 적·빈 적은 예전 고리 (false를 돌려준다).
func test_others_keep_rings() -> void:
	var p: Node2D = auto_free(Node2D.new())
	assert_bool(WeaponCueFx.play(null, p, BossCounter.DATA)).is_false()
