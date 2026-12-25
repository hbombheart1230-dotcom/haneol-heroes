extends CardsV4Rig
## 매화 넓게 (PlumTree, 32)와 다른 패: 0장·많이는 예전 그대로, 변형 '꽃잎 튐'과 겹쳐도 한 틱에 몰아 맞지 않는다.


func after_test() -> void:
	for c in get_children():
		if c is PlumTree:
			c.free()
	super()


func _count_ticks(e: Enemy) -> void:
	e.set_meta(&"log", {})
	e.health.damaged.connect(func(_e: Node, _t: HealthActionType.Enum, a: int, _i: int, _m: float, _ap: int) -> void:
		var log: Dictionary = e.get_meta(&"log")
		log[Engine.get_physics_frames()] = int(log.get(Engine.get_physics_frames(), 0)) + a)


## 한 적이 span틱 안에 맞은 가장 큰 피해.
func _burst(span: int) -> int:
	var most := 0
	for e: Enemy in enemies:
		var log: Dictionary = e.get_meta(&"log")
		for f: int in log:
			var sum := 0
			for g: int in log:
				sum += int(log[g]) if g >= f and g < f + span else 0
			most = maxi(most, sum)
	return most


func test_no_card_and_many_only_keep_the_old_plum() -> void:
	for level: int in [0, SkillRows.pack(0, 0, 0), SkillRows.pack(4, 0, 4)]:
		var got := []
		for share: float in [0.0, 0.1]:
			enemies.clear()
			var s := _build(SA).hero.kit.counter as PlumBlossomSkill
			assert_array([s.radius, s.damage, s.beats]).is_equal([260.0, 45, 5])
			s.vfx_level = level
			s.wind_share = share
			var near := _foe(Vector2(90, 0))
			var out := _foe(Vector2(0, 380))
			ctx.skill = s
			s.cast(ctx, 1.0)
			assert_array(get_children().filter(func(n: Node) -> bool: return n is PlumTree)).is_empty()
			for i in 90:
				await get_tree().physics_frame
			got.append([near.get_meta(&"n"), near.get_meta(&"raw"), out.get_meta(&"n")])
		assert_array(got[0]).is_equal([5, 45, 0])
		assert_array(got[1]).is_equal(got[0])


## 떼와 홀로 선 적 둘 다: 꽃잎 바람은 적마다 한 번이고, 꽃잎 튐이 닿는 틱에 더해지는 것은 바람 한 번 몫까지다.
func test_wind_and_petal_hop_do_not_pile_on_one_tick() -> void:
	for crowd: bool in [true, false]:
		var tick := []
		var tenth := []
		var total := []
		var bud := 0
		for share: float in [0.0, 0.1]:
			enemies.clear()
			var rb := _build(SA, {&"major_petal_hop": 1})
			var s := rb.hero.kit.counter as PlumBlossomSkill
			s.vfx_level = SkillRows.pack(4, 4, 0)
			s.wind_share = share
			bud = roundi(s.damage * share * 4)
			for i in 24 if crowd else 1:
				_count_ticks(_foe(Vector2.from_angle(i * 2.4) * (60.0 + 11.0 * i)))
			await _use(rb, &"counter", 1.6)
			tick.append(_burst(1))
			tenth.append(_burst(6))
			total.append(enemies.reduce(func(n: int, e: Enemy) -> int: return n + int(e.get_meta(&"raw")), 0))
		print("[plum-pile] %s 한 틱 %d → %d, 0.1초 %d → %d (바람 %d)" % ["떼" if crowd else "하나", tick[0], tick[1], tenth[0], tenth[1], bud])
		assert_int(tick[1]).is_less_equal(int(tick[0]) + bud)
		assert_int(tenth[1]).is_less_equal(int(tenth[0]) + bud)
		assert_int(total[1]).is_greater(int(total[0]))  # 꽃잎 바람이 정말 쳤다


## 넓게도 첫 타의 고리와 휘도는 먹은 0장과 같이 나오고 (꽃자리 그림만 없음), 졸병은 바람에 한 번 더 맞고 대장과 중장은 안 맞는다. 다시 0장이면 예전 그림.
func test_the_first_blow_keeps_its_ring_and_the_wind_spares_the_commanders() -> void:
	for row: Array in [[1, 0], [4, 0], [0, 0], [0, 4]]:
		var cards: int = row[0]
		enemies.clear()
		var s := _build(SA).hero.kit.counter as PlumBlossomSkill
		s.vfx_level = SkillRows.pack(maxi(cards, row[1]), cards, row[1])
		ctx.fx = auto_free(FxLayer.new())
		add_child(ctx.fx)
		var e := _foe(Vector2(0, 20))
		var big := [_foe(Vector2(20, 0), BOSS), _foe(Vector2(-20, 0), MID)]
		var tree := _cast(s)
		var fields := get_children().filter(func(n: Node) -> bool: return n is DamageZone and not n.is_queued_for_deletion())
		assert_bool((fields.back() as DamageZone).no_art).is_equal(cards > 0)
		assert_bool(s.impact_art).is_true()
		assert_str(s.vfx_impact.resource_path).is_equal("res://data/vfx/skill/shin_saimdang_plum.tres")  # 넓게 그림으로 바꿨다가 되돌린다
		assert_bool(tree != null).is_equal(cards > 0)
		assert_bool(ctx.fx._fx.any(func(f: Dictionary) -> bool: return f["kind"] == "ring")).is_true()
		await _wait(100)
		assert_int(e.get_meta(&"n")).is_equal(5 + mini(cards, 1))
		assert_array(big.map(func(b: Enemy) -> int: return b.get_meta(&"n"))).is_equal([5, 5])
		_clear_trees()


## 누른 순간의 배율을 지키고, 무적인 동안 지나간 바람은 몫을 쓰지 않는다.
func test_wind_keeps_the_cast_mult_and_spares_the_invulnerable() -> void:
	var s := _build(SA).hero.kit.counter as PlumBlossomSkill
	s.vfx_level = SkillRows.pack(1, 1, 0)
	var e := _foe(Vector2(0, 20))
	e._damage_mult = 2.0
	var tree := _cast(s)
	tree.set_physics_process(false)
	await _wait(60)
	var main_hit := int(e.get_meta(&"raw"))
	e._damage_mult = 0.0
	tree._strike(e)
	assert_int(e.get_meta(&"raw")).is_equal(main_hit)
	e._damage_mult = 1.0
	tree._strike(e)
	assert_int(int(e.get_meta(&"raw")) - main_hit).is_equal(roundi(s.damage * s.wind_share * 2.0))
	tree._strike(e)
	assert_int(int(e.get_meta(&"raw")) - main_hit).is_equal(roundi(s.damage * s.wind_share * 2.0))


func _clear_trees() -> void:
	for n in get_children():
		if n is PlumTree:
			n.free()


func _cast(s: PlumBlossomSkill) -> PlumTree:
	ctx.skill = s
	s.cast(ctx, 1.0)
	var trees := get_children().filter(func(n: Node) -> bool: return n is PlumTree and not n.is_queued_for_deletion())
	return trees.back() as PlumTree if not trees.is_empty() else null


func _wait(ticks: int) -> void:
	for i in ticks:
		await get_tree().physics_frame
