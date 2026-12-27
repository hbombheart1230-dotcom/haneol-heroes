extends CardsV4Rig
## 벽력돌파 쓸어버리기 '남은 벼락' (32): 천둥이 꺼진 뒤 달려간 벼락 한 획이 길에 남아 네 번 다시 환해지고, 길 폭 안의 적만 맞는다.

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


## 길 폭 안의 적만, 환해질 때마다 한 번씩 (넷).
func test_only_the_road_itself_strikes() -> void:
	var z := _zone([Vector2(-200, 0), Vector2(-60, 60), Vector2(-130, 130), Vector2(-130, -200)])
	z.width = 160.0
	for n in ShockTrailZone.BEATS:
		z._flash(n)
	assert_array(enemies.map(_n)).is_equal([4, 4, 0, 0])


## 앞 박자에 길 밖에 있던 적도 길로 들어오면 다음 박자에 맞는다.
func test_a_foe_that_walks_in_later_is_struck() -> void:
	var z := _zone([Vector2(-130, 200)])
	z._flash(0)
	(enemies[0] as Enemy).global_position = Vector2(-130, 20)
	z._flash(1)
	assert_int(_n(enemies[0])).is_equal(1)


## 쓰러진 뒤와 구역을 넘긴 뒤에는 남은 타가 안 나가고, 길 위라도 기술을 낸 자리에서 340 밖이면 안 맞는다.
func test_it_ends_with_the_hero_or_the_zone_and_stays_within_340() -> void:
	var z := _zone([Vector2(-338, 0), Vector2(-342, 0)])
	z.a = Vector2(-340, 0)
	z._next = 0.0
	z._physics_process(DT)
	assert_array(enemies.map(_n)).is_equal([1, 0])
	z._gen += 1
	z._next = 0.0
	z._physics_process(DT)
	assert_bool(z.is_queued_for_deletion()).is_true()
	var y := _bare()
	player.health.current = 0
	y._physics_process(DT)
	assert_bool(y.is_queued_for_deletion()).is_true()
	assert_array(enemies.map(_n)).is_equal([1, 0])


## 길에 남는 줄은 마지막 쾅에 달려간 그 획이다 (거듭 칠 때마다 모양이 달라도).
func test_the_line_left_is_the_last_thunder() -> void:
	SkillGrowthData.mode = 0
	var d := SkillGrowthData.get_default().scaled_def(_build(GW, CARDS).hero.kit.dash as SkillDef) as ThunderTrailSkill
	d.min_length = 260.0
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	ctx.skill = d
	player.facing = Vector2.RIGHT
	var run := d.cast(ctx, 1.0)
	while not run.finished:
		run.tick(DT)
	var z := get_children().filter(func(c: Node) -> bool: return c is ShockTrailZone)[0] as ShockTrailZone
	var boom := -1  # 첫 박자 앞에 마지막으로 달린 획의 벌
	for i in 200:
		await get_tree().physics_frame
		if z.ticks > 0:
			break
		boom = z.storm._last_run[1]
	assert_int(z.ticks).is_greater(0)
	assert_int(z.stroke[1]).is_equal(boom)


func test_the_dead_are_skipped() -> void:
	var z := _zone([Vector2(-100, 20)])
	assert_int(z.on_road().size()).is_equal(1)
	(enemies[0] as Enemy).health.current = 0
	assert_array(z.on_road()).is_empty()


## 완성의 끌어당김은 그대로 이어진다 (메인 12-27: 변형은 완성에 더해져야지 완성의 것을 잃으면 안 된다).
func test_the_card_swaps_the_field_and_pulls_the_same() -> void:
	var full := CARDS.duplicate()
	full.erase(&"trail_spread")
	var a := _build(GW, full).hero.kit.dash as ThunderTrailSkill
	var b := _build(GW, CARDS).hero.kit.dash as ThunderTrailSkill
	assert_float(a.field_spread).is_equal(0.0)
	assert_float(b.field_spread).is_equal_approx(1.1875, 0.001)  # 쓸어버리는 쪽이라 길보다 조금 넓게
	assert_float(b.gather_radius).is_equal(a.gather_radius)
	SkillGrowthData.mode = 0
	var cast := SkillGrowthData.get_default().scaled_def(b) as ThunderTrailSkill
	assert_float(ShockTrailZone.wide(cast)).is_between(cast.width + 1.0, ShockTrailZone.WIDEST + 0.1)  # 완성의 길보다 조금 넓고 190까지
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
	var drawn: Array = []
	var thick: Array[float] = []  # 거듭 치는 타의 굵기 배율

	func path_live(stroke: Array, _beats: int) -> void:
		drawn.append([&"live", stroke])

	func path_beat(stroke: Array, _width: float, _hold: float = 0.0, k: float = 1.0, _lead: float = 0.0) -> void:
		drawn.append([&"beat", stroke])
		thick.append(k)

	func path_run(_a: Vector2, _b: Vector2, _width: float = 97.0, stroke: Array = [], _big: bool = false, _k: float = 1.0) -> void:
		drawn.append([&"run", stroke])


## 남은 줄도, 환해지는 것도, 마지막도 달려간 그 획 하나다.
func test_every_flash_is_the_same_stroke() -> void:
	var z := _zone([Vector2(-200, 20)])
	var storm := CountStorm.new()
	add_child(auto_free(storm))
	z.storm = storm
	z.stroke = storm.path_stroke(z.a, z.b)
	for n in ShockTrailZone.BEATS:
		z._flash(n)
	assert_array(storm.drawn.map(func(d: Array) -> StringName: return d[0])).is_equal([&"live", &"beat", &"beat", &"beat", &"run"])
	for d: Array in storm.drawn:
		assert_array(d[1]).is_equal(z.stroke)
	assert_float(storm.thick[0]).is_less(storm.thick[1])  # 치는 수가 세어지게 갈수록 굵다
	assert_float(storm.thick[1]).is_less(storm.thick[2])
	assert_int(storm._cracks.live()).is_equal(3)  # 땅도 한 군데씩 더 갈라져 마지막까지 남는다


## 땅굴 파는 적 (안 맞는 동안)은 길 위에 있어도 안 맞는다.
func test_a_burrowed_foe_is_not_reached() -> void:
	var z := _zone([Vector2(-200, 30)])
	var frog := _foe(Vector2(-60, 30), preload("res://data/enemies/cc_frog.tres"))
	frog.target = player
	var burrow := (frog.data.patterns as Array).filter(func(p: EnemyAttackData) -> bool: return p.leap)
	assert_array(burrow).is_not_empty()
	frog.attack.data = burrow[0]
	EnemyLeap.start(frog)
	assert_bool(EnemyLeap.is_hidden(frog)).is_true()
	assert_array(z.on_road()).contains_exactly([enemies[0]])
