extends CardsV4Rig
## 정복자 몰아치기 '깊은 옥새' (32): 王은 가운데 하나뿐이고 (35), 금 하나가 가장 센 적에게 달려가 박는다. 그 적만 한 번 더 맞고, 바깥으로 솟는 땅은 같이 나오지 않는다.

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


func test_cast_sends_one_crack_to_the_strongest() -> void:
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
	assert_vector(run.fx.global_position).is_equal_approx(enemies[1].global_position, Vector2(0.5, 0.5))  # 그 적의 발밑이 꺼진다
	assert_bool(enemies[1].has_meta(DeepSealFx.META)).is_true()
	run.fx.free()
	assert_bool(enemies[1].has_meta(DeepSealFx.META)).is_false()  # 그림이 사라지면 몸은 땅 위로


## 고른 적이 먼저 쓰러지면 (찍히기 전 · 찍힌 뒤) 다시 고른다. 새로 고른 적도 마지막 쾅에 안 날아가게 바꿔 적는다 (검토 12-26).
func test_target_dying_first_moves_the_crack() -> void:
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
		var c := _open([[Vector2(60, 0), BOSS]])
		var e: Enemy = enemies[0]
		var old := ShaderMaterial.new()
		old.shader = preload("res://shaders/enemy_live.gdshader")
		e.sprite.material = old
		var fx := DeepSealFx.spawn(ctx, e, Vector2.ZERO)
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
	var a := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO)
	a.sink(0.1)
	var b := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO)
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
	assert_bool(run.fx.landed).is_true()
	assert_bool(run.fx.path.is_empty()).is_true()  # 아무도 없으면 금도 꺼진 땅도 없다 (가운데 옥새만 꺼진다)
	run.fx.free()
	c = _open([[Vector2(60, 0), BOSS]])
	run = DeepSealRun.new(c, ctx, Vector2.ZERO, enemies[0], 0)
	run.tick(DT)
	run.cancel()
	assert_bool(run.fx.is_queued_for_deletion()).is_true()  # 금이 떠나기 전에 그만두면 아무것도 안 남긴다
	assert_int(int(enemies[0].get_meta(&"n"))).is_equal(0)


## 가운데 옥새 하나를 놓는다.
func _middle(at: Vector2 = Vector2.ZERO) -> ConquerorSealFx:
	var seal: ConquerorSealFx = auto_free(ConquerorSealFx.new())
	seal.size = 290.0
	seal.center = at
	seal._tex = preload("res://assets/vfx/gw_seal.png")
	add_child(seal)
	seal.global_position = at
	seal.press(1.0)
	return seal


## 금은 가운데 옥새의 테두리에서 떠나 적의 발에서 끝난다. 적이 옥새 위에 서 있으면 가장 가까운 모서리에서.
func test_the_crack_runs_from_the_seal_to_the_foe() -> void:
	for at: Vector2 in [Vector2(260, 40), Vector2(-90, -240), Vector2(70, 30), Vector2(-20, 90)]:
		var c := _open([[at, SOLDIER]])
		assert_object(c).is_not_null()
		var seal := _middle()
		var fx := DeepSealFx.spawn(ctx, enemies[0], Vector2.ZERO)
		assert_bool(fx.path.is_empty()).is_true()  # 마지막 쾅까지는 적에게 아무것도 안 그린다
		fx.land(seal, 0.16)
		assert_vector(fx.global_position).is_equal_approx(enemies[0].global_position, Vector2(0.1, 0.1))
		assert_vector(fx.path[-1]).is_equal(Vector2.ZERO)
		var from := fx.global_position + fx.path[0]
		assert_float(maxf(absf(from.x), absf(from.y))).override_failure_message(str(at)).is_equal_approx(seal.size * 0.5 * 0.95, 0.5)
		assert_float(from.dot(at)).is_greater(0.0)  # 적 쪽에서
		fx._process(0.16)
		assert_float(fx._mat.get_shader_parameter("run")).is_greater_equal(1.0)
		assert_float(fx._mat.get_shader_parameter("sunk")).is_equal(0.0)  # 금이 닿은 뒤에 꺼진다
		assert_object(fx._slam).is_null()
		fx.sink(0.14, 0.6)
		enemies[0]._stun_left = 0.6
		fx._process(0.15)
		assert_float(fx._mat.get_shader_parameter("sunk")).is_equal(1.0)
		assert_object(fx._slam).is_not_null()  # 꺼지는 순간의 흙
		fx.free()
		seal.free()


## 변형의 표: 가운데 옥새가 쾅보다 더 깊이 꺼지고 더 진한 금이 다시 찬다. 한 번만, 자리는 그대로.
func test_the_middle_seal_sinks_once_more() -> void:
	var seal := _middle(Vector2(30, 10))
	seal._process(ConquerorSealFx.CONTACT + 0.001)
	seal._process(0.2)
	assert_float(seal._mat.get_shader_parameter("depth")).is_equal(ConquerorSealFx.BOOM)
	assert_float(seal._mat.get_shader_parameter("rich")).is_equal(0.0)
	var deep := ConquerorSealFx.BOOM
	seal.deepen(0.14)
	for i in 12:
		seal._process(DT)
		var now: float = seal._mat.get_shader_parameter("depth")
		assert_float(now).is_greater_equal(deep - 0.01)
		deep = now
	assert_float(deep).is_equal(ConquerorSealFx.DEEPEST)
	assert_float(seal._mat.get_shader_parameter("rich")).is_equal(1.0)
	assert_int(seal.presses).is_equal(1)
	var t := seal._t
	seal.deepen(0.14)
	assert_float(seal._t).is_equal(t)
	assert_vector(seal.global_position).is_equal(Vector2(30, 10))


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
