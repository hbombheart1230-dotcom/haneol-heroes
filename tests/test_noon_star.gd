extends CardsV4Rig
## 세종 짝패 '정오의 별' (32): 해시계 바늘이 정오에 서면 판 안의 가장 센 적 하나에게 유성 하나. 비키면 빗나가고, 3초에 한 번, 해시계의 피해는 그대로.

const SJ := preload("res://data/heroes/sejong.tres")
const DT := 1.0 / 60.0

var _clock := 0.0


func before_test() -> void:
	super.before_test()
	_clock = 100.0
	EnemyAttack.clock = func() -> float: return _clock


func after_test() -> void:
	EnemyAttack.clock = Callable()
	super.after_test()
	for n in get_children():
		if n is NoonStarFx:
			n.free()


func _eff() -> SynergyNoonStar:
	return player.hero.upgrade_pool.synergies.filter(func(s: SynergyDef) -> bool: return s.id == &"sj_pair_noon")[0].effect


## 해시계를 쓴 셈: 정오의 별이 기다리기 시작한다. 반환: 진행 (안 부르면 null).
func _cast(foes: Array, cards := {}) -> SynergyNoonStar.NoonRun:
	var rb := _build(SJ, cards)
	enemies.clear()
	for f in foes:
		_foe(f[0], f[1])
	ctx.skill = rb.hero.kit.counter
	return _eff().on_cast(ctx, 0.0) as SynergyNoonStar.NoonRun


## 진행과 별을 secs초 돌린다 (타격은 BeatHits가 물리 틀에서 넣으므로 뒤에 틀을 기다린다).
func _spin(run: SynergyNoonStar.NoonRun, secs: float) -> void:
	for i in ceili(secs / DT):
		run.tick(DT)
		if is_instance_valid(run.fx) and not run.fx.is_queued_for_deletion():
			run.fx.set_physics_process(false)
			run.fx._physics_process(DT)


func _settle() -> void:
	for i in 40:
		await get_tree().physics_frame


func _n(i: int) -> int:
	return int(enemies[i].get_meta(&"n"))


func test_the_star_goes_to_the_strongest_at_noon_only() -> void:
	var run := _cast([[Vector2(40, 0), SOLDIER], [Vector2(-250, 0), UnframedBoss.of(BOSS)], [Vector2(200, 40), MID]])
	_spin(run, run.sweep * 0.5 - 0.05)
	assert_object(run.fx.foe).is_null()  # 정오 전에는 안 떠난다
	_spin(run, 0.1)
	assert_object(run.fx.foe).is_same(enemies[1])
	_spin(run, 1.0)
	assert_bool(run.finished).is_true()
	await _settle()
	assert_int(_n(1)).is_equal(run.star.beats)
	assert_int(_n(0)).is_equal(0)
	assert_int(int(enemies[1].get_meta(&"raw"))).is_equal(run.star.damage)


## 바늘이 여럿이면 첫 정오에 적이 없어도 뒤따르는 바늘이 정오에 설 때 다시 본다. 바늘 하나면 한 번뿐.
func test_later_hands_look_again() -> void:
	for more in [0, 3]:
		_clock += 10.0
		var run := _cast([[Vector2(2000, 0), BOSS]], {&"sundial_again": more} if more > 0 else {})
		assert_int(run.hands).is_equal(more + 1)
		_spin(run, run.sweep * 0.5 + 0.05)
		assert_bool(run.foe_found).is_false()
		enemies[0].global_position = run.center + Vector2(100, 0)
		_spin(run, run.sweep * 0.3)
		assert_bool(run.foe_found).is_equal(more > 0)
		if more > 0:  # 빛은 그때 정오에 선 바늘의 자리에서 떠난다
			var noon := Vector2.from_angle(run.start + run.way * PI)
			assert_float((run.fx.rim(run.fx._go) - run.center).normalized().dot(noon)).is_greater(0.95)
		run.cancel()


func test_no_foe_no_star() -> void:
	var run := _cast([])
	_spin(run, run.sweep + 0.5)
	assert_bool(run.finished).is_true()
	assert_bool(is_instance_valid(run.fx) and run.fx.landed).is_false()
	assert_object(_eff().on_cast(ctx, 0.0)).is_not_null()  # 안 떨어졌으면 잠기지도 않는다


func test_a_foe_that_leaps_after_the_lock_is_missed() -> void:
	var run := _cast([[Vector2(100, 0), BOSS]])
	_spin(run, run.sweep * 0.5 + 0.02)
	var fx := run.fx
	_spin(run, fx.land_at() - run.eff.lock_before * 0.5 - fx._t)
	enemies[0].global_position += Vector2(450, 0)
	_spin(run, 0.5)
	await _settle()
	assert_int(_n(0)).is_equal(0)


func test_a_foe_that_walks_before_the_lock_is_followed() -> void:
	var run := _cast([[Vector2(100, 0), BOSS]])
	_spin(run, run.sweep * 0.5 + 0.02)
	enemies[0].global_position = Vector2(-150, 60)
	_spin(run, 1.0)
	await _settle()
	assert_int(_n(0)).is_equal(run.star.beats)


func test_three_seconds_between_stars() -> void:
	var run := _cast([[Vector2(100, 0), BOSS]])
	_spin(run, 1.5)
	assert_object(_eff().on_cast(ctx, 0.0)).is_null()
	_clock += _eff().lock + 0.05
	assert_object(_eff().on_cast(ctx, 0.0)).is_not_null()


func test_only_the_sundial_calls_it() -> void:
	_cast([[Vector2(100, 0), BOSS]])
	ctx.skill = player.hero.kit.dash
	assert_object(_eff().on_cast(ctx, 0.0)).is_null()


## 유성 패를 가득 골라도 0장의 별 하나: 크기만 size배, 맞는 넓이 = 보이는 터짐 (둘이 같은 배).
func test_the_star_is_a_plain_one_however_grown() -> void:
	var base := (SJ.kit.dash as MeteorSkill).duplicate() as MeteorSkill
	var run := _cast([], {&"meteor_wide": 3, &"meteor_dmg": 3, &"orbit_stars": 1})
	var s := run.star
	assert_int(s.extra_stars + s.orbit_stars).is_equal(0)
	assert_float(s.rain_ratio + s.dive_ratio).is_equal(0.0)
	assert_int(s.beats).is_equal(1)
	assert_float(s.radius).is_equal_approx(base.radius_base * run.eff.size, 0.5)
	assert_float(s.fall_size).is_equal_approx(base.fall_size * run.eff.size, 0.5)
	assert_float(s.radius).is_less(EDGE)
	assert_int(base.beats).is_equal(SynergyNoonStar.PLAIN_BEATS)
	assert_int((player.hero.kit.dash as MeteorSkill).damage).is_greater(base.damage)  # 패로 큰 유성이어도
	assert_int(s.damage).is_equal(roundi(base.damage * run.eff.call_mult))


## 두 해시계가 겹쳐 기다려도 3초에 별 하나.
func test_a_waiting_dial_keeps_the_lock() -> void:
	var one := _cast([[Vector2(100, 0), BOSS]])
	var two := _eff().on_cast(ctx, 0.0) as SynergyNoonStar.NoonRun
	_spin(one, one.sweep * 0.5 + 0.02)
	_spin(two, two.sweep + 0.5)
	assert_bool(one.foe_found).is_true()
	assert_bool(two.foe_found).is_false()
	assert_bool(two.finished).is_true()


func test_a_cancelled_star_does_not_land() -> void:
	var run := _cast([[Vector2(100, 0), BOSS]])
	_spin(run, run.sweep * 0.5 + 0.02)
	_spin(run, run.fx.land_at() - run.fx._t - 0.03)
	var fx := run.fx
	run.cancel()
	fx._physics_process(0.05)
	assert_bool(fx.landed).is_false()
	await _settle()
	assert_int(_n(0)).is_equal(0)


## 별이 솟은 뒤 그림이 안 돌아가도 진행은 끝난다.
func test_the_run_ends_even_if_the_picture_stalls() -> void:
	var run := _cast([[Vector2(100, 0), BOSS]])
	run.fx.set_physics_process(false)
	assert_bool(run.ctx.has_meta(EnemyFling.META_CAST)).is_true()  # 별에 맞은 졸병은 날림 주사위를 굴리지 않는다
	for i in 180:
		run.tick(DT)
	assert_bool(run.finished).is_true()


## 떨어지는 동안과 닿은 직후, 바늘이 떨어질 자리 둘레를 지날 때만 바늘 타격 그림을 쉰다 (피해는 그대로). 끝나면 해시계는 제 것 그대로.
func test_needle_art_rests_only_near_the_falling_star() -> void:
	var run := _cast([[Vector2(0, 250), BOSS]])
	run.center = Vector2.ZERO
	var dial := ctx.skill as SundialSkill
	run.start = PI * 0.5 - run.way * TAU * 0.8  # 바늘이 한 바퀴의 0.8에서 적 쪽(아래)을 지난다
	_spin(run, run.sweep * 0.5 + 0.02)
	assert_object(ctx.skill).is_same(dial)
	var hushed := 0
	var loud := 0
	for i in 40:
		_spin(run, DT)
		if run.finished:
			break
		if ctx.skill == dial:
			loud += 1
		else:
			hushed += 1
			assert_object(ctx.skill.vfx_hit).is_null()
			assert_int((ctx.skill as SundialSkill).damage).is_equal(dial.damage)
	assert_int(hushed).is_greater(3)
	assert_int(loud).is_greater(3)
	assert_bool(run.finished).is_true()
	assert_object(ctx.skill).is_same(dial)


func test_soldiers_around_are_pushed_out_but_not_the_boss() -> void:
	var run := _cast([[Vector2(100, 0), UnframedBoss.of(BOSS)], [Vector2(190, 0), SOLDIER]])
	_spin(run, 1.2)
	assert_bool(run.fx.landed if is_instance_valid(run.fx) else true).is_true()
	assert_bool(enemies[1].launch.active()).is_true()
	assert_bool(enemies[0].launch.active()).is_false()


## 별이 닿은 둘레라도 판 가운데에서 340 밖의 졸병은 맞지도 밀리지도 않는다. 뒤이은 기술은 모든 적을 다시 본다.
func test_the_landing_stays_within_340_of_the_dial() -> void:
	var run := _cast([[Vector2(250, 0), UnframedBoss.of(BOSS)], [Vector2(320, 0), SOLDIER], [Vector2(375, 0), SOLDIER]])
	for i in 3:  # 해시계는 겨눈 자리에 놓인다: 판 가운데에서 잰 자리로 옮긴다
		enemies[i].global_position = run.center + Vector2([250, 320, 375][i], 0)
	_spin(run, 1.2)
	await _settle()
	assert_array([_n(0), _n(1), _n(2)]).is_equal([1, 1, 0])
	assert_bool(enemies[2].launch.active()).is_false()
	assert_int(run.ctx.enemies().size()).is_equal(3)


## 별은 솟는 획의 끝에서 맺혀 그대로 떨어진다 (빈 틈 없음), 적 예고보다 아래 층.
func test_the_light_hands_over_to_the_star() -> void:
	var run := _cast([[Vector2(100, 0), BOSS]])
	_spin(run, run.sweep * 0.5 + 0.03)
	var fx := run.fx
	assert_float(fx.light(fx.drop_at()).distance_to(fx.fall(0, fx.drop_at()))).is_less(1.0)
	assert_float(run.eff.bud_time).is_greater(0.0)
	for i in run.eff.stars:  # 작은 별은 한 방보다 늦지 않고 (큰 별이 마지막), 곧게, 맞는 넓이 안에 앉는다
		assert_float(fx.span(i).y).is_less(fx.land_at() + 0.001)
		assert_float(fx.span(i).y - fx.span(i).x).is_greater(0.05)
		assert_float(fx.fall(i, fx.span(i).x).x).is_equal_approx(fx.fall(i, fx.span(i).y).x, 0.01)
		assert_float(fx.seat(i).length()).is_less(fx.star.radius)
	assert_float(maxf(run.eff.lead_ray.x, maxf(run.eff.lead_ray.y + run.eff.lead_lift / run.eff.lead_pop, run.eff.lead_ray.z)) * run.eff.lead_pop).is_less_equal(fx.star.radius)  # 닿은 붓 별도 맞는 넓이 안
	assert_bool(fx._brush.visible).is_false()  # 떨어지기 전에는 획이 없다
	_spin(run, fx.drop_at() + 0.05 - fx._t)
	assert_bool(fx._brush.visible).is_true()
	assert_vector(fx._brush.position).is_equal(fx.aim)
	var age: float = (fx._brush.material as ShaderMaterial).get_shader_parameter("age")
	assert_float(run.eff.sky.y * (1.0 - age * (2.0 - age))).is_equal_approx(fx.fall(0, fx._t).y - fx.aim.y, 0.5)  # 획의 머리 = 떨어지는 별
	var falling := fx.lead_size(0.0)
	assert_int(fx.z_index).is_less(Enemy.ai_data().telegraph_rim_z - 1)
	_spin(run, fx.land_at() + 0.05 - fx._t)
	assert_bool(fx.landed and fx._brush.visible).is_true()
	assert_float(fx.lead_size(0.0)).is_greater(falling * 2.0)  # 작게 떨어지다 닿는 순간 크게 핀다 (39)
	assert_float(fx.lead_size(0.0) * fx.star.orbit_art_px * 0.5 + run.eff.lead_lift).is_less(fx.star.radius)
	assert_float((fx._brush.material as ShaderMaterial).get_shader_parameter("hairs")).is_greater(1.0)  # 붓 그림이 아니라 털 (잎으로 보였다)
	_spin(run, fx.land_at() + run.eff.lead_time + 0.03 - fx._t)
	assert_bool(fx._brush.visible).is_false()  # 빛살은 곧 걷힌다
	run.cancel()


## 판 가장자리의 졸병이 별에 밀려도 판이 깨지는 피해를 벗어나지 않는다 (진짜로 밀리게 두고, 깨지는 순간을 친다).
func test_pushed_soldiers_still_take_the_plate_break() -> void:
	var run := _cast([[Vector2(0, 0), UnframedBoss.of(BOSS)], [Vector2(0, 0), SOLDIER], [Vector2(0, 0), SOLDIER]])
	var dial := ctx.skill as SundialSkill
	enemies[0].global_position = run.center + Vector2(run.radius - 110.0, 0)
	enemies[1].global_position = run.center + Vector2(run.radius - 4.0, 0)  # 가장자리
	enemies[2].global_position = run.center + Vector2(run.radius - 190.0, 0)  # 안쪽
	_spin(run, 1.2)
	assert_bool(enemies[2].launch.active()).is_true()
	for e: Enemy in enemies:
		e.speed_mult = 0.0
		e.set_physics_process(true)
	await _settle()
	var was := _n(1)
	var was2 := _n(2)
	ctx.skill = dial
	SundialBreak.strike(ctx, dial, run.center, {}, 1)
	assert_int(_n(1)).is_equal(was + 1)
	assert_int(_n(2)).is_equal(was2 + 1)


func test_push_stops_at_the_plate_rim() -> void:
	assert_float(NoonStarFx.push_in(Vector2(50, 0), Vector2.RIGHT, 36.0, Vector2.ZERO, 200.0)).is_equal(36.0)
	assert_float(NoonStarFx.push_in(Vector2(190, 0), Vector2.RIGHT, 36.0, Vector2.ZERO, 200.0)).is_equal_approx(10.0, 0.01)
	assert_float(NoonStarFx.push_in(Vector2(190, 0), Vector2.LEFT, 36.0, Vector2.ZERO, 200.0)).is_equal(36.0)
	assert_float(NoonStarFx.push_in(Vector2(205, 0), Vector2.RIGHT, 36.0, Vector2.ZERO, 200.0)).is_equal(0.0)
