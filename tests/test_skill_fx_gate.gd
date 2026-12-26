extends GdUnitTestSuite
## 큰 연출이 열리는 단계 (사용자 12-15 '가', SkillFxGate): 0단계 기술은 컷인·징·큰북 소리 층이 없고 3단계에서 켜진다.
## 광개토 정복자의 일격: 컷인·징 3단계, 도장 2단계. 판정 수치는 그대로.

const HEROES := ["yi_sun_sin", "sejong", "gwanggaeto", "shin_saimdang"]
## 3단계급 소리 (징·큰북·큰 북 울림): 0~1단계 발동·내리꽂기에 나오면 안 된다.
const BIG_SFX: Array[StringName] = [&"gugak_jing", &"gugak_big", &"gugak_kill"]
const LV0 := 0
const LV1 := 1
const LV2 := 3
const LV3 := 6

var _top_open := false
var _mode := -1


func before_test() -> void:
	_top_open = SkillGrowthData.top_open
	_mode = SkillGrowthData.mode
	SkillGrowthData.top_open = true
	SkillGrowthData.mode = -1
	SkillCutin.reset()


func after_test() -> void:
	SkillGrowthData.top_open = _top_open
	SkillGrowthData.mode = _mode
	SkillCutin.reset()


func _skills(id: String) -> Array[SkillDef]:
	var h: HeroData = load("res://data/heroes/%s.tres" % id)
	var out: Array[SkillDef] = [h.kit.tap, h.kit.dash, h.kit.charge, h.kit.counter]
	return out


func _at(d: SkillDef, level: int) -> SkillDef:
	var c := d.duplicate() as SkillDef
	c.vfx_level = level
	return c


func _conq() -> ConquerorSkill:
	var h: HeroData = load("res://data/heroes/gwanggaeto.tres")
	return h.kit.counter as ConquerorSkill


func test_conqueror_cutin_and_jing_from_stage3() -> void:
	var c := _conq()
	assert_int(c.cutin_from_stage).is_equal(3)
	for lv in [LV0, LV1, LV2]:
		assert_bool(SkillFxGate.cutin(_at(c, lv))).override_failure_message("lv %d" % lv).is_false()
		assert_array(SkillFxGate.cast_layers(_at(c, lv))).is_empty()
	assert_bool(SkillFxGate.cutin(_at(c, LV3))).is_true()
	assert_array(SkillFxGate.cast_layers(_at(c, LV3))).contains_exactly([&"gugak_jing"])
	assert_str(String(SkillFxGate.impact_sound(_at(c, LV0)))).is_equal("gugak_buk")  # 내리꽂는 북은 그대로


## 옥새는 정복자 패 첫 장부터 (사용자 12-26 "정복자에 옥새 안보이는데?"), 0장은 없음.
func test_conqueror_stamp_from_the_first_card() -> void:
	var c := _conq()
	assert_int(c.stamp_from_stage).is_equal(1)
	assert_bool(SkillFxGate.open(_at(c, LV0), c.stamp_from_stage)).is_false()
	assert_bool(SkillFxGate.open(_at(c, LV1), c.stamp_from_stage)).is_true()
	for one: int in [SkillRows.level_for(1, 0), SkillRows.level_for(0, 1)]:
		assert_bool(SkillFxGate.open(_at(c, one), c.stamp_from_stage)).is_true()


func test_conqueror_numbers_unchanged() -> void:
	var c := _conq()
	assert_float(c.radius).is_equal(250.0)
	assert_int(c.damage).is_equal(70)
	assert_float(c.stun_time).is_equal(1.2)
	assert_bool(c.cutin).is_true()


## 네 영웅 모든 기술: 0·1단계엔 컷인·큰 소리 없음, 3단계엔 데이터의 소리가 모두 나온다.
func test_no_big_fx_at_start_all_heroes() -> void:
	for id in HEROES:
		for s in _skills(id):
			for lv in [LV0, LV1]:
				var d := _at(s, lv)
				var tag := "%s %s lv%d" % [id, s.id, lv]
				assert_bool(SkillFxGate.cutin(d)).override_failure_message(tag).is_false()
				for k in SkillFxGate.cast_layers(d):
					assert_bool(BIG_SFX.has(k)).override_failure_message("%s layer %s" % [tag, k]).is_false()
				assert_bool(BIG_SFX.has(SkillFxGate.impact_sound(d))).override_failure_message(tag + " impact").is_false()
			var top := _at(s, LV3)
			assert_array(SkillFxGate.cast_layers(top)).override_failure_message("%s %s" % [id, s.id]).is_equal(s.sfx_layers)
			assert_str(String(SkillFxGate.impact_sound(top))).is_equal(String(s.impact_sfx))
			assert_bool(SkillFxGate.cutin(top)).is_equal(s.cutin)


func test_gate_defaults_and_non_growth() -> void:
	var d := SkillDef.new()
	d.cutin = true
	d.sfx_layers = [&"gugak_jing", &"gugak_buk"]
	d.impact_sfx = &"gugak_big"
	assert_bool(SkillFxGate.cutin(d)).is_true()  # 0 = 처음부터
	assert_array(SkillFxGate.cast_layers(d)).is_equal(d.sfx_layers)
	d.cutin_from_stage = 3
	d.sfx_layer_stages = PackedInt32Array([3])  # 짧으면 남은 칸은 0
	d.impact_sfx_from_stage = 3
	assert_bool(SkillFxGate.cutin(d)).is_true()  # 성장 안 쓰는 기술은 늘 열림
	d.growth = true
	assert_bool(SkillFxGate.cutin(d)).is_false()
	assert_array(SkillFxGate.cast_layers(d)).contains_exactly([&"gugak_buk"])
	assert_str(String(SkillFxGate.impact_sound(d))).is_empty()
	assert_bool(SkillFxGate.open(null, 0)).is_false()


func test_on_cast_no_cutin_at_stage0() -> void:
	SkillStageFx.on_cast(get_tree(), _at(_conq(), LV0), load("res://data/heroes/gwanggaeto.tres"))
	var root := get_tree().current_scene if get_tree().current_scene else get_tree().root
	for c in root.get_children():
		assert_bool(c is SkillCutin).is_false()
