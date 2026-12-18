extends GdUnitTestSuite
## 4번 기 모으기 짧게/길게 갈림 (0.4.5 C1·C2, build/plan/charge_options.md 안 나 + 통합 검토 B1·B2):
## 새 칸 기본값은 0·빈 값 (예전 그대로). 다 모아 놓을 때만 멈춤·밀기·저음·진동이 붙고, 짧게 놓기와 멈춤 끔(같이 싸우기 도우미)은 그대로.
## 짧게 쪽 값은 그대로 (광개토 중간 마디 벼락 수 포함).

const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func after_test() -> void:
	CastFreezeData.get_default().global_hit_stop = false
	GameTime.reset()


func test_new_fields_default_to_off() -> void:
	var sc := ChargeScaling.new()
	assert_float(sc.full_release_stop).is_equal(0.0)
	assert_float(sc.full_release_kick).is_equal(0.0)
	assert_str(String(sc.full_release_sfx)).is_empty()
	assert_int(sc.full_release_haptic_ms).is_equal(0)
	assert_int(sc.full_count_bonus).is_equal(0)
	assert_int(ChargeMarkerData.new().full_haptic_ms).is_equal(0)


func test_every_hero_has_the_full_release_feel_and_full_haptic() -> void:
	for id: String in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		var sc: ChargeScaling = h.kit.charge.charge_scaling if h.kit and h.kit.charge else null
		assert_object(sc).override_failure_message(id).is_not_null()
		assert_float(sc.full_release_stop).override_failure_message(id).is_between(0.02, 0.12)  # 12-09 맞춤 A5: 광개토·세종·사임당 0.03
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


func _ctx(stop_on: bool) -> SkillContext:
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	var ctx := SkillContext.new()
	ctx.player = p
	ctx.hit_stop_enabled = stop_on
	return ctx


## 실제 ChargeRelease.play: 짧게 놓으면 멈춤이 없고, 다 모으면 멈추며, 멈춤 끔(도우미)이면 다 모아도 판이 안 멈춘다 (B1).
func test_release_stops_only_when_full_and_stop_enabled() -> void:
	var def: SkillDef = (load("res://data/heroes/gwanggaeto.tres") as HeroData).kit.charge
	var dir := Vector2.RIGHT
	GameTime.reset()
	assert_bool(ChargeRelease.play(_ctx(true), def, 0.3, Vector2.ZERO, dir)).is_false()  # 짧게
	assert_bool(GameTime.is_stopped()).is_false()
	GameTime.reset()
	assert_bool(ChargeRelease.play(_ctx(false), def, 1.0, Vector2.ZERO, dir)).is_true()  # 다 모음, 멈춤 끔
	assert_bool(GameTime.is_stopped()).override_failure_message("도우미 다 모음이 판을 멈춤").is_false()
	GameTime.reset()
	assert_bool(ChargeRelease.play(_ctx(true), def, 1.0, Vector2.ZERO, dir)).is_true()  # 다 모음
	assert_bool(GameTime.is_stopped()).is_true()


## 짧게 쪽은 그대로 (사용자 원칙): 순신 0.25 피해·닿는 거리 시작값이 예전과 같고 다 모음만 크다.
## 광개토 벼락은 짧게·중간 마디가 예전 계단(1·3·4)과 같고 다 모음만 6 → 7 (B2).
func test_short_side_unchanged_full_side_bigger() -> void:
	var yi: SkillDef = (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge
	var sc := yi.charge_scaling
	assert_float(sc.reach.x).is_equal(0.75)
	var lo: int = yi.get("min_damage")
	var hi: int = yi.get("max_damage")
	var old := ChargeScaling.new()  # 예전 값 (full_bonus 1.0)
	old.exponent = sc.exponent
	assert_int(sc.damage_at(lo, hi, 0.25)).is_equal(old.damage_at(lo, hi, 0.25))
	assert_int(sc.damage_at(lo, hi, 1.0)).is_greater(old.damage_at(lo, hi, 1.0))
	var gw: SkillDef = (load("res://data/heroes/gwanggaeto.tres") as HeroData).kit.charge
	var counts: Array = []
	for c: float in [0.0, 0.34, 0.67, 1.0]:
		counts.append(gw.call("bolt_count", c))
	assert_array(counts).is_equal([1, 6, 11, 17])  # 사용자 12-07 '빨리 많이': 최대 6 → 16 (+가득 1)


func before_test() -> void:
	CastFreezeData.get_default().global_hit_stop = true  # 이 시험은 화면 전체 멈춤 장치를 본다 (게임 기본은 맞은 적만 멈춤, test_cast_freeze)
