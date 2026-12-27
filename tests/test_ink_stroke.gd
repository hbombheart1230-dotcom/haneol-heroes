extends GdUnitTestSuite
## 사임당 발묵의 붓길 (32): 넓게는 두꺼워지지 않고 길어진다, 완성은 같은 획을 한 번 더 비껴 긋는다. 그림과 판정은 같은 길.

const SA := preload("res://data/heroes/shin_saimdang.tres")


func _ctx() -> SkillContext:
	var p := Player.new()
	p.hero = SA.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(auto_free(p))
	var c := SkillContext.new()
	c.player = p
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return []
	var fx := FxLayer.new()
	add_child(auto_free(fx))
	c.fx = fx
	return c


## 완성 (32): 첫 획은 그대로, 조금 뒤 같은 꼬리에서 비낀 같은 두께의 둘째 획이 따로 친다. 고른 변형이 있거나 그새 쓰러지면 둘째 획은 없다.
func test_finish_draws_the_same_stroke_once_more_at_a_slant() -> void:
	var c := _ctx()
	var got := []
	for k in 4:  # 완성 전 · 완성 · 변형 · 완성 뒤 쓰러짐
		var ink := c.player.hero.kit.dash.duplicate() as InkBleedSkill
		ink.finish_ratio = 0.0 if k == 0 else 0.67
		ink.spatter_ratio = 1.0 if k == 2 else 0.0
		c.player.global_position = Vector2(c.player.hero.dash_distance, 0)
		c.player.set("_dash_start_pos", Vector2.ZERO)
		c.skill = ink
		ink.cast(c, 0.0)
		var first := _zones().map(func(z: DamageZone) -> Vector2: return z.global_position)
		if k == 3:
			(c.player.get_node("Health") as Health).current = 0
		for i in 15:
			await get_tree().physics_frame
		var all := _zones()
		got.append([first, all.size()])
		if k == 1:
			var tail: Vector2 = first[0]
			assert_int(all.size()).is_equal(first.size() * 2)
			var tip: DamageZone = all[-1]
			assert_float(tip.global_position.distance_to(tail)).is_equal_approx((first[-1] as Vector2).distance_to(tail), 0.1)
			assert_float(rad_to_deg(absf((tip.global_position - tail).angle_to(first[-1] - tail)))).is_between(12.0, 15.0)
			assert_float(tip.radius).is_equal_approx((all[0] as DamageZone).radius, 0.01)
			assert_int(tip.damage).is_greater(0)
		for z: Node in all:
			z.free()
	assert_array(got[1][0]).is_equal(got[0][0])
	assert_int(got[0][1]).is_equal((got[0][0] as Array).size())
	assert_int(got[2][1]).is_equal(got[0][1])
	assert_int(got[3][1]).is_less_equal(got[0][1])


func _zones() -> Array:
	return get_children().filter(func(z: Node) -> bool: return z is DamageZone and not z.is_queued_for_deletion())


## 발묵 넓게: 두께는 0장 그대로, 붓끝이 멈춘 영웅에게서 앞으로 160 / 220 / 280 / 340까지 (사용자 12-26 "너무 두꺼워지면 멋이 없더라", 12-27 "길게는 해도"). 한 적을 치는 사이는 장이 늘어도 길어지지 않는다.
func test_wide_ink_grows_longer_never_thicker() -> void:
	var c := _ctx()
	var ink := c.player.hero.kit.dash as InkBleedSkill
	var home := Vector2(c.player.hero.dash_distance, 0)  # 실제 내닫기 길이
	var gap := INF
	for n in 5:
		var d := ink.duplicate() as InkBleedSkill
		d.width = ink.width * ink.growth_size[n]
		d.ink_reach += 60.0 * n
		d.vfx_level = SkillRows.pack(0, n, 0) if n > 0 else 0
		c.player.global_position = home
		c.player.set("_dash_start_pos", Vector2.ZERO)
		var way := d.path(c)
		assert_vector(way[0]).is_equal(Vector2.ZERO)  # 꼬리는 그대로
		var tip := way[1].x - home.x + (d.width * SaInkPathFx.lead(n) if n > 0 else 0.0)
		assert_float(tip).is_equal_approx([0.0, 160.0, 220.0, 280.0, 340.0][n], 0.5)
		d.cast(c, 0.0)
		var zones := _zones()
		assert_vector((zones[-1] as Node2D).global_position).is_equal_approx(way[1], Vector2(0.1, 0.1))  # 그림과 판정은 같은 길
		for z: DamageZone in zones:
			# 그림: 0장은 그대로, 1장부터 붓길 한 줄이 진하고 웅덩이는 옅다
			assert_float(z.art_share).is_equal(1.0 if n == 0 else d.wide_side_ink)
			assert_float(z.radius_end * 2.0).is_less(115.0 * 2.0)
			assert_bool(z.color.is_equal_approx(ink.fx_color)).is_true()  # 먹 색은 늘 29의 그 색 (32)
			assert_float(z.interval).is_less_equal(gap)
		gap = (zones[0] as DamageZone).interval
		for z: Node in zones:
			z.free()


## 겨눈 내닫기: 먼 적 쪽으로 이미 뻗은 길도 장마다 더 나가되 붓끝은 영웅에게서 340 안.
func test_aimed_ink_also_grows_but_stays_within_reach() -> void:
	var c := _ctx()
	c.player.global_position = Vector2.ZERO
	c.set_meta(&"dash_aim", Vector2(120, 0))
	var was := 0.0
	for n in 5:
		var d := c.player.hero.kit.dash.duplicate() as InkBleedSkill
		d.width *= d.growth_size[n]
		d.ink_reach += 60.0 * n
		d.vfx_level = SkillRows.pack(0, n, 0) if n > 0 else 0
		var tip := d.path(c)[1].x + (d.width * SaInkPathFx.lead(n) if n > 0 else 0.0)
		assert_float(tip).is_greater(was)
		assert_float(tip).is_less_equal(StrongestFoe.PICK + 0.1)
		was = tip
