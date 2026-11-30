extends GdUnitTestSuite
## 영웅 고르기 화면 효과 (HeroSelectFx·HeroSelectFeel·HeroSelectAura): 순수 계산, 영웅마다 기운 데이터, 창 없는 시험은 바로 고름.

const FEEL := preload("res://data/ui/hero_select_feel.tres")
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func test_breath_stays_within_amount() -> void:
	for i in 40:
		var s := HeroSelectFx.breath_scale(float(i) * 0.37, 1.0, FEEL)
		assert_float(absf(s - 1.0)).is_less_equal(FEEL.breath_amount + 0.0001)


func test_rnd_is_stable_and_in_range() -> void:
	for i in 30:
		var v := HeroSelectFx.rnd(i, 3)
		assert_float(v).is_between(0.0, 1.0)
		assert_float(HeroSelectFx.rnd(i, 3)).is_equal(v)


func test_flash_peaks_at_flash_at_and_fades() -> void:
	var peak := HeroSelectFx.flash_alpha(FEEL.flash_at, FEEL)
	assert_float(peak).is_equal_approx(FEEL.flash_alpha, 0.001)
	assert_float(HeroSelectFx.flash_alpha(0.0, FEEL)).is_less(peak * 0.3)
	assert_float(HeroSelectFx.flash_alpha(1.0, FEEL)).is_less(0.05)


func test_each_hero_has_own_aura_no_red() -> void:
	var kinds := {}
	for id in HEROES:
		var h := load("res://data/heroes/%s.tres" % id) as HeroData
		assert_object(h.select_aura).is_not_null()
		kinds[h.select_aura.kind] = true
		var c := h.select_aura.color
		assert_bool(c.r > 0.8 and c.g < 0.3 and c.b < 0.3).is_false()  # 붉은 인주는 적 위험 전용
	assert_int(kinds.size()).is_equal(4)  # 영웅마다 다른 모양


func test_headless_pick_is_immediate() -> void:
	var list: Array[HeroData] = [load("res://data/heroes/yi_sun_sin.tres") as HeroData]
	var sel: HeroSelect = auto_free(HeroSelect.new())
	sel.size = Vector2(720, 1280)
	add_child(sel)
	var got: Array[HeroData] = []
	sel.picked.connect(func(h: HeroData) -> void: got.append(h))
	sel.open(list)
	assert_float(sel.pick_progress()).is_equal(-1.0)
	var c := sel.slot_rect(0).get_center()
	sel.handle_touch(0, c, true)
	assert_bool(sel.handle_touch(0, c, false)).is_true()
	assert_int(got.size()).is_equal(1)


## 사용자 2026-11-30 (시험판 6): 영웅 고르기 화면의 도형 효과(물결·번개·빛 글자·꽃잎, 고를 때 터지는 줄)는 끄고 숨쉬기만.
func test_shape_effects_off_breath_on() -> void:
	assert_float(FEEL.aura_alpha).is_equal(0.0)
	assert_int(FEEL.burst_count).is_equal(0)
	assert_float(FEEL.breath_amount).is_greater(0.0)
