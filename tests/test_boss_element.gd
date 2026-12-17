extends GdUnitTestSuite
## 대장 원소 (사용자 12-17, 스위치 '대장 원소'): 꼴별 칸 고르기 · 스위치 '지금'이면 꺼짐 · 원소 자국 바꿔 끼우기 · 갈다합 벌 연결.

const GALDAHAP_FX := "res://data/vfx/enemy/galdahap_fx.tres"
const SWITCH := "res://data/vfx/element/element_switch.tres"

var _mode_before: BossElementSwitch.Mode


func before_test() -> void:
	_mode_before = BossElementSwitch.data().mode


func after_test() -> void:
	BossElementSwitch.data().mode = _mode_before


func _fx_with_element() -> EnemyFxSet:
	var fx := EnemyFxSet.new()
	var el := BossElementData.new()
	el.mark_art = ImageTexture.create_from_image(Image.create(8, 8, false, Image.FORMAT_RGBA8))
	el.cues = [FlipbookCue.new()]
	el.props = [ElementPropsData.new()]
	fx.element = el
	return fx


func test_slot_by_kind_and_empty_out_of_range() -> void:
	var el := _fx_with_element().element
	assert_object(el.cue_for(EnemyAttackData.Kind.SLAM)).is_not_null()
	assert_object(el.props_for(EnemyAttackData.Kind.SLAM)).is_not_null()
	assert_object(el.cue_for(EnemyAttackData.Kind.CONE)).is_null()
	assert_object(el.props_for(-1)).is_null()


func test_switch_now_turns_element_off() -> void:
	var fx := _fx_with_element()
	BossElementSwitch.data().mode = BossElementSwitch.Mode.FLIPBOOK
	assert_bool(BossElementFx.on(fx)).is_true()
	BossElementSwitch.data().mode = BossElementSwitch.Mode.PROPS
	assert_bool(BossElementFx.on(fx)).is_true()
	BossElementSwitch.data().mode = BossElementSwitch.Mode.NOW
	assert_bool(BossElementFx.on(fx)).is_false()
	assert_bool(BossElementFx.on(EnemyFxSet.new())).is_false()


func test_mark_swaps_art_only_when_on() -> void:
	var fx := _fx_with_element()
	var m := SkillVfxData.new()
	m.ground_time = 1.3
	BossElementSwitch.data().mode = BossElementSwitch.Mode.PROPS
	var e := BossElementFx.mark(fx, m)
	assert_object(e).is_not_same(m)
	assert_object(e.ground_art).is_same(fx.element.mark_art)
	assert_float(e.ground_time).is_equal_approx(1.3, 0.0001)
	assert_object(BossElementFx.mark(fx, m)).is_same(e)  # 한 번 만들어 둠
	BossElementSwitch.data().mode = BossElementSwitch.Mode.NOW
	assert_object(BossElementFx.mark(fx, m)).is_same(m)
	assert_object(BossElementFx.mark(fx, null)).is_null()


func test_props_span_covers_powder() -> void:
	var p := ElementPropsData.new()
	p.life = 1.0
	p.powder_life = 1.6
	assert_float(p.span()).is_equal_approx(1.6, 0.0001)
	p.powder_count = 0
	assert_float(p.span()).is_equal_approx(1.0, 0.0001)


func test_galdahap_has_snow_on_slam_both_methods() -> void:
	var fx := load(GALDAHAP_FX) as EnemyFxSet
	assert_object(fx.element).is_not_null()
	var slam := EnemyAttackData.Kind.SLAM
	assert_object(fx.element.cue_for(slam)).is_not_null()
	assert_object(fx.element.cue_for(slam).flipbook.atlas).is_not_null()
	assert_object(fx.element.props_for(slam)).is_not_null()
	assert_object(fx.element.props_for(slam).art).is_not_null()
	assert_object(fx.element.mark_art).is_not_null()


func test_switch_resource_and_toggle_listed() -> void:
	assert_object(load(SWITCH) as BossElementSwitch).is_not_null()
	var t := FileAccess.get_file_as_string("res://data/feel/test_toggles.tres")
	assert_str(t).contains("&\"boss_element\"")
	assert_str(t).contains(SWITCH)
