extends GdUnitTestSuite
## 사임당 발묵 '넓게 번짐' (사용자 2026-12-05 안 나): 웅덩이가 3초 동안 넓어지고 느려짐이 강해지며, 끝에 꽃이 '팍' 지며 한 번 맞힌다.
## 딜 숫자 그대로: 웅덩이 하나가 한 적에게 주는 합(틱 × 횟수 + 마무리)은 예전(틱 5 × 8 = 40)과 같다.


func _skill() -> InkBleedSkill:
	return (load("res://data/heroes/shin_saimdang.tres") as HeroData).kit.dash as InkBleedSkill


func test_total_damage_per_pool_unchanged() -> void:
	var s := _skill()
	var ticks := ceili(s.duration / s.interval)  # 첫 틱은 놓는 순간
	assert_int(ticks * s.damage + s.finale_damage).is_equal(ticks * 5)
	assert_int(s.finale_damage).is_greater(s.damage)


func test_pool_grows_and_slow_deepens() -> void:
	var s := _skill()
	assert_float(s.grow_to).is_greater(s.grow_from)
	assert_float(s.slow_start).is_greater(s.slow_factor)
	var z := DamageZone.new()
	z.radius = 50.0
	z.radius_end = 110.0
	z.slow_factor = 0.8
	z.slow_end = 0.4
	z.duration = 3.0
	z.damage = 0
	add_child(auto_free(z))
	assert_float(z.cur_radius()).is_equal_approx(50.0, 0.01)
	z._age = 1.5
	assert_float(z.cur_radius()).is_equal_approx(80.0, 0.01)
	assert_float(z.cur_slow()).is_equal_approx(0.6, 0.01)


func test_on_end_called_once() -> void:
	var n := [0]
	var z := DamageZone.new()
	z.duration = 0.05
	z.damage = 0
	z.on_end = func(_z: DamageZone) -> void: n[0] += 1
	add_child(z)
	for i in 10:
		if is_instance_valid(z):
			z._physics_process(1.0 / 60.0)
	assert_int(n[0]).is_equal(1)


func test_finale_art_is_brush_and_not_red() -> void:
	var s := _skill()
	assert_object(s.finale_vfx).is_not_null()
	assert_object(s.finale_vfx.decal).is_not_null()
	assert_float(s.finale_vfx.color.r - maxf(s.finale_vfx.color.g, s.finale_vfx.color.b)).is_less(0.3)


## 검토 반영: 마무리가 있으면 마지막 틱은 '큰 한 번'이 아니다 (멈춤 두 번 방지), 마무리는 적마다 한 번, 멈춤은 맞힌 웅덩이에서.
func test_review_fixes_in_source() -> void:
	var dz := FileAccess.get_file_as_string("res://scripts/combat/damage_zone.gd")
	assert_bool(dz.contains("not on_end.is_valid()")).is_true()
	var ib := FileAccess.get_file_as_string("res://scripts/heroes/shin_saimdang/ink_bleed_skill.gd")
	assert_bool(ib.contains("done.has(id)")).is_true()
	assert_bool(ib.contains("n > 0 and not bool(fin[\"stopped\"])")).is_true()
	var s := _skill()
	assert_float(s.width * s.grow_to).is_less(s.width)  # 끝 반경 < 웅덩이 간격 (겹침 줄임)


## 뻗은 붓끝에는 빈 먹 고리가 없다 (38: 톱니바퀴로 보였다). 길 위의 꽃과 0장은 그대로.
func test_no_empty_ring_at_the_brush_tip() -> void:
	var s := _skill().duplicate() as InkBleedSkill
	var seen := []
	for wide in [0, 4]:
		s.vfx_level = SkillRows.pack(0, wide, 0) if wide > 0 else 0
		for far in [0.0, 200.0]:
			seen.append(s.shows_ring(Vector2(far, 0), Vector2.ZERO, 72.0))
	assert_array(seen).is_equal([true, true, false, true])
