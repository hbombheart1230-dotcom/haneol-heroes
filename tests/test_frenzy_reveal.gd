extends GdUnitTestSuite
## 광폭 변신 박자 (FrenzyReveal, 사용자 12-21 '계기가 있어야지, 모용희처럼 광폭하면 변하든가'): 소다는 평소 등 배 조각·잉걸 금 없이 시작하고
## 광폭이 켜지면 폭발 → 배 조각 박힘 → 금 번짐 → 광폭 기운 차례. 자료가 없는 적은 예전 그대로.

const SODA := "res://data/enemies/tsushima_pirate_chief.tres"
const SODA_LIVE := "res://data/live3d/tsushima_pirate_chief.tres"
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const Switch := preload("res://scripts/art/live3d/live3d_switch.gd")


func _data() -> FrenzyRevealData:
	return (load(SODA_LIVE) as Live3DHeroData).frenzy_reveal


func test_soda_has_reveal_in_order() -> void:
	var d := _data()
	assert_object(d).is_not_null()
	assert_object(d.blast).is_not_null()
	assert_int(d.blast_slots.size()).is_greater_equal(4)
	assert_int(d.blast.max_count).is_greater_equal(d.blast_slots.size())
	assert_float(d.blast_at).is_less(d.wreck_at)  # 폭발 → 박힘 → 금 → 기운
	assert_float(d.wreck_at).is_less(d.crack_at)
	assert_float(d.crack_at + d.crack_time).is_less_equal(d.aura_at + 0.3)
	assert_float(d.aura_at).is_less_equal(2.0)  # 한 박자 (길게 끌지 않는다)


func test_wreck_hidden_then_pops_in() -> void:
	var d := _data()
	assert_float(FrenzyReveal.wreck_scale(-1.0, d)).is_equal(0.0)  # 평소: 없음
	assert_float(FrenzyReveal.wreck_scale(d.wreck_at - 0.01, d)).is_equal(0.0)
	assert_float(FrenzyReveal.wreck_scale(d.wreck_at + d.wreck_pop * 0.6, d)).is_equal_approx(d.wreck_over, 0.001)  # 꽂히며 넘침
	assert_float(FrenzyReveal.wreck_scale(d.wreck_at + d.wreck_pop, d)).is_equal_approx(1.0, 0.001)
	assert_float(FrenzyReveal.wreck_scale(99.0, d)).is_equal_approx(1.0, 0.001)


func test_cracks_spread_in_turn() -> void:
	var d := _data()
	assert_float(FrenzyReveal.crack_part(-1.0, 0, 8, d)).is_equal(0.0)
	assert_float(FrenzyReveal.crack_part(d.crack_at, 0, 8, d)).is_equal(0.0)
	var mid := d.crack_at + d.crack_time * 0.5
	assert_float(FrenzyReveal.crack_part(mid, 0, 8, d)).is_equal(1.0)  # 첫 금은 다 그어졌고
	assert_float(FrenzyReveal.crack_part(mid, 7, 8, d)).is_equal(0.0)  # 마지막 금은 아직
	for i in 8:
		assert_float(FrenzyReveal.crack_part(d.crack_at + d.crack_time, i, 8, d)).is_equal_approx(1.0, 0.001)


func test_no_data_means_always_shown() -> void:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	assert_float(FrenzyReveal.crack_k(e, 0, 8)).is_equal(1.0)
	assert_bool(FrenzyReveal.aura_ok(e)).is_true()
	assert_object(FrenzyReveal.of(null)).is_null()


func test_live_soda_starts_plain_and_turns_on_frenzy() -> void:
	var was: Variant = ProjectSettings.get_setting(Switch.SETTING, true)
	ProjectSettings.set_setting(Switch.SETTING, true)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(SODA)
	add_child(auto_free(e))
	ProjectSettings.set_setting(Switch.SETTING, was)
	if not e.has_meta(&"live3d_rig"):
		return  # 3D 모델이 없는 판
	var r := FrenzyReveal.of(e)
	assert_object(r).is_not_null()
	assert_int(r.get_index()).is_less(e.sprite.get_index())  # 폭발 획은 몸 그림 뒤
	await get_tree().process_frame
	assert_float(r.t).is_less(0.0)
	assert_bool(r._plates.is_empty()).is_false()
	for p in r._plates:
		assert_bool((p as Node3D).visible).is_false()  # 평소: 배 조각 없음
	assert_float(FrenzyReveal.crack_k(e, 0, 8)).is_equal(0.0)  # 잉걸 금 없음
	assert_bool(FrenzyReveal.aura_ok(e)).is_false()
	e.set_meta(BossFrenzy.META, true)  # 광폭
	r._process(r.data.blast_at + 0.01)
	assert_int(r.strokes.items.size()).is_equal(r.data.blast_slots.size())  # 폭발 먹 번짐 한 번
	for p in r._plates:
		assert_bool((p as Node3D).visible).is_false()
	r._process(r.data.wreck_at + r.data.wreck_pop - r.t)
	for p in r._plates:
		assert_bool((p as Node3D).visible).is_true()
		assert_float((p as Node3D).scale.x).is_equal_approx(1.0, 0.01)
	assert_bool(FrenzyReveal.aura_ok(e)).is_false()
	r._process(r.data.aura_at - r.t + 0.01)
	assert_bool(FrenzyReveal.aura_ok(e)).is_true()
	r._process(r.data.crack_at + r.data.crack_time - r.t + 0.01)  # 금은 기운이 오르는 동안 마저 번진다
	assert_float(FrenzyReveal.crack_k(e, 7, 8)).is_equal_approx(1.0, 0.001)
	assert_int(r.strokes.items.size()).is_less_equal(r.data.blast_slots.size())  # 폭발은 다시 안 난다
