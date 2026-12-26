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


## 범위 (32): 가지는 길 끝에서 340 안만 (영웅이 비켜도 그대로), 마지막 줄기는 길 위면 맞는다.
func test_limbs_stay_within_340_of_the_road_end_and_the_trunk_runs_the_road() -> void:
	var z := _zone([Vector2(-355, 0), Vector2(-260, 230), Vector2(-250, 100)])
	z.a = Vector2(-380, 0)
	player.global_position = Vector2(300, 0)
	z._flash(0)
	assert_array(enemies.map(_n)).is_equal([0, 0, 1])
	z._flash(3)
	assert_array(enemies.map(_n)).is_equal([1, 0, 2])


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


class CountStorm extends GwStorm:
	var limbs: Array[Vector2] = []

	func path_live(_a: Vector2, _b: Vector2, _beats: int) -> void:
		pass

	func path_limb(_k: float, to: Vector2, _over: bool, _last: bool) -> void:
		limbs.append(to)


## 그려진 가지마다 그 끝에 맞은 적이 있고, 맞은 적마다 가지가 하나다.
func test_drawn_limbs_end_at_the_foes_that_are_hit() -> void:
	var z := _zone([Vector2(-200, 90), Vector2(-120, -120), Vector2(-60, 150)])
	var storm := CountStorm.new()
	add_child(auto_free(storm))
	z.storm = storm
	for n in 3:
		storm.limbs.clear()
		var was := enemies.map(_n)
		z._flash(n)
		var hit := range(enemies.size()).filter(func(i: int) -> bool: return _n(enemies[i]) > was[i])
		assert_int(storm.limbs.size()).is_equal(hit.size())
		for i: int in hit:
			var foot := (enemies[i] as Enemy).global_position
			assert_bool(storm.limbs.any(func(p: Vector2) -> bool: return p.distance_to(foot) < 40.0)).is_true()


## 땅굴 파는 적 (안 맞는 동안)에게는 가지가 뻗지 않는다.
func test_a_burrowed_foe_is_not_reached() -> void:
	var z := _zone([Vector2(-200, 90)])
	var frog := _foe(Vector2(-60, 60), preload("res://data/enemies/cc_frog.tres"))
	frog.target = player
	var burrow := (frog.data.patterns as Array).filter(func(p: EnemyAttackData) -> bool: return p.leap)
	assert_array(burrow).is_not_empty()
	frog.attack.data = burrow[0]
	EnemyLeap.start(frog)
	assert_bool(EnemyLeap.is_hidden(frog)).is_true()
	assert_array(z.reached(3)).contains_exactly([enemies[0]])
