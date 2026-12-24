extends GdUnitTestSuite
## 12-23 사용자 "기꺾 12배는 너무 심해, 줄여", "와키 깃발 피통도 줄이고": 그로기 × 1.5 (평소 × .25의 6배)·상한 20%
## (구루시마 × 1.5·12%는 그대로, 3.2초 그대로), 와키가 꽂은 군기만 체력 × .16 (150 → 24 = 평타 두세 방, 사용자 12-24; 다른 전장 군기는 그대로).

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const FLAG := preload("res://data/enemies/waegun_flag.tres")
const WAKI_FRAME := preload("res://data/combat/boss_frame_vfast.tres")


func test_groggy_numbers_on_all_twelve() -> void:
	for sid: String in DodgeBuild.STAGES:
		var st := DodgeBuild.stage(sid)
		var f := DodgeBuild.boss(st, DodgeBuild.home_of(st.id), 0).boss_feel.frame
		var kuru := sid == "myeongnyang_1597"
		assert_float(f.groggy_mult).override_failure_message(sid).is_equal_approx(1.5, 0.001)
		assert_float(f.groggy_cap).override_failure_message(sid).is_equal_approx(0.12 if kuru else 0.2, 0.001)
		assert_float(f.groggy_time).override_failure_message(sid).is_equal_approx(3.2, 0.001)
		assert_float(f.armor).override_failure_message(sid).is_equal_approx(0.4 if kuru else 0.25, 0.001)  # 평소 배율은 그대로


func test_waki_flag_hp_24_others_150() -> void:
	assert_int(FLAG.max_hp).is_equal(150)  # 군기 자료는 그대로 (부제독 등 다른 전장)
	assert_float(WAKI_FRAME.flag_hp_mult).is_equal_approx(0.16, 0.001)
	assert_float(WAKI_FRAME.flag_far_px).is_greater(0.0)  # 멀리 여럿 길이 켜져야 배율이 먹는다
	var w: Enemy = auto_free(ENEMY_SCENE.instantiate())
	w.data = FLAG
	add_child(w)
	w.set_physics_process(false)
	assert_int(w.health.max).is_equal(150)
	BossFlagFar.sturdy(w, WAKI_FRAME.flag_hp_mult)
	assert_int(w.health.max).is_equal(24)
	assert_int(w.health.current).is_equal(24)
	BossFlagFar.sturdy(w, 1.0)
	BossFlagFar.sturdy(w, 0.0)  # 0 이하·1은 그대로
	assert_int(w.health.max).is_equal(24)
	BossFlagFar.sturdy(w, 2.0)
	assert_int(w.health.max).is_equal(48)


## 12-24 사용자 "평타 두세 방": 네 영웅의 기본 공격 (맨몸)으로 두 번이나 세 번이면 꺾인다.
func test_waki_flag_falls_in_two_or_three_basic_hits() -> void:
	var hp := maxi(roundi(FLAG.max_hp * WAKI_FRAME.flag_hp_mult), 1)
	for id in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		var a: Resource = (load("res://data/heroes/%s.tres" % id) as HeroData).attack
		for dmg: int in ([int(a.get("ranged_damage"))] if not a.get("use_melee") else [int(a.get("melee_damage")), int(a.get("ranged_damage"))]):
			assert_int(ceili(float(hp) / dmg)).override_failure_message("%s %d" % [id, dmg]).is_between(2, 3)
