extends GdUnitTestSuite
## 4번 기 모으기 짧게/길게 갈림 (0.4.5 C1·C2, build/plan/charge_options.md 안 나):
## 새 칸은 기본값이 0·빈 값 (예전 그대로), 영웅 넷은 다 모음에만 멈춤·밀기·저음·진동이 붙고, 짧게 쪽 값은 그대로.

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func test_new_fields_default_to_off() -> void:
	var sc := ChargeScaling.new()
	assert_float(sc.full_release_stop).is_equal(0.0)
	assert_float(sc.full_release_kick).is_equal(0.0)
	assert_str(String(sc.full_release_sfx)).is_empty()
	assert_int(sc.full_release_haptic_ms).is_equal(0)
	var md := ChargeMarkerData.new()
	assert_int(md.full_haptic_ms).is_equal(0)


func test_every_hero_has_the_full_release_feel_and_full_haptic() -> void:
	for id: String in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		var sc: ChargeScaling = h.kit.charge.charge_scaling if h.kit and h.kit.charge else null
		assert_object(sc).override_failure_message(id).is_not_null()
		assert_float(sc.full_release_stop).override_failure_message(id).is_between(0.05, 0.12)  # 짧게: 멈춤은 다 모음에만
		assert_float(sc.full_release_kick).override_failure_message(id).is_greater(0.0)
		assert_str(String(sc.full_release_sfx)).override_failure_message(id).is_not_empty()
		assert_int(sc.full_release_haptic_ms).override_failure_message(id).is_greater(0)
		assert_int(h.charge_marker.full_haptic_ms).override_failure_message(id).is_greater(0)


func test_haptic_book_has_both_charge_cues_with_two_choices() -> void:
	var book := HapticPlayer.book()
	for cid: StringName in [&"charge_full", &"charge_release_full"]:
		var c := book.cue(cid)
		assert_object(c).override_failure_message(String(cid)).is_not_null()
		assert_object(c.pattern(1)).is_not_null()
		assert_object(c.pattern(2)).is_not_null()


## 짧게 쪽은 그대로 (사용자 원칙): 순신 해일검기 0.25에서 피해·닿는 거리 시작값이 예전과 같고, 다 모음만 커진다.
func test_short_side_unchanged_full_side_bigger() -> void:
	var h := load("res://data/heroes/yi_sun_sin.tres") as HeroData
	var sk: SkillDef = h.kit.charge
	var sc := sk.charge_scaling
	assert_float(sc.reach.x).is_equal(0.75)  # 짧게 닿는 거리 그대로
	var lo: int = sk.get("min_damage")
	var hi: int = sk.get("max_damage")
	var old := ChargeScaling.new()  # 예전 값 (full_bonus 1.0)
	old.exponent = sc.exponent
	assert_int(sc.damage_at(lo, hi, 0.25)).is_equal(old.damage_at(lo, hi, 0.25))
	assert_int(sc.damage_at(lo, hi, 1.0)).is_greater(old.damage_at(lo, hi, 1.0))
