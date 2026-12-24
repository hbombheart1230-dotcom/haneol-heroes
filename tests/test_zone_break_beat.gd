extends GdUnitTestSuite
## 구역 넘기 '부수는 한 박자' (ZoneHopFxData.break_*, 2026-12-02 사용자 시험판 11): 뛰는 순간 문·금포·거미줄을 부술 때
## 큰 화면 정지(0.12~0.18초)·큰 떨림·큰 소리 — 착지보다 커야 한다. 구역 넘기가 있는 전장 모두.

const BANK := "res://data/audio/sfx_bank.tres"


func _feels() -> Dictionary:
	var out := {}
	for f in DirAccess.get_files_at("res://data/stages"):
		if not f.ends_with(".tres"):
			continue
		var st := load("res://data/stages/" + f) as StageTheme
		if st == null or st.zones.size() < 2:
			continue
		out[f] = st.zone_hop if st.zone_hop else ZoneHop.default_feel()
	return out


func test_break_beat_is_bigger_than_the_landing_everywhere() -> void:
	var feels := _feels()
	assert_int(feels.size()).is_greater_equal(4)
	var bank := load(BANK)
	for f in feels:
		var fx: ZoneHopFxData = (feels[f] as ZoneHopFeel).fx
		assert_object(fx).override_failure_message(f).is_not_null()
		assert_float(fx.break_stop).override_failure_message(f).is_between(0.12, 0.18)
		assert_float(fx.break_stop).override_failure_message(f).is_greater(fx.land_stop)
		assert_float(fx.break_trauma).override_failure_message(f).is_greater(fx.land_trauma)
		assert_float(fx.break_stop_scale).override_failure_message(f).is_less_equal(fx.land_stop_scale)
		assert_int(fx.break_haptic_ms).override_failure_message(f).is_greater(fx.land_haptic_ms)
		assert_bool(fx.break_sfx.is_empty()).override_failure_message(f).is_false()
		for k in fx.break_sfx:
			assert_bool(bank.has(StringName(k))).override_failure_message("%s: %s" % [f, k]).is_true()


## 전장마다 부수는 것이 다르니 소리도 다르게 (한산 난간, 경복궁 금포, 만주 목책 문, 초충도 거미줄).
func test_each_break_has_its_own_sound() -> void:
	var seen := {}
	for f in _feels():
		var key := ",".join((_feels()[f] as ZoneHopFeel).fx.break_sfx)
		assert_bool(seen.has(key)).override_failure_message("%s same as %s" % [f, seen.get(key, "")]).is_false()
		seen[key] = f


## 뛰어오르는 순간(문 부수기와 같은 때) 부른다. 정지 동안엔 새로 읽는 것 없음 (부서진 그림은 데이터에 읽혀 있다).
func test_called_at_the_smash() -> void:
	var src := FileAccess.get_file_as_string("res://scripts/world/zone_hop.gd")
	var i := src.find("_smash_gate(from, exit)")
	assert_int(i).is_greater(0)
	assert_bool(src.substr(i, 120).contains("_fx.break_beat(from, exit, get_tree())")).is_true()
	var fx_src := FileAccess.get_file_as_string("res://scripts/world/zone_hop_fx.gd")
	var b := fx_src.substr(fx_src.find("func break_beat"), 900)
	assert_bool(b.contains("load(")).is_false()
	assert_bool(b.contains("GameTime.stop_world(tree, data.break_stop, data.break_stop_scale, 0.0, true")).is_true()


## Feedback이나 데이터가 없어도 (시험·시뮬) 멈추지 않는다.
func test_missing_pieces_are_safe() -> void:
	ZoneHopFx.new(null).break_beat(Vector2.ZERO, Vector2.UP, get_tree())
	if Feedback.instance == null:
		ZoneHopFx.new(load("res://data/stages/zones/zone_hop_fx.tres")).break_beat(Vector2.ZERO, Vector2.UP, get_tree())
	assert_bool(GameTime.is_stopped()).is_false()
	GameTime.reset()
