extends TrailDamageRig
## 낙뢰 쓸어버리기 '튀는 벼락' (32): 큰 벼락이 꽂힌 적에게서 가까운 적으로 차례차례 튀고, 다 이어지면 함께 한 번 더 맞는다.


func _web(foes: Array) -> BoltWebZone:
	_build(GW)
	for at: Vector2 in foes:
		_foe(at, SOLDIER)
	var z := BoltWebZone.new()
	z.ctx = ctx
	z.first = enemies[0]
	z.at = enemies[0].global_position
	z.damage = 10
	add_child(auto_free(z))
	z.set_physics_process(false)
	return z


func _run(z: BoltWebZone) -> Array:
	var seen := []
	for i in 120:
		z._physics_process(DT)
		if seen.is_empty() or seen[-1] != z.links.size():
			seen.append(z.links.size())
		if z.is_queued_for_deletion():
			break
	return seen


func _n(e: Enemy) -> int:
	return int(e.get_meta(&"n", 0))


func test_it_leaps_in_steps_and_every_linked_foe_is_hit_twice() -> void:
	var z := _web([Vector2.ZERO, Vector2(80, 0), Vector2(160, 0), Vector2(-90, 0), Vector2(0, 100), Vector2(230, 0), Vector2(400, 0)])
	assert_array(_run(z)).is_equal([2, 5])
	assert_array(enemies.map(_n)).is_equal([0, 2, 2, 2, 2, 2, 0])  # 큰 벼락이 꽂힌 적은 줄에 안 맞고, 340 밖은 안 튄다
	assert_bool(z.is_queued_for_deletion()).is_true()


func test_links_are_the_shortest_and_the_fallen_are_left_out() -> void:
	var z := _web([Vector2.ZERO, Vector2(80, 0), Vector2(160, 0)])
	z._physics_process(DT)
	assert_int(z.links[0].from).is_equal(-1)
	(enemies[1] as Enemy).health.current = 0  # 이어진 뒤 쓰러지면 번쩍임은 안 맞는다
	var was := _n(enemies[1])
	_run(z)
	assert_int(_n(enemies[1])).is_equal(was)
	assert_int(_n(enemies[2])).is_equal(2)


func test_nobody_near_ends_quietly() -> void:
	var z := _web([Vector2.ZERO, Vector2(300, 0)])
	_run(z)
	assert_bool(z.is_queued_for_deletion()).is_true()
	assert_int(_n(enemies[0]) + _n(enemies[1])).is_equal(0)


func test_the_root_foe_is_hit_once_by_the_flash_and_the_web_follows_it() -> void:
	var z := _web([Vector2.ZERO, Vector2(80, 0)])
	z.root_damage = 30
	z.near_k = 3.0
	assert_int(z.amount(50.0)).is_equal(30)
	assert_int(z.amount(200.0)).is_equal(10)
	(enemies[0] as Enemy).global_position = Vector2(0, 60)
	_run(z)
	assert_vector(z.at).is_equal(Vector2(0, 60))  # 줄은 지금 자리에서 뻗는다
	assert_int(_n(enemies[0])).is_equal(1)
	assert_int(_n(enemies[1])).is_equal(2)


func test_standing_things_are_not_linked() -> void:
	var z := _web([Vector2.ZERO, Vector2(80, 0), Vector2(120, 0)])
	var fence: EnemyData = SOLDIER.duplicate()
	fence.auto_target = false
	(enemies[1] as Enemy).data = fence
	_run(z)
	assert_array(enemies.map(_n)).is_equal([0, 0, 2])


## 큰 적에게 꽂힌 그물의 첫 줄은 190 너머 떨어져 선 떼에도 닿고, 거기서부터는 190씩 튄다. 졸병에게 꽂히면 190 그대로 (위 시험).
func test_from_a_boss_the_first_link_reaches_a_crowd_standing_apart() -> void:
	var z := _web([Vector2.ZERO, Vector2(280, 0), Vector2(330, 0), Vector2(400, 0)])
	(enemies[0] as Enemy).data = BOSS
	z.mixed = 2.0
	assert_array(_run(z)).is_equal([1, 2])
	assert_array(enemies.map(_n)).is_equal([0, 2, 2, 0])
	assert_int(int(enemies[1].get_meta(&"raw"))).is_equal(40)  # 졸병이 맞는 줄은 두 배 (한 번 10 × 2, 두 번)
	enemies.clear()
	var near := _web([Vector2.ZERO, Vector2(180, 0)])  # 떼 가운데 선 대장: 그대로
	(enemies[0] as Enemy).data = BOSS
	near.mixed = 2.0
	_run(near)
	assert_int(int(enemies[1].get_meta(&"raw"))).is_equal(20)
	enemies.clear()
	var side := _web([Vector2.ZERO, Vector2(100, 0), Vector2(-300, 0)])  # 곁에 하나, 멀리 하나: 긴 줄은 첫 줄 하나뿐이다
	(enemies[0] as Enemy).data = BOSS
	_run(side)
	assert_array(enemies.map(_n)).is_equal([0, 2, 0])


## 메인 12-26: 떼 1.2~1.3 (흩어진 떼와 뭉친 떼 둘 다), 대장 하나 0.7~0.85. 한 적이 두 번 맞는 것까지 넣어 잰다.
@warning_ignore("unused_parameter")
func test_wins_on_crowds_and_is_weaker_on_a_lone_boss(timeout := 900000) -> void:
	spots = 24
	SkillGrowthData.mode = 0
	slot = &"charge"
	cards = {&"bolt_more": 3, &"bolt_power": 3, &"major_pillar": 1}
	var tight := []
	var broad := []
	for i in 10:
		tight.append([Vector2.from_angle(TAU * i / 10.0) * (60.0 + 20.0 * (i % 3)), SOLDIER])
		broad.append([Vector2.from_angle(TAU * i / 10.0) * (120.0 + 50.0 * (i % 4)), SOLDIER])
	var k := {}
	for row: Array in [["흩어진 떼 열", broad], ["뭉친 떼 열", tight], ["대장과 떼", [[Vector2(90, 30), BOSS]] + broad]]:
		var full := await _total(&"", row[1])
		var form := await _total(&"bolt_leap", row[1])
		k[row[0]] = float(form) / maxi(full, 1)
		print("[form-dmg] bolt_leap %s 완성 %d 변형 %d %.2f배" % [row[0], full, form, k[row[0]]])
	k["대장 하나"] = float(_sum(await _on_boss(&"bolt_leap"))) / maxi(_sum(await _on_boss(&"")), 1)
	print("[form-dmg] bolt_leap 대장 하나 %.2f배" % k["대장 하나"])
	assert_float(k["흩어진 떼 열"]).is_between(1.15, 1.35)
	assert_float(k["뭉친 떼 열"]).is_between(1.15, 1.35)
	assert_float(k["대장 하나"]).is_between(0.65, 0.9)
