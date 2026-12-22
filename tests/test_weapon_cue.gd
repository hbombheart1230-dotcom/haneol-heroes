extends GdUnitTestSuite
## 받아치기 신호 = 무기 끝 한지빛 빛살 (12-23 사용자 '추천'): 받아칠 수 있는 열두 대장 모두, 고리 없음. 창 길이·게이지·휘청 값은 그대로.

const BOSSES := ["boss_general", "cc_frog", "chochungdo2_mantis", "four_garrisons_chief", "jurchen_chieftain", "mukpodo_squirrel",
	"myeongnyang_kurushima", "noryang_shimazu", "silla_relief_chief", "tsushima_pirate_chief", "waegun_commander", "yodong_murongxi"]


func test_values_kept() -> void:
	var d := BossCounter.DATA
	assert_float(d.window).is_equal(0.5)
	assert_float(d.cue_time).is_equal(0.25)
	assert_float(d.chip_frac).is_equal(0.3)
	for p in d.get_property_list():
		assert_str(String(p["name"])).not_contains("ring")


## 받아칠 수 있는 적은 이 열둘이고, 신호 자리의 뼈가 그 모델에 있다 (새 적에 신호를 달면 여기서 자리를 확인).
func test_every_counterable_boss_has_a_real_bone() -> void:
	var seen: Array[String] = []
	for f in DirAccess.get_files_at("res://data/enemies"):
		f = f.trim_suffix(".remap")
		if not f.ends_with(".tres") or not FileAccess.get_file_as_string("res://data/enemies/" + f).contains("counter_cue = true"):
			continue
		var id := f.trim_suffix(".tres")
		seen.append(id)
		var l := load("res://data/live3d/%s.tres" % id) as Live3DHeroData
		assert_object(l).override_failure_message(id).is_not_null()
		var m: Node = (load(l.model_path) as PackedScene).instantiate()
		var c := WeaponCueFx.spot(id, BossCounter.DATA)
		assert_int((m.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D).find_bone(String(c["bone"]))) \
				.override_failure_message("%s %s" % [id, c]).is_greater_equal(0)
		m.free()
	seen.sort()
	assert_array(seen).is_equal(BOSSES)


## 와키는 왼손 부채.
func test_waki_cue_sits_on_the_fan() -> void:
	assert_str(String(WeaponCueFx.spot("waegun_commander", BossCounter.DATA)["bone"])).is_equal("LeftHand")


## 몸에 비례하되 상한·하한.
func test_size_follows_body_with_limits() -> void:
	var d := BossCounter.DATA
	assert_float(WeaponCueFx.size_of(10.0, d).x).is_equal(d.weapon_cue_min)
	assert_float(WeaponCueFx.size_of(60.0, d).x).is_between(d.weapon_cue_min + 1.0, d.weapon_cue_max - 1.0)
	assert_float(WeaponCueFx.size_of(300.0, d).x).is_equal(d.weapon_cue_max)
	assert_float(d.weapon_cue_max).is_less_equal(280.0)


## 확 뻗고 (0.06초 안에 다 뻗음) 가늘어지며 사라진다.
func test_flash_opens_fast_then_thins() -> void:
	assert_float(WeaponCueFx.shape(0.0).x).is_equal(0.0)
	assert_float(WeaponCueFx.shape(0.06 / 0.25).x).is_equal_approx(1.0, 0.01)
	assert_float(WeaponCueFx.shape(0.2).y).is_equal(1.0)
	assert_float(WeaponCueFx.shape(1.0).y).is_equal(0.0)


func test_null_enemy_draws_nothing() -> void:
	assert_object(WeaponCueFx.play(null, auto_free(Node2D.new()), BossCounter.DATA)).is_null()
