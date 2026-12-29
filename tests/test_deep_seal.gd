extends CardsV4Rig
## 정복자 몰아치기 '깊은 옥새' (32): 옥새는 가장 센 적의 발밑에 한 번. 그 적만 한 번 더 맞고, 바깥으로 솟는 땅과 가운데 도장은 같이 나오지 않는다.

const DT := 1.0 / 60.0
const CARDS := {&"conq_power": 3, &"conq_wide": 3, &"conq_seal": 1}


func _open(foes: Array) -> ConquerorSkill:
	SkillGrowthData.mode = 0
	enemies.clear()
	var rb := _build(GW, CARDS)
	for f in foes:
		_foe(f[0], f[1])
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	ctx.skill = rb.hero.kit.counter
	return rb.hero.kit.counter as ConquerorSkill


func _seals() -> Array:
	return get_children().filter(func(c: Node) -> bool: return c is DeepSealFx and not c.is_queued_for_deletion())


func test_cast_uses_one_seal_under_the_strongest() -> void:
	var c := _open([[Vector2(60, 0), SOLDIER], [Vector2(-120, 20), BOSS]])
	var run := c.cast(ctx, 1.0)
	assert_object(run).is_instanceof(DeepSealRun)
	assert_int(_seals().size()).is_equal(1)
	assert_object((run as DeepSealRun).foe).is_same(enemies[1])
	for s: Node in _seals():
		s.free()


func test_only_the_strongest_is_hit_once_more() -> void:
	var c := _open([[Vector2(60, 0), SOLDIER], [Vector2(-90, 0), UnframedBoss.of(BOSS)], [Vector2(0, -80), HEAVY]])
	var run := DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[1], 0)
	var t := 0.0
	var landed := -1.0
	while not run.finished and t < 3.0:
		t += DT
		run.tick(DT)
		if landed < 0.0 and run.fx.landed:
			landed = t
	assert_float(landed).is_equal_approx(c.beat_interval * (c.beats - 1) + DeepSealRun.AFTER, 0.03)  # 마지막 쾅 바로 뒤에
	assert_array(enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([0, 1, 0])
	assert_int(int(enemies[1].get_meta(&"raw"))).is_equal(roundi(c.damage * c.seal_ratio))
	assert_vector(run.fx.global_position - enemies[1].global_position).is_equal_approx(Vector2(0, c.seal_size * DeepSealFx.FLAT * DeepSealFx.AHEAD), Vector2(0.5, 0.5))  # 발보다 앞
	assert_bool(enemies[1].has_meta(DeepSealFx.META)).is_true()
	run.fx.free()
	assert_bool(enemies[1].has_meta(DeepSealFx.META)).is_false()  # 그림이 사라지면 몸은 땅 위로


## 고른 적이 먼저 쓰러지면 (찍히기 전 · 찍힌 뒤) 다시 고른다. 새로 고른 적도 마지막 쾅에 안 날아가게 바꿔 적는다 (검토 12-26).
func test_target_dying_first_moves_the_seal() -> void:
	for late in [false, true]:
		var c := _open([[Vector2(-90, 0), UnframedBoss.of(BOSS)], [Vector2(-60, 40), MID], [Vector2(170, 0), SOLDIER]])
		var pin := {}
		var first: Enemy = enemies[0]
		var mid: Enemy = enemies[1]
		var far: Enemy = enemies[2]
		var run := DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[0], 0, pin)
		assert_int(pin["id"]).is_equal(enemies[0].get_instance_id())
		var gone := false
		var t := 0.0
		while not run.finished and t < 3.0:
			t += DT
			if not gone and (run.fx.landed if late else t > 0.1):
				gone = true
				enemies.erase(first)
				first.free()  # 죽는 동작이 없는 적은 바로 지워진다
			run.tick(DT)
		assert_int(int(mid.get_meta(&"n"))).is_equal(1)
		assert_int(int(far.get_meta(&"n"))).is_equal(0)
		assert_int(pin["id"]).is_equal(mid.get_instance_id())
		assert_bool(mid.has_meta(DeepSealFx.META)).is_true()
		run.fx.free()


## 찍힌 뒤 뛰어 나간 적은 안 맞고 안 박힌다. 340 밖의 적은 고르지 않는다 (메인 12-26).
func test_leaving_the_spot_is_a_miss() -> void:
	var c := _open([[Vector2(-90, 0), UnframedBoss.of(BOSS)]])
	var run := DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[0], 0)
	var t := 0.0
	while not run.finished and t < 3.0:
		t += DT
		if run.fx.landed:
			enemies[0].global_position = Vector2(-260, 0)
		run.tick(DT)
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(0)
	assert_bool(enemies[0].has_meta(DeepSealFx.META)).is_false()
	run.fx.free()
	assert_array(StrongestFoe.fair([_foe(Vector2(341, 0), SOLDIER)] as Array[Enemy], Vector2.ZERO)).is_empty()


## 중장: 짧게 묶이고, 떨쳐내면 곧장 풀리고, 이어서 다시 안 묶인다. 대장은 안 묶이고 몸도 다 꺼지자마자 올라선다.
func test_mid_commander_is_held_briefly_and_not_again() -> void:
	var c := _open([[Vector2(60, 0), preload("res://data/enemies/jurchen_elite.tres")]])
	var e: Enemy = enemies[0]
	assert_int(StrongestFoe.rank(e)).is_equal(2)
	var run := DeepSealRun.new(c, ctx, Vector2.ZERO, e, 0)
	while not run.finished:
		run.tick(DT)
	assert_float(e._stun_left).is_between(0.05, c.seal_hold_mid + 0.01)
	assert_float(run.fx.bound()).is_greater_equal(0.0)
	run.fx._t += BossShake.DATA.shake_delay + 0.01
	e._stun_left -= BossShake.DATA.shake_delay + 0.01  # 시험에서는 몸의 시간이 안 흐른다
	BossShake.tick(e)
	assert_bool(e.is_stunned()).is_false()
	run.fx._process(DeepSealFx.UP + 0.01)
	assert_float(DeepSealFx.depth(e)).is_equal(0.0)
	var again := DeepSealRun.new(c, ctx, Vector2.ZERO, e, 0)
	while not again.finished:
		again.tick(DT)
	assert_bool(e.is_stunned()).is_false()
	assert_float(again.fx.bound()).is_less(0.0)
	run.fx.free()
	again.fx.free()


## 떨친 틀에 노란 기절 고리를 지운다: 쉬던 중장은 다음에 맞을 때까지 그대로 남았다 (12-29).
func test_shaking_off_clears_the_stun_ring() -> void:
	var c := _open([[Vector2(60, 0), preload("res://data/enemies/jurchen_elite.tres")]])
	var e: Enemy = enemies[0]
	var run := DeepSealRun.new(c, ctx, Vector2.ZERO, e, 0)
	while not run.finished:
		run.tick(DT)
	assert_bool(e.is_stunned()).is_true()
	e.process_mode = Node.PROCESS_MODE_DISABLED
	run.fx.process_mode = Node.PROCESS_MODE_DISABLED
	await get_tree().process_frame
	await get_tree().process_frame
	var n := [0]
	e.draw.connect(func() -> void: n[0] += 1)
	for i in 3:
		await get_tree().process_frame
	assert_int(n[0]).is_equal(0)  # 가만히 두면 안 그린다: 지우는 것은 떨치기뿐
	run.fx.shake_off()
	assert_bool(e.is_stunned()).is_false()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(n[0]).is_equal(1)
	run.fx.free()


## 떨쳐내기는 남이 건 긴 기절을 지우지 않는다. 기절이 안 걸리면 묶인 것으로 치지 않는다 (재검토 12-26).
func test_shaking_off_keeps_other_stuns() -> void:
	var c := _open([[Vector2(60, 0), preload("res://data/enemies/jurchen_elite.tres")]])
	var e: Enemy = enemies[0]
	e._stun_left = 2.0
	var run := DeepSealRun.new(c, ctx, Vector2.ZERO, e, 0)
	while not run.finished:
		run.tick(DT)
	assert_bool(run.mine).is_false()
	assert_bool(e.has_meta(DeepSealRun.FREE)).is_false()
	run.fx._t += BossShake.DATA.shake_delay + 0.01
	BossShake.tick(e)
	assert_float(e._stun_left).is_greater(1.0)
	run.fx.free()


## 졸병은 박힌 동안 묶이고, 대장은 안 묶인다.
func test_who_is_held() -> void:
	for row: Array in [[SOLDIER, true], [BOSS, false]]:
		var c := _open([[Vector2(60, 0), row[0]]])
		enemies[0].health.current = 9999
		var run := DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[0], 0)
		while not run.finished:
			run.tick(DT)
		assert_bool(run.fx.bound() >= 0.0).is_equal(row[1])
		assert_bool(enemies[0]._stun_left > 0.0).is_equal(row[1])
		run.fx.free()


## 어떻게 끝나든 (다 걷힘 · 박힌 채 죽음 · 그림이 먼저 사라짐 · 재질 갈아 끼움) 몸은 잘린 채 남지 않는다 (검토 12-26).
func test_body_is_never_left_cut() -> void:
	for how: String in ["다 걷힘", "죽음", "사라짐", "재질"]:
		var c := _open([[Vector2(60, 0), preload("res://data/enemies/jurchen_elite.tres")]])
		var e: Enemy = enemies[0]
		var old := ShaderMaterial.new()
		old.shader = preload("res://shaders/enemy_live.gdshader")
		e.sprite.material = old
		var fx := DeepSealFx.spawn(ctx, e, Vector2.ZERO, c.seal_size)
		fx.sink(0.1, 0.6)
		e._stun_left = 0.6
		for i in 14:
			fx._process(DT)
		assert_float(fx.held()).is_greater(0.5)
		assert_float(old.get_shader_parameter(&"soil_cut")).override_failure_message(how).is_greater(0.5)
		var now := old
		match how:
			"다 걷힘":
				for i in 120:
					if not fx.is_queued_for_deletion():
						fx._process(DT)
			"죽음":
				e.health.current = 0
				fx._process(DT)
			"재질":
				now = old.duplicate()
				e.sprite.material = now
				fx._process(DT)
				assert_float(old.get_shader_parameter(&"soil_cut")).is_equal(0.0)
		fx.free()
		for m: ShaderMaterial in [old, now]:
			assert_float(m.get_shader_parameter(&"water_uv")).override_failure_message(how).is_greater(1.0)
			assert_float(m.get_shader_parameter(&"soil_cut")).override_failure_message(how).is_equal(0.0)
		assert_bool(e.has_meta(DeepSealFx.META)).is_false()


## 같은 적에게 두 번 찍히면 새 옥새가 몸을 맡고, 앞의 것이 사라져도 그대로다.
func test_second_seal_takes_over() -> void:
	var c := _open([[Vector2(60, 0), BOSS]])
	var a := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO, c.seal_size)
	a.sink(0.1)
	var b := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO, c.seal_size)
	b.sink(0.1)
	a.free()
	assert_object(enemies[0].get_meta(DeepSealFx.META)).is_same(b)
	b.free()
	assert_bool(enemies[0].has_meta(DeepSealFx.META)).is_false()


## 졸병뿐이면 고른 졸병이 박혀 못 움직인다.
func test_a_soldier_is_held() -> void:
	var c := _open([[Vector2(60, 0), SOLDIER]])
	var run := DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[0], 0)
	for i in 90:
		run.tick(DT)
	assert_bool(run.finished).is_true()
	assert_bool(enemies[0].is_stunned()).is_true()
	run.fx.free()


func test_nobody_and_cancel() -> void:
	var c := _open([])
	var run := DeepSealRun.new(c, ctx, Vector2.ZERO, null, 0)
	for i in 90:
		run.tick(DT)
	assert_bool(run.finished).is_true()
	assert_bool(run.fx.landed).is_true()  # 아무도 없으면 가운데
	run.fx.free()
	c = _open([[Vector2(60, 0), BOSS]])
	run = DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[0], 0)
	run.tick(DT)
	run.cancel()
	assert_bool(run.fx.is_queued_for_deletion()).is_true()  # 창이 닿기 전에 그만두면 아무것도 안 남긴다
	run = DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[0], 0)
	for i in 60:  # 둘째 쿵이 막 눌린 때: 아직 깊어지고 차오르는 중이다
		run.tick(DT)
		run.fx._process(DT)
		if run.taps == 2:
			break
	assert_int(run.taps).is_equal(2)
	assert_bool(run.fx.visible).is_true()
	var deep: float = run.fx._mat.get_shader_parameter("depth")
	var gold: float = run.fx._mat.get_shader_parameter("fill")
	assert_float(gold).is_between(0.001, 0.49)
	run.cancel()
	run.fx._process(DT)  # 새겨진 옥새는 더 깊어지지도 식지도 않고 그대로 옅어진다
	assert_float(run.fx._mat.get_shader_parameter("depth")).is_equal_approx(deep, 0.01)
	assert_float(run.fx._mat.get_shader_parameter("fill")).is_equal_approx(gold, 0.001)
	assert_float(run.fx._mat.get_shader_parameter("cool")).is_equal(0.0)
	assert_bool(run.fx.is_queued_for_deletion()).is_false()
	run.fx._process(DeepSealFx.FADE)
	assert_bool(run.fx.is_queued_for_deletion()).is_true()
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(0)


## 첫 쿵에 바로 그 적의 발밑에 얕게 닿고, 둘째 쿵에 조금 더, 쾅에 그 자리에서 깊이 박힌다. 찍히는 때와 맞는 때는 그대로 (위 시험).
func test_the_seal_shows_from_the_first_beat() -> void:
	var c := _open([[Vector2(60, 0), UnframedBoss.of(BOSS)]])
	var run := DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[0], 0)
	assert_object(run.fx.material).is_not_null()
	assert_bool(run.fx.landed).is_false()
	assert_bool(enemies[0].has_meta(DeepSealFx.META)).is_false()  # 아직 아무도 안 박혔다
	assert_bool(run.fx.visible).is_false()  # 창이 닿기 전엔 아무것도 없다
	var at := run.fx.global_position
	var seen: Array[float] = []
	var gold: Array[float] = []
	while not run.finished:
		run.tick(DT)
		run.fx._process(DT)
		seen.append(run.fx._mat.get_shader_parameter("depth"))
		gold.append(run.fx._mat.get_shader_parameter("fill"))
	for i in range(1, seen.size()):
		assert_float(seen[i]).is_greater_equal(seen[i - 1] - 0.01)  # 도로 떠오르지 않는다
		assert_float(gold[i]).is_greater_equal(gold[i - 1] - 0.001)  # 금빛은 차오르기만 한다
	assert_bool(run.fx.visible).is_true()
	assert_object(run.fx._slam).is_not_null()
	assert_float(gold[6]).is_equal(0.0)
	assert_float(gold[-1]).is_equal_approx(1.0, 0.001)
	assert_float(seen[6]).is_equal_approx(DeepSealFx.SHALLOW.x, 0.01)
	assert_int(run.taps).is_equal(c.beats - 1)
	assert_vector(run.fx.global_position).is_equal(at)
	run.fx.free()


## 쾅 전에 멀리 뛰어 나간 적은 그 발밑에 찍힌다. 조금 밀린 적은 닿은 자리 그대로.
func test_the_seal_lands_where_the_foe_is() -> void:
	for row: Array in [[Vector2(20, 0), true], [Vector2(90, 0), false]]:
		var c := _open([[Vector2(60, 0), BOSS]])
		var fx := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO, c.seal_size)
		fx.touch(0.0)
		var at := fx.global_position
		fx._process(1.0)  # 창이 닿았다
		var first := fx._slam
		enemies[0].global_position += row[0]
		fx.land()
		assert_bool(fx.global_position.is_equal_approx(at)).is_equal(row[1])
		assert_bool(fx._slam == first).is_equal(row[1])  # 그 자리면 난 금 그대로 벌컥, 옮겨 찍히면 새 금
		if row[1]:
			assert_float(first.jolt()).is_equal_approx(1.0, 0.001)
			assert_int(first.get_child_count()).is_equal(2)  # 흙이 다시 튄다
			first._process(SealSlamFx.KICK)
			assert_float(first.jolt()).is_equal_approx(0.0, 0.001)
		assert_vector(fx.global_position + fx._feet).is_equal_approx(enemies[0].global_position, Vector2(0.1, 0.1))
		fx.free()


## 쾅 전에 적이 다 죽어도 찍히는 순간의 흙과 금은 난다.
func test_the_soil_bursts_even_with_no_foe_left() -> void:
	var c := _open([[Vector2(60, 0), BOSS]])
	var fx := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO, c.seal_size)
	fx.touch(0.0)
	fx._process(1.0)
	assert_float(fx._slam.jolt()).is_equal(0.0)
	fx.foe = null
	fx.land()
	assert_float(fx._slam.jolt()).is_equal_approx(1.0, 0.001)
	fx.free()


## 새 옥새가 닿으면 다 쓴 앞 옥새만 걷는다: 꺼지는 가운데나 몸이 박혀 있으면 그대로.
func test_only_a_spent_seal_is_cleared() -> void:
	for row: Array in [[0.0, true], [0.05, true], [0.3, true], [1.0, false]]:
		var c := _open([[Vector2(60, 0), SOLDIER]])
		var old := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO, c.seal_size)
		old.sink(0.14, 0.6)
		old._up_at = 0.6
		old._t = row[0]
		var fresh := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO, c.seal_size)
		fresh.touch(0.0)
		assert_bool(old.visible).override_failure_message(str(row)).is_equal(row[1])
		old.free()
		fresh.free()


## 깊은 티 (35, 사용자 "깊은거 표만 좀 더 나게"): 쾅에 조금, 마지막에 네모째 확 꺼진다. 대장은 몸이 안 내려가고 땅만, 2D 졸병은 앞에 흙 턱이 선다.
func test_the_square_drops_and_only_chiefs_stand() -> void:
	assert_float(DeepSealFx.gorge(0.0, -1.0, 0.14)).is_equal(0.0)
	assert_float(DeepSealFx.gorge(0.2, -1.0, 0.14)).is_equal(DeepSealFx.GORGE)
	assert_float(DeepSealFx.gorge(0.9, 0.5, 0.14)).is_equal_approx(1.0, 0.01)
	for row: Array in [[SOLDIER, true], [BOSS, false]]:
		var c := _open([[Vector2(60, 0), row[0]]])
		var e: Enemy = enemies[0]
		var kids := e.get_child_count()
		var fx := DeepSealFx.spawn(ctx, e, Vector2.ZERO, c.seal_size)
		fx.sink(0.14, 0.6)
		e._stun_left = 0.6
		fx._process(0.2)
		assert_float(fx._mat.get_shader_parameter("gorge")).is_greater(0.9)
		assert_bool(DeepSealFx.depth(e) > 0.0).is_equal(row[1])
		assert_int(e.get_child_count() - kids).is_equal(1 if row[1] else 0)
		fx.free()
		await get_tree().process_frame
		assert_int(e.get_child_count()).is_equal(kids)
		assert_float(DeepSealFx.depth(e)).is_equal(0.0)


func test_depth() -> void:
	assert_float(DeepSealFx.pit(0.0, -1.0, 0.14)).is_equal(0.0)
	assert_float(DeepSealFx.pit(0.3, -1.0, 0.14)).is_equal(DeepSealFx.DENT)
	assert_float(DeepSealFx.pit(0.9, 0.5, 0.14)).is_equal_approx(DeepSealFx.PIT, 0.01)


## 옥새가 박히는 때에만 둘레의 판이 튄다. 다른 정복자의 땅과 새로 치는 쿵은 그대로다 (spring < 0).
func test_the_ground_springs_only_when_the_seal_lands() -> void:
	var fx: Node2D = auto_free(FxLayer.new())
	add_child(fx)
	var g := GwQuakeGround.stamp(fx, Vector2.ZERO, 270.0, 1.0, 2)
	var spring := func() -> float: return float((g.material as ShaderMaterial).get_shader_parameter("spring"))
	g._process(0.05)
	assert_float(spring.call()).is_less(0.0)
	g.lean_to(Vector2(0, 90), 0.2)
	g._process(0.1)
	assert_float(spring.call()).is_equal_approx(0.1, 0.001)
	g.beat(0.0)
	assert_float(spring.call()).is_less(0.0)
	g.free()
