extends TrailDamageRig
## 낙뢰 몰아치기 '벼락 기둥' (32): 기둥 하나가 가장 센 적 위에 서서 점점 굵어지며 거듭 치고, 둘레 적은 덜 맞는다.


## 메인 12-26: 대장 하나 1.2~1.3, 떼 0.7~0.85. 시험은 ±0.05까지 받는다 (메인 12-27).
@warning_ignore("unused_parameter")
func test_wins_on_a_boss_and_is_weaker_on_a_crowd(timeout := 900000) -> void:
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
		var form := await _total(&"bolt_pillar", row[1])
		k[row[0]] = float(form) / maxi(full, 1)
		print("[form-dmg] bolt_pillar %s 완성 %d 변형 %d %.2f배" % [row[0], full, form, k[row[0]]])
	k["대장 하나"] = float(_sum(await _on_boss(&"bolt_pillar"))) / maxi(_sum(await _on_boss(&"")), 1)
	print("[form-dmg] bolt_pillar 대장 하나 %.2f배" % k["대장 하나"])
	assert_float(k["대장 하나"]).is_between(1.15, 1.35)
	assert_float(k["흩어진 떼 열"]).is_between(0.65, 0.9)
	assert_float(k["뭉친 떼 열"]).is_between(0.65, 0.9)


func _hits(e: Enemy) -> int:
	return int(e.get_meta(&"n", 0))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


## 맞는 곳 = 보이는 그림 (검토 12-26): 기둥이 꽂힌 적이 옮겨 가면 옛 자리의 적은 안 맞고 새 자리의 적이 맞는다. 완성도 같다.
func test_hits_follow_the_foe_it_stands_on() -> void:
	for form: Dictionary in [{}, {&"bolt_pillar": 1}]:
		enemies.clear()
		var all := {&"bolt_more": 3, &"bolt_power": 3, &"major_pillar": 1}
		all.merge(form)
		var rb := _build(GW, all)
		_foe(Vector2(90, 0), BOSS)
		_foe(Vector2(130, 0), SOLDIER)
		_foe(Vector2(-300, 40), SOLDIER)
		ctx.skill = rb.hero.kit.charge
		ctx.skill.cast(ctx, 1.0)
		await _frames(45)
		var boss: Enemy = enemies[0]
		boss.global_position = Vector2(-300, 0)
		await _frames(20)
		var was := enemies.map(_hits)
		var at := PackedVector2Array()  # 화약통·들불이 듣는 자리 (메인 12-26: 기둥이 실제로 닿을 때만)
		var hear := func(e: StringName, pos: Vector2, _r: float) -> void:
			if e != SkillContext.STRIKE:  # 친 적마다 그 자리에서 나는 소식은 따로 (31)
				at.append(pos)
		ElementEvents.listen(hear)
		await _frames(30)
		ElementEvents.unlisten(hear)
		assert_int(at.size()).is_greater(0)
		for pos in at:
			assert_float(pos.distance_to(boss.global_position)).is_less(1.0)
		assert_int(_hits(enemies[1])).is_equal(was[1])
		assert_int(_hits(enemies[2])).is_greater(was[2])
		assert_int(_hits(boss)).is_greater(was[0])
		await _frames(90)


## 꽂히기 전에 옮겨 가다 쓰러진 적: 시전 때 자리가 아니라 마지막으로 보인 자리에 꽂힌다 (그림이 서는 곳, 검토 12-26).
func test_a_foe_that_falls_first_leaves_its_last_place() -> void:
	_build(GW)
	var en := _foe(Vector2(90, 0), SOLDIER)
	var mark := FoeMark.on(en)
	en.global_position = Vector2(-120, 30)
	await _frames(2)
	en.free()
	assert_vector(mark.now()).is_equal(Vector2(-120, 30))


## 변형은 340 안에서 고른다: 더 먼 대장에게 기술이 통째로 가지 않는다.
func test_picks_within_reach() -> void:
	_build(GW)
	var near := _foe(Vector2(90, 0), SOLDIER)
	var far := _foe(Vector2(420, 0), BOSS)
	var all: Array[Enemy] = [near, far]
	assert_object(FoeMark.pick(all, Vector2.ZERO, true)).is_same(near)
	assert_object(FoeMark.pick(all, Vector2.ZERO, false)).is_same(far)
	var only: Array[Enemy] = [far]
	assert_object(FoeMark.pick(only, Vector2.ZERO, true)).is_null()  # 닿는 데에 아무도 없으면 기둥을 세우지 않는다
	far.global_position = Vector2(300, 0)
	assert_object(FoeMark.pick(all, Vector2.ZERO, true)).is_same(far)


func test_the_pillar_swells_and_the_ground_with_it() -> void:
	var p: StandBoltFx = auto_free(StandBoltFx.new())
	p.wait = 0.2
	p.stand = 1.0
	p.grow = 2.0
	assert_float(p.swell()).is_equal(1.0)
	p._t = 0.7
	assert_float(p.swell()).is_equal_approx(1.5, 0.001)
	p._t = 5.0
	assert_float(p.swell()).is_equal(2.0)


## 범위 규칙 (32): 변형의 기둥 둘레도 영웅에서 기술의 끝(480 = 24판의 460 + 적 몸) 안의 적만 맞는다.
func test_bystander_past_the_end_is_safe() -> void:
	var rb := _build(GW, {&"bolt_more": 3, &"bolt_power": 3, &"major_pillar": 1, &"bolt_pillar": 1})
	_foe(Vector2(440, 0), BOSS)
	var close := _foe(Vector2(430, 50), SOLDIER)
	var far := _foe(Vector2(490, 0), SOLDIER)
	ctx.skill = rb.hero.kit.charge
	var mark := FoeMark.on(enemies[0])
	var rake := WaveRake.standalone(ctx, Vector2.ZERO, 0.05)
	(ctx.skill as LightningSkill)._strike_at(ctx, rake, mark, 90.0, 20)
	await _frames(30)
	assert_int(_hits(close)).is_greater(0)
	assert_int(_hits(far)).is_equal(0)


## 범위 규칙 (32): 변형은 잔벼락도 기술을 낸 자리에서 기술의 끝(480) 안에만 떨어지고, 떨어지는 순간에도 그 밖의 적은 안 맞는다.
## 안에 아무도 없으면 밖으로 안 간다. 완성도 같은 끝까지 닿는다.
func test_small_bolts_of_the_forms_stay_within_the_end() -> void:
	for form: StringName in [&"", &"bolt_pillar", &"bolt_leap"]:
		for with_boss: bool in [true, false]:
			enemies.clear()
			var all := {&"bolt_more": 3, &"bolt_power": 3, &"major_pillar": 1}
			if form != &"":
				all[form] = 1
			var rb := _build(GW, all)
			if with_boss:
				_foe(Vector2(100, 0), BOSS)
				_foe(Vector2(-460, 0), SOLDIER)  # 고른 벼락 곁, 끝 바로 안
				_foe(Vector2(-490, 0), SOLDIER)
			var far: Array[Enemy] = []
			for i in 8:
				far.append(_foe(Vector2.from_angle(TAU * (i + 0.5) / 8.0) * ((500.0 if form != &"" else 360.0) + 12.0 * i), SOLDIER))
			var at := PackedVector2Array()
			var hear := func(e: StringName, pos: Vector2, _r: float) -> void:
				if e != SkillContext.STRIKE:
					at.append(pos)
			ElementEvents.listen(hear)
			ctx.skill = rb.hero.kit.charge
			ctx.skill.cast(ctx, 1.0)
			await _frames(150)
			ElementEvents.unlisten(hear)
			if form == &"":
				assert_int(far.reduce(func(n: int, e: Enemy) -> int: return n + _hits(e), 0)).is_greater(0)
				continue
			for e in far:
				assert_int(_hits(e)).override_failure_message("%s: 끝 밖의 적이 맞음" % form).is_equal(0)
			for pos in at:
				assert_float(pos.length()).override_failure_message("%s: 끝 밖에 벼락 그림" % form).is_less_equal(ctx.skill.reach_end())
			if with_boss:
				assert_int(at.size()).override_failure_message("%s: 잔벼락이 안 떨어짐" % form).is_greater(1)
				assert_int(_hits(enemies[0])).is_greater(0)
				assert_int(_hits(enemies[2])).is_equal(0)


## 마지막 타 (38): 변형의 기둥은 거듭 치는 것의 마지막 때를 알고 그 뒤 LAST_HOLD만큼 더 선다. 완성은 그런 때가 없다 (그림 그대로).
func test_the_last_blow_is_known_to_the_pillar_of_the_form_only() -> void:
	for form: bool in [true, false]:
		enemies.clear()
		var all := {&"bolt_more": 3, &"bolt_power": 3, &"major_pillar": 1}
		if form:
			all[&"bolt_pillar"] = 1
		var rb := _build(GW, all)
		_foe(Vector2(90, 0), BOSS)
		ctx.skill = rb.hero.kit.charge
		var sk := ctx.skill as LightningSkill
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		sk.cast(ctx, 1.0)
		var posts := ctx.fx.get_children().filter(func(n: Node) -> bool: return n is StandBoltFx and not n.is_queued_for_deletion())
		assert_int(posts.size()).is_equal(1)
		var p: StandBoltFx = posts[0]
		p.set_process(false)
		var last := sk.pillar_gap * (sk.pillar_strikes - 1)
		assert_float(p.last).is_equal_approx(last if form else 0.0, 0.001)
		assert_float(p.stand).is_equal_approx(last + StandBoltFx.TAIL + (StandBoltFx.LAST_HOLD if form else 0.0), 0.001)
		assert_bool(p._pierce != null).is_equal(form)
		p._process(p.wait - GwStorm.FALL * 0.5)
		p._process(GwStorm.FALL * 0.5)
		if form:  # 꿰뚫는 겹이 정말 기둥에 이어져 있다 (39)
			assert_array(p._layers.map(func(l: GwStormLayer) -> bool: return l.visible)).is_equal([false, true])
			for i in 6:
				p._process(1.0 / 60.0)
			assert_array(p._layers.map(func(l: GwStormLayer) -> bool: return l.visible)).is_equal([true, false])
			var s := GwStorm.of(ctx.fx)
			var lit: int = s._behind[&"burst"].live()
			StandBoltFx.foot(s, Vector2.ZERO, 80.0)
			assert_int(s._behind[&"burst"].live()).is_equal(lit + 2)
			assert_int(s._burst.live()).is_equal(0)
		p.free()
		await _frames(150)


## 변형의 큰 벼락 (39): 기둥·솟는 빛·큰 불꽃은 몸 뒤 겹에, 작은 불꽃 하나만 몸 위에. 그 밖의 큰 벼락은 예전 겹 그대로.
func test_the_big_bolt_of_a_form_stands_behind_the_foe() -> void:
	for behind: bool in [true, false]:
		var s := GwStorm.new()
		add_child(auto_free(s))
		s.set_process(false)
		s.fall(Vector2.ZERO, 0.0, true, false, 3, 1.0, 0.1, 0.0, behind)
		s.land_big(Vector2.ZERO, 100.0, false, false, behind)
		assert_int(s._pierce.front.live()).is_equal(1 if behind else 0)
		assert_int(s._big.live() + s._shafts.live() + s._burst.live()).is_equal(0 if behind else 3)
		assert_int(s._sparks.live()).is_equal(1 if behind else 3)
		assert_int(s._behind.values().reduce(func(n: int, l: GwStormLayer) -> int: return n + l.live(), 0)).is_equal(6 if behind else 0)
		for l: GwStormLayer in s._behind.values():
			assert_object(l.get_parent()).is_same(s._under)


## 꿰뚫는 순간 (39): 닿기 전과 닿은 뒤 세 틀은 앞 겹만, 그 뒤 옅어지며 뒤 겹만. 멈칫(시간 0.05배) 동안에도 같은 틀 수다.
func test_the_front_of_the_pillar_lasts_three_frames_even_in_hit_stop() -> void:
	for slow: float in [1.0, 0.05]:
		var s := GwStorm.new()
		add_child(auto_free(s))
		s.set_process(false)
		s.fall(Vector2.ZERO, 0.0, true, false, 3, 1.0, 0.49, 0.0, true)
		var p := s._pierce
		var keep := Engine.time_scale
		p.tick(0, 1.0 / 60.0)
		assert_bool(p.front.visible and not p.back.visible).is_true()
		Engine.time_scale = slow  # 닿는 틀에 멈칫이 걸린다: 그 틀의 delta는 아직 앞 배율이다
		for blow in [1, 2]:
			for i in 6:
				p.tick(blow, (1.0 if blow == 1 and i == 0 else slow) / 60.0)
				assert_bool(p.back.visible).override_failure_message("뒤 겹 %d번째 틀" % i).is_equal(i >= 3)
				assert_bool(p.front.visible).override_failure_message("앞 겹 %d번째 틀" % i).is_equal(i < 5)
		Engine.time_scale = keep


func test_blows_of_the_standing_pillar() -> void:
	var p: StandBoltFx = auto_free(StandBoltFx.new())
	p.wait = 0.2
	p.last = 0.6
	for x: Array in [[0.1, 0], [0.21, 1], [0.7, 1], [0.81, 2]]:
		p._t = x[0]
		assert_int(p.blows()).is_equal(x[1])
