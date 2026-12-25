extends CardsV4Rig
## 벽력돌파 쓸어버리기 '벼락 밴 길' (32): 천둥이 꺼진 뒤 길의 벼락이 네 번 번쩍이고, 가지가 닿은 적만 맞는다 (2 → 4 → 6 → 6).

const DT := 1.0 / 60.0
const CARDS := {&"trail_power": 3, &"trail_wide": 3, &"major_field": 1, &"trail_spread": 1}


func _zone(foes: Array) -> ShockTrailZone:
	_build(GW)
	for at: Vector2 in foes:
		_foe(at, SOLDIER)
	return _bare()


func _bare() -> ShockTrailZone:
	var z := ShockTrailZone.new()
	z.ctx = ctx
	z.a = Vector2(-260, 0)
	z.b = Vector2.ZERO
	z.damage = 5
	z.set_physics_process(false)
	add_child(auto_free(z))
	z.set_physics_process(false)
	return z


func _n(e: Enemy) -> int:
	return int(e.get_meta(&"n", 0))


func test_each_limb_is_one_hit_foe() -> void:
	var spots := []
	for i in 12:
		spots.append(Vector2(-250 + 22 * i, 120.0 if i % 2 == 0 else -170.0))
	var z := _zone(spots)
	var got := []
	for n in 4:
		var before: int = enemies.map(_n).reduce(func(x: int, y: int) -> int: return x + y)
		z._flash(n)
		got.append(enemies.map(_n).reduce(func(x: int, y: int) -> int: return x + y) - before)
	assert_array(got).is_equal([2, 4, 6, 6])
	assert_int(enemies.map(_n).max()).is_less_equal(2)  # 덜 맞은 적부터 찾아간다
	assert_int(enemies.map(_n).min()).is_greater_equal(1)


func test_only_within_reach_and_trunk_only_at_the_end() -> void:
	var z := _zone([Vector2(-130, 320), Vector2(-130, -200)])
	z._flash(0)
	assert_array(enemies.map(_n)).is_equal([0, 1])
	z.counts = PackedInt32Array([0, 0])
	_foe(Vector2(-130, 10), SOLDIER)
	z._flash(0)
	assert_int(_n(enemies[2])).is_equal(0)
	z._flash(1)  # 마지막은 굵게 터지는 줄기 위도 맞는다
	assert_int(_n(enemies[2])).is_equal(1)


func test_a_lone_foe_is_hit_once_per_flash_and_the_dead_are_skipped() -> void:
	var z := _zone([Vector2(-100, 60)])
	for n in 4:
		z._flash(n)
	assert_int(_n(enemies[0])).is_equal(4)
	(enemies[0] as Enemy).health.current = 0
	assert_array(z.reached(3)).is_empty()


func test_the_card_swaps_the_field_and_pulls_less() -> void:
	var full := CARDS.duplicate()
	full.erase(&"trail_spread")
	var a := _build(GW, full).hero.kit.dash as ThunderTrailSkill
	var b := _build(GW, CARDS).hero.kit.dash as ThunderTrailSkill
	assert_float(a.field_spread).is_equal(0.0)
	assert_float(b.field_spread).is_equal(250.0)
	assert_float(b.gather_radius).is_equal_approx(a.gather_radius * 0.4, 0.1)
	assert_float(b.width).is_equal(a.width)
	assert_int(b.damage).is_equal(a.damage)


func test_flashes_start_after_the_thunder_and_end() -> void:
	var z := _zone([Vector2(-100, 60)])
	z.wait = 0.5
	z._next = 0.5
	var at := []
	var t := 0.0
	while not z.is_queued_for_deletion() and t < 4.0:
		t += DT
		var was := z.ticks
		z._physics_process(DT)
		if z.ticks > was:
			at.append(t)
	assert_int(at.size()).is_equal(4)
	assert_float(at[0]).is_between(0.48, 0.55)
	assert_float(at[1] - at[0]).is_equal_approx(GwStorm.LIVE_BEAT, 0.03)
	assert_float(t).is_less(2.6)
