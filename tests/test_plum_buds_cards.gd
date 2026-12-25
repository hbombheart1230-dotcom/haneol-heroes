extends CardsV4Rig
## 매화 넓게 (PlumBuds, 32)와 다른 패: 0장·많이는 예전 그대로, 변형 '꽃잎 튐'과 겹쳐도 한 틱에 몰아 맞지 않는다.


func after_test() -> void:
	for c in get_children():
		if c is PlumBuds:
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
		for share: float in [0.0, 0.4]:
			enemies.clear()
			var s := _build(SA).hero.kit.counter as PlumBlossomSkill
			assert_array([s.radius, s.damage, s.beats]).is_equal([260.0, 45, 5])
			s.vfx_level = level
			s.bud_share = share
			var near := _foe(Vector2(90, 0))
			var out := _foe(Vector2(0, 380))
			ctx.skill = s
			s.cast(ctx, 1.0)
			assert_array(get_children().filter(func(n: Node) -> bool: return n is PlumBuds)).is_empty()
			for i in 90:
				await get_tree().physics_frame
			got.append([near.get_meta(&"n"), near.get_meta(&"raw"), out.get_meta(&"n")])
		assert_array(got[0]).is_equal([5, 45, 0])
		assert_array(got[1]).is_equal(got[0])


## 떼와 홀로 선 적 둘 다: 작은 매화는 꽃마다 한 번이고, 꽃잎 튐이 닿는 틱에 더해지는 것은 꽃 하나 몫까지다.
func test_buds_and_petal_hop_do_not_pile_on_one_tick() -> void:
	for crowd: bool in [true, false]:
		var tick := []
		var tenth := []
		var bud := 0
		for share: float in [0.0, 0.4]:
			enemies.clear()
			var rb := _build(SA, {&"major_petal_hop": 1})
			var s := rb.hero.kit.counter as PlumBlossomSkill
			s.vfx_level = SkillRows.pack(4, 4, 0)
			s.bud_share = share
			bud = roundi(s.damage * share)
			for i in 24 if crowd else 1:
				_count_ticks(_foe(Vector2.from_angle(i * 2.4) * (60.0 + 11.0 * i)))
			await _use(rb, &"counter", 1.6)
			tick.append(_burst(1))
			tenth.append(_burst(6))
		print("[plum-pile] %s 한 틱 %d → %d, 0.1초 %d → %d (꽃 하나 %d)" % ["떼" if crowd else "하나", tick[0], tick[1], tenth[0], tenth[1], bud])
		assert_int(tick[1]).is_less_equal(int(tick[0]) + bud)
