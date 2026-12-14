extends GdUnitTestSuite
## 탕약 회복 등급 (12-14 사용자 '한약 회복은 확률로'): 기본 표, 가중치 뽑기, 떨어질 때 등급·크기, 같은 씨앗 같은 차례, 마시면 그 등급만큼.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0
const RECT := Rect2(-700, -1200, 1400, 2400)


func _field(seed_value: int) -> BreakableField:
	var player: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2(-600, 900)
	var f: BreakableField = auto_free(BreakableField.new())
	f.player = player
	add_child(f)
	var d := BreakableData.new()
	d.drop_chance = 1.0
	f.setup(d, RECT, seed_value)
	return f


func test_default_table_matches_plan() -> void:
	var d := BreakableData.new()
	assert_int(d.heal_fractions.size()).is_equal(3)
	assert_int(d.heal_weights.size()).is_equal(3)
	assert_int(d.heal_scales.size()).is_equal(3)
	var total := 0.0
	var mean := 0.0
	for i in 3:
		total += d.heal_weights[i]
	for i in 3:
		mean += d.heal_fractions[i] * d.heal_weights[i] / total
	assert_float(total).is_equal_approx(100.0, 0.001)
	assert_float(mean).is_equal_approx(0.235, 0.001)  # 예전 고정 25%와 비슷
	assert_float(d.heal_fraction_of(0)).is_equal_approx(0.10, 0.0001)
	assert_float(d.heal_fraction_of(1)).is_equal_approx(0.25, 0.0001)
	assert_float(d.heal_fraction_of(2)).is_equal_approx(0.50, 0.0001)
	assert_float(d.heal_scale_of(0)).is_equal_approx(0.85, 0.0001)
	assert_float(d.heal_scale_of(2)).is_equal_approx(1.2, 0.0001)
	assert_float(d.heal_scale_of(9)).is_equal(1.0)


func test_pick_follows_weights() -> void:
	var d := BreakableData.new()
	var r := RandomNumberGenerator.new()
	r.seed = 12345
	var n := [0, 0, 0]
	for i in 6000:
		n[d.pick_heal_tier(r)] += 1
	assert_float(n[0] / 6000.0).is_between(0.32, 0.38)
	assert_float(n[1] / 6000.0).is_between(0.47, 0.53)
	assert_float(n[2] / 6000.0).is_between(0.13, 0.17)


func test_pick_edge_cases() -> void:
	var d := BreakableData.new()
	var r := RandomNumberGenerator.new()
	d.heal_weights = PackedFloat32Array([0.0, 0.0, 5.0])
	for i in 50:
		assert_int(d.pick_heal_tier(r)).is_equal(2)
	d.heal_weights = PackedFloat32Array()
	assert_int(d.pick_heal_tier(r)).is_equal(0)
	d.heal_fractions = PackedFloat32Array()
	assert_float(d.heal_fraction_of(0)).is_equal(0.0)


func _tiers(seed_value: int) -> Array:
	var f := _field(seed_value)
	var out := []
	for i in 20:
		f.jars = PackedVector2Array([Vector2(300, 0)])
		f.break_at(0)
		out.append(f.potions[-1].tier)
	return out


func test_same_seed_same_tiers_and_placement_untouched() -> void:
	var a := _tiers(7)
	assert_array(a).is_equal(_tiers(7))
	var seen := {}
	for t in a:
		seen[t] = true
	assert_int(seen.size()).is_greater(1)  # 20번이면 여러 등급이 나온다
	# 등급 뽑기는 따로 된 RNG: 깨기는 놓는 자리 rng에서 drop_chance 한 번만 쓴다 (자리 차례 그대로)
	var f := _field(7)
	var expect := RandomNumberGenerator.new()
	expect.seed = 1
	expect.state = f.rng.state
	expect.randf()
	f.jars = PackedVector2Array([Vector2(300, 0)])
	f.break_at(0)
	assert_int(f.rng.state).is_equal(expect.state)
	assert_int(f.potions.size()).is_equal(1)


func test_drinking_heals_that_tier() -> void:
	var f := _field(3)
	var hp := f.player.health
	for tier in 3:
		hp.current = 1
		f.potions.clear()
		f.potions.append({"pos": Vector2(0, 0), "age": 0.0, "tier": tier})
		f.player.global_position = Vector2.ZERO
		f.tick(DT)
		assert_int(f.potions.size()).is_equal(0)
		assert_int(hp.current).is_equal(1 + ceili(hp.max * f.data.heal_fraction_of(tier)))


func test_old_potion_without_tier_uses_first_tier() -> void:
	var f := _field(3)
	var hp := f.player.health
	hp.current = 1
	f.potions.append({"pos": Vector2.ZERO, "age": 0.0})
	f.player.global_position = Vector2.ZERO
	f.tick(DT)
	assert_int(hp.current).is_equal(1 + ceili(hp.max * f.data.heal_fraction_of(0)))
