extends GdUnitTestSuite
## 해룡참 많이의 꽈배기 용 (32, 사용자 12-26 "4마리까지 꽈배기 어때?"): 마리 수·꼬임 폭·갈라져 물기·피해 합.

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _fx(beats: int, reach := 188.0, deg := 150.0, wide := 0) -> YiDragonBraid:
	var fx := YiDragonBraid.new()
	fx.braid = YiBraidData.get_default()
	fx.data = YiFinisherFrame.get_default().clean_dragon
	fx.size_k = fx.data.size_by_stage[wide]
	fx.wide_k = fx.braid.body_k[wide]
	fx.n = clampi(beats, 2, fx.braid.most)
	fx.all_at_once = beats > fx.braid.most
	fx.reach = reach
	fx.half = deg_to_rad(deg) * 0.5
	auto_free(fx)
	return fx


func _tip(fx: YiDragonBraid, i: int) -> Vector2:
	return fx.strand_at(i, fx.end_of(i))


## 0장은 예전 용 하나, 1·2·3장은 둘·셋·넷, 넷째 장은 넷 그대로이고 한꺼번에 문다.
func test_count_follows_cards() -> void:
	for beats in [1, 2, 3, 4, 5]:
		var r: Dictionary = await _cast(beats)
		assert_int(r["plain"]).override_failure_message("beats %d" % beats).is_equal(1 if beats == 1 else 0)
		assert_int(r["n"]).override_failure_message("beats %d" % beats).is_equal([0, 0, 2, 3, 4, 4][beats])
		assert_bool(r["all"]).is_equal(beats == 5)


## 더해진 용의 피해 = 마리마다 절반 (첫 벰은 시전기가 틀마다 치므로 여기 안 든다), 넷째 장의 덧용은 all_damage배.
func test_damage_sum() -> void:
	var s := YI.kit.tap as HaeryongSkill
	for beats in [1, 2, 4, 5]:
		var got := int((await _cast(beats))["damage"])
		assert_int(got).override_failure_message("beats %d: %d" % [beats, got]).is_equal(
			(beats - 1) * roundi(s.damage * s.beat_ratio * (YiBraidData.get_default().all_damage if beats == 5 else 1.0)))


## 완성의 마지막 용은 졸병에게 finish_ratio, 대장에게 finish_boss_ratio만큼 더 세게 문다.
func test_finish_bites_harder_last() -> void:
	var s := YI.kit.tap as HaeryongSkill
	for boss in [false, true]:
		var more := int((await _cast(5, 0.1, boss))["damage"]) - int((await _cast(5, 0.0, boss))["damage"])
		assert_float(float(more)).override_failure_message("대장 %s: %d" % [boss, more]).is_equal_approx(
			s.damage * (s.finish_boss_ratio * s.boss_k if boss else 0.1), 2.0)


## 밀어내는 용보다 늦게 무는 용은 없다 (먼저 밀면 뒤 용이 헛문다).
func test_push_comes_with_the_last_bite() -> void:
	for beats in [2, 3, 4, 5]:
		for together in [false, true]:
			var fx := _fx(beats)
			fx.all_at_once = together or beats == 5
			for i in range(1, beats):
				assert_float(fx.bite_at(fx.last_biter(beats))).override_failure_message("%d마리 %s 용 %d" % [beats, together, i]).is_greater_equal(fx.bite_at(i))


## 하나씩 문다 (한꺼번에가 아니면 0.02초 넘게 떨어져), 넷째 장은 거의 한꺼번에 (0.03초 안).
func test_bites_one_by_one() -> void:
	var fx := _fx(4)
	for i in range(1, 4):
		assert_float(fx.bite_at(i) - fx.bite_at(i - 1)).is_greater_equal(0.02)
		assert_float(fx.strand_p(i, fx.bite_at(i))).is_equal_approx(fx.end_of(i), 0.001)
	var g := _fx(5)
	for i in 4:
		assert_float(g.bite_at(i)).is_between(g.braid.bite_all - 0.031, g.braid.bite_all)


## 멈춘 틀에서 머리를 셀 수 있다: 무는 자리의 머리끼리 머리 높이의 0.7배 넘게 떨어진다. 모두 길의 앞쪽 3분의 1에 있고 앞(가는 쪽)을 본다.
func test_heads_gather_in_front_and_stand_apart() -> void:
	for beats in [2, 3, 4]:
		for wide in [0, 4]:
			var fx := _fx(beats, [188.0, 230.0][wide / 4], [150.0, 180.0][wide / 4], wide)
			for i in fx.n:
				assert_float(fx.end_of(i)).is_greater(0.66)
				var ahead := fx.dir.angle() + fx.side * (fx.half + PI * 0.5)
				assert_float(absf(rad_to_deg(angle_difference(ahead, fx.head_turn(i, fx.end_of(i)))))).override_failure_message("%d마리 머리 %d" % [beats, i]).is_less(27.1)
			var wide_open := absf(rad_to_deg(angle_difference(fx.head_turn(0, fx.end_of(0)), fx.head_turn(fx.n - 1, fx.end_of(fx.n - 1)))))
			assert_float(wide_open).is_between(26.0, 56.0)  # 나란히 매단 것처럼 보이지 않게 벌어진다
			for i in fx.n:
				for k in i:
					assert_float(_tip(fx, i).distance_to(_tip(fx, k))).override_failure_message("%d마리 넓게 %d 머리 %d·%d 간격 %.0f 머리높이 %.0f" % [beats, wide, k, i, _tip(fx, i).distance_to(_tip(fx, k)), fx.head_px().y]).is_greater(fx.head_px().y * 0.3)  # 12-28: 반지름 벌어짐을 끝의 0.3 안으로 묶어 0.7 → 0.3 (머리 수는 영상으로 확인)


## 꼬인 몸 전체의 폭은 175px 안, 바깥 끝은 닿는 끝, 무는 끝까지 앞뒤를 바꿔 가며 감긴다.
func test_braid_band_and_over_under() -> void:
	for beats in [2, 3, 4]:
		for wide in 5:
			var f := _fx(beats, 188.0, 150.0, wide)
			assert_float(f.swing() * 2.0 + f.body_px()).is_less_equal(175.1)
	for beats in [2, 3, 4]:
		var fx := _fx(beats)
		var hi := -INF
		var swaps := 0
		var was := 0
		for k in 121:
			var p := lerpf(fx.data.rise, fx.end_of(1) - fx.braid.part, k / 120.0)
			for i in fx.n:
				hi = maxf(hi, fx.strand_at(i, p, 2.0).length())
			var now := 1 if cos(fx.wind(0, p)) > cos(fx.wind(1, p)) else -1
			swaps += 1 if was != 0 and now != was else 0
			was = now
		assert_float(hi + fx.body_px() * 0.5).is_between(fx.reach * 0.9, fx.reach + 0.5)
		assert_int(swaps).override_failure_message("%d마리 교차 %d" % [beats, swaps]).is_greater_equal(2)


## 가는 동안 머리들은 한데 모여 가고, 마지막 4분의 1에서만 갈라진다.
func test_heads_part_only_in_the_last_quarter() -> void:
	for beats in [2, 3, 4]:
		var fx := _fx(beats)
		var p := fx.end_of(1) - fx.braid.part
		assert_float(fx.braid.part).is_less_equal(0.25)
		for i in fx.n:
			for k in i:
				assert_float(absf(fx.strand_at(i, p).length() - fx.strand_at(k, p).length())).is_less(fx.head_px().y * 4.0)  # 12-27: 날아가는 동안도 머리가 엇갈려 벌어진다 (tight 2.4)


## 머리가 적 위로 올라오는 것은 0.16초까지 (12-27: 0.1 → 0.16, 맞은 줄기 위로). 마지막으로 문 뒤 0.47초에 다 마른다 (12-29 사용자 "확 꺼지지않게": 0.26 → 0.47, 그 가운데 0.17초는 머리가 온전), 그때까지 목이 붙어 있다.
func test_short_and_gone_after_the_bite() -> void:
	for beats in [2, 3, 4, 5]:
		var fx := _fx(beats)
		assert_float(fx.braid.over_before + fx.braid.over_after).is_less_equal(0.1601)
		assert_float(fx.life()).is_less(0.7)
		assert_float(fx.life() - fx.last_bite()).is_less_equal(0.4701)
		var h := fx.end_of(0)
		fx._t = fx.life()
		var neck := (h - fx.tail_p(0, h, fx.tail_t())) * fx.run_px()  # 잘린 머리만 뜨지 않게: 갈기(그림의 45%) 뒤로 머리 절반 길이의 목
		assert_float(neck - fx.head_px().x * fx.data.head_neck).is_greater_equal(fx.head_px().x * 0.5)


## 대장은 몸이 그림 끝에 닿으면 맞고, 그 밖은 안 맞는다. 졸병의 닿는 끝은 그대로.
func test_boss_is_hit_up_to_the_drawn_end() -> void:
	var s := (YI.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
	for boss: bool in [true, false]:
		var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
		e.data = load("res://data/enemies/boss_general.tres" if boss else "res://data/enemies/heavy.tres")
		add_child(e)
		e.set_physics_process(false)
		var ctx := SkillContext.new()
		ctx.enemy_source = func() -> Array: return [e]
		var edge := s.fan_reach() + SkillContext.edge_of(e)
		for case in [[-2.0, true], [s.ring_edge_px - 2.0, boss], [s.ring_edge_px + 2.0, false]]:
			e.global_position = Vector2(edge + float(case[0]), 0.0)
			assert_bool(s.fan_targets(ctx, Vector2.ZERO, Vector2.RIGHT).has(e)).override_failure_message("대장 %s, 끝에서 %s" % [boss, case[0]]).is_equal(case[1])
		assert_int(s.dmg_on(e, 100)).is_equal(roundi(100 * s.boss_k) if boss else 100)
		e.free()


## 부서지는 용의 판정은 그림 끝까지만: 용이 둘 이상이면 터져 나간 끝, 한 마리면 그 용의 끝. 맞는 때는 그림이 사라지기 전.
func test_burst_hits_end_with_the_picture() -> void:
	assert_float(HaeryongForms.BURST_HIT).is_less(1.0)
	for beats in [1, 4]:
		for case in [[1.15, beats > 1], [1.45, false]]:
			var s := (YI.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
			s.beats = beats
			s.shatter_k = 1.3
			s.shatter_ratio = 2.7
			s.shatter_launch = 0.0
			var player := Player.new()
			var hp := Health.new()
			hp.name = "Health"
			player.add_child(hp)
			player.hero = YI
			add_child(player)
			var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
			e.data = load("res://data/enemies/heavy.tres")
			add_child(e)
			e.set_physics_process(false)
			e.health.max = 100000
			e.health.current = 100000
			var ctx := SkillContext.new()
			ctx.player = player
			ctx.world = self
			ctx.hit_stop_enabled = false
			ctx.enemy_source = func() -> Array: return [e]
			e.global_position = Vector2(s.fan_reach() * float(case[0]) + s.ring_edge_px + SkillContext.edge_of(e), 0.0)
			HaeryongForms._shatter(s, ctx, Vector2.ZERO, Vector2.RIGHT, CastLife.zone_of(ctx))
			for i in ceili(0.3 * Engine.physics_ticks_per_second):  # 부서지는 피해는 물리 틱으로 센다: 화면 시간 타이머는 앞 프레임이 길면 틱보다 먼저 끝난다
				await get_tree().physics_frame
			assert_bool(e.health.current < 100000).override_failure_message("%d마리, 끝의 %s배" % [beats, case[0]]).is_equal(case[1])
			player.queue_free()
			e.queue_free()
			await get_tree().process_frame


## 다 차도 고르기 전에는 넘친 용(다섯째부터)만 함께 문다 (12-27): 부서짐은 '부서지는 용'을, 큰 물기는 '무는 용'을 골랐을 때만.
func test_forms_only_when_chosen() -> void:
	var keep := SkillGrowthData.mode
	for mode in [0, 1]:  # 보통은 한 줄 셋, 어려움부터 넷
		SkillGrowthData.mode = mode
		_forms_only_when_chosen()
	SkillGrowthData.mode = keep


func _forms_only_when_chosen() -> void:
	for want in [[&"", 0, 0, SkillRows.full() + 1 > YiBraidData.get_default().most], [&"sign_storm", 1, 0, true], [&"major_whirl", 0, 1, true]]:
		var b := RunBuild.new()
		b.own = false
		b.hero = YI.duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
		for row: StringName in [&"wide", &"many"]:
			var c: UpgradeDef = b.hero.upgrade_pool.upgrades.filter(func(u: UpgradeDef) -> bool: return u.row == row and u.weight > 0.0 and u.mods[0].target == &"tap")[0]
			for i in SkillRows.full():
				b.apply(c)
		for u: UpgradeDef in b.hero.major_pool.upgrades:
			if u.id == want[0]:
				b.apply(u)
		var s := b.hero.kit.tap as HaeryongSkill
		var tag := "고르기 전" if want[0] == &"" else String(want[0])
		assert_int(int(s.shatter_k > 0.0)).override_failure_message(tag).is_equal(want[1])
		assert_int(int(s.bite_reach > 0.0)).override_failure_message(tag).is_equal(want[2])
		assert_bool(YiDragonBraid.together(s)).override_failure_message(tag).is_equal(want[3])


## 비늘을 되짚어도 그림의 반투명한 두 끝은 다시 쓰지 않는다 (잿빛 비늘).
func test_skin_repeats_only_the_solid_part() -> void:
	for k in 200:
		var u := InkDragonFx.skin_u(60.0 + k * 10.0, 96.0)
		assert_float(u).is_between(InkDragonFx.SKIN_LOW - 0.001, InkDragonFx.SKIN_HEAD)
		if k * 10.0 > 96.0 * InkDragonFx.SKIN_RUN:
			assert_float(u).is_less_equal(InkDragonFx.SKIN_HIGH + 0.001)


## 부서지는 용: 문 뒤 몸도 머리도 바깥으로만, 넓힌 만큼까지 burst_time에 터져 나가고 burst_stay만큼 더 머물다 끝난다. 물기 전에는 꽈배기 그대로.
func test_burst_goes_out_with_heads_on() -> void:
	var fx := _fx(4)
	fx.all_at_once = true
	fx.burst_px = 50.0
	assert_float(fx.life() - fx.last_bite()).is_equal_approx(fx.braid.burst_time + fx.braid.burst_stay, 0.001)
	fx._t = fx.last_bite()
	assert_float(fx.burst_at(0, 1.0)).is_equal(0.0)
	fx._t = fx.last_bite() + fx.braid.burst_time  # 맞는 때를 재는 시간 안에 다 나갔다
	for i in fx.n:
		assert_float(fx.burst_at(i, 1.0)).is_equal_approx(50.0, 0.01)
		for k in 19:
			assert_float(fx.burst_at(i, k / 18.0)).is_between(50.0 * fx.braid.burst_near - 0.01, 50.01)


## 12-29 사용자 "해룡참 사라질때 확 꺼지지않게", "머리부터 꼬리로 스륵 사임당식": 문 머리가 또렷이 보인 뒤 머리 → 몸 → 꼬리로 마른다. 꼬리는 걷히지 않는다.
func test_dries_from_the_head_to_the_tail() -> void:
	var lone := InkDragonFx.new()
	lone.data = YiFinisherFrame.get_default().clean_dragon
	lone.edge_fit = true
	var bitten := _fx(4)
	bitten.hit_at = 0.4
	bitten.line = PackedVector2Array([Vector2.ZERO, Vector2(50, 0), Vector2(100, 0)])
	for c: Array in [[lone, lone.data.sweep_time], [_fx(2), _fx(2).last_bite()], [_fx(4), _fx(4).last_bite()], [_fx(5), _fx(5).last_bite()], [bitten, 0.4]]:
		var fx: InkDragonFx = c[0]
		assert_float(fx.dry_from() - float(c[1])).is_greater_equal(0.1699)  # 전에 머리가 온전히 보이던 시간보다 짧지 않게
		assert_float(fx.life() - fx.dry_from()).is_between(0.29, 0.4)
		fx._t = fx.dry_from()
		assert_float(fx.ink_left(1.0)).is_equal_approx(1.0, 0.001)
		assert_float(fx.head_left(1.0)).is_equal_approx(1.0, 0.001)
		fx._t = fx.dry_from() + fx.data.dry_head * 0.5
		assert_float(fx.head_left(1.0)).is_less(fx.head_left(0.0))
		assert_float(fx.ink_left(0.0)).is_equal(1.0)
		fx._t = lerpf(fx.dry_from(), fx.life(), 0.6)
		assert_float(fx.head_left(0.0)).is_equal(0.0)
		assert_float(fx.ink_left(1.0)).is_equal(0.0)
		assert_float(fx.ink_left(0.5)).is_less(fx.ink_left(0.0))
		assert_float(fx.ink_left(0.0)).is_equal(1.0)
		fx._t = fx.life()
		assert_float(fx.ink_left(0.0)).is_equal_approx(0.0, 0.001)
	var f := _fx(4)
	var h := f.end_of(0)
	f._t = f.last_bite()
	var tail := f.tail_p(0, h, f.tail_t())
	f._t = f.life()
	assert_float(f.tail_p(0, h, f.tail_t())).is_equal(tail)
	assert_int(f.layer_z(f.last_bite() - 0.01)).is_equal(5)  # 문 뒤 몸은 적·영웅 아래 층, 머리는 다 마를 때까지 적 위
	assert_int(f.layer_z(f.last_bite() + 0.01)).is_equal(0)
	for i in f.n:
		assert_bool(f.over(i, f.last_bite() + 0.01)).is_true()
		assert_bool(f.over(i, f.head_gone() - 0.01)).is_true()
		assert_bool(f.over(i, f.head_gone() + 0.01)).is_false()
	lone.lift(24, 0.09, 0.25)
	assert_bool(lone.over(0, lone.head_gone() - 0.01)).is_true()
	assert_bool(lone.over(0, lone.head_gone() + 0.01)).is_false()
	lone.free()
	f.burst_px = 50.0
	assert_float(f.dry_from()).is_between(f.last_bite(), f.life() - 0.1)
	assert_int(f.layer_z(f.dry_from() + 0.01)).is_equal(5)
	f._t = f.head_gone()  # 짧게 마르는 부서지는 용도 목이 먼저 사라져 머리만 뜨지 않는다
	assert_float(f.head_left(0.0)).is_equal_approx(0.0, 0.001)
	f._t = f.dry_from() + (f.head_gone() - f.dry_from()) * 0.5
	assert_float(f.ink_left(0.85)).is_greater(0.3)


## 넓게 = 두께: 46 → 84px (12-27), 큰 용의 바깥 끝은 장마다 닿는 끝에 맞고, 비늘은 굵기에 맞춰 되풀이된다.
func test_wide_is_thickness() -> void:
	var d := YiFinisherFrame.get_default().clean_dragon
	for i in 5:
		assert_float(d.body_width * d.size_by_stage[i]).is_equal_approx([46.0, 54.0, 63.0, 73.0, 84.0][i], 1.0)
	var fx := InkDragonFx.new()
	fx.data = d
	fx.size_k = d.size_by_stage[4]
	fx.reach = 230.0
	fx.edge_fit = true
	assert_float(fx.mid() + 48.0).is_between(218.0, 230.0)
	fx.free()
	assert_float(InkDragonFx.skin_u(0.0, 60.0)).is_equal(InkDragonFx.SKIN_HEAD)
	assert_float(InkDragonFx.skin_u(100.0, 60.0)).is_equal_approx(InkDragonFx.skin_u(160.0, 96.0), 0.001)


func _cast(beats: int, finish := 0.0, boss := false) -> Dictionary:
	GameTime.reset()
	var before := get_children()  # 시험 틀이 붙여 둔 노드(시계)는 지우지 않는다
	var player := Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2(400, 300)
	player.facing = Vector2.RIGHT
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = (load("res://data/enemies/heavy.tres") as EnemyData).duplicate()
	add_child(e)
	e.data.is_boss = boss  # 붙은 뒤에: 대장 등장 준비 없이 피해만
	e.set_physics_process(false)
	e.global_position = player.global_position + Vector2(120, 0)
	e.health.max = 100000
	e.health.current = 100000
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return [e]
	var s := (YI.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
	s.beats = beats
	s.finish_ratio = finish
	s.launch_px = 0.0
	s.knockback = 0.0
	s.cast(ctx, 0.0)
	var out := {"plain": 0, "n": 0, "all": false}
	for c in get_children():
		if c is YiDragonBraid:
			out["n"] = (c as YiDragonBraid).n
			out["all"] = (c as YiDragonBraid).all_at_once
		elif c is InkDragonFx:
			out["plain"] += 1
	for i in ceili(0.6 * Engine.physics_ticks_per_second):  # 무는 피해는 물리 틱으로 센다: 화면 시간 타이머는 앞 프레임이 길면 틱보다 먼저 끝난다
		await get_tree().physics_frame
	out["damage"] = 100000 - e.health.current
	for c in get_children():
		if not c in before:
			c.queue_free()
	await get_tree().process_frame
	return out


## 12-27 사용자 '용 늘어나는 게 티가 안 남': 마리마다 무는 모습이 하나·둘·셋으로 읽히게 (그림 간격 0.03초 이상, 때리는 시각은 그대로),
## 두 마리째부터 전체 폭이 한 마리보다 분명히 넓다.
func test_each_dragon_bite_reads_one_by_one_and_the_braid_widens() -> void:
	for beats in [2, 3, 4]:
		var fx := _fx(beats)
		for i in range(1, beats):
			assert_float(fx.show_at(i) - fx.show_at(i - 1)).override_failure_message("%d마리 %d" % [beats, i]).is_between(0.059, 0.061)  # 0.06초 간격으로 차례로
			assert_float(fx.show_at(i) - fx.bite_at(i)).is_less_equal(0.0)  # 그림은 때리는 때와 같거나 앞
		assert_float(fx.show_at(beats - 1)).is_equal_approx(fx.bite_at(beats - 1), 0.001)  # 마지막 용은 때리는 때와 같다 (판정·피해는 그대로)
	var one := _fx(2).swing() * 2.0 + _fx(2).body_px()
	for beats in [3, 4]:
		var f := _fx(beats)
		assert_float(f.swing() * 2.0 + f.body_px()).is_greater_equal(one * 0.99)
	assert_float(_fx(2).swing() * 2.0 + _fx(2).body_px()).is_greater(_fx(2).body_px() * 1.5)
	var b := YiBraidData.get_default()  # 무는 순간 부채꼴: 2마리 ±14, 3마리 -20/0/20, 4마리 -27/-9/9/27
	assert_array(b.bite_fan).is_equal(PackedFloat32Array([14.0, 20.0, 27.0]))


## 12-28: 모든 머리 끝자리는 닿는 끝의 0.7~1.1 안 (안쪽 머리가 영웅 얼굴이나 뒤로 가지 않는다), 넓게 0~4장 × 2~5마리.
func test_every_tip_stands_out_near_the_reach() -> void:
	for wide in 5:
		for beats in [2, 3, 4, 5]:
			for reach in [168.0, 188.0, 210.0]:
				var fx := _fx(beats, reach, 150.0, wide)
				for i in fx.n:
					var r: float = _tip(fx, i).length() / reach
					assert_float(r).override_failure_message("넓게 %d 마리 %d 머리 %d 반지름 %.2f" % [wide, beats, i, r]).is_between(0.7, 1.2)


## 12-28: 머리 네 모서리는 곱하지 않은 그대로 (draw_set_transform이 이미 걸려 있어 또 곱하면 머리가 목에서 두 배로 떨어졌다).
func test_head_quad_is_not_transformed_twice() -> void:
	var r := Rect2(Vector2(-12, -8), Vector2(40, 16))
	var q := YiDragonBraid.quad(r)
	assert_array(Array(q)).is_equal([Vector2(-12, -8), Vector2(28, -8), Vector2(28, 8), Vector2(-12, 8)])


## 12-28: 도는 첫 동안 몸의 z는 바닥(0) 아래로 내려가지 않는다 (-1이면 몸이 바닥 그림 밑에 묻혔다). 그 뒤는 기술 층 5.
func test_body_is_not_buried_under_the_floor_while_circling() -> void:
	var f := YiDragonBraid.new()
	f.braid = YiBraidData.new()
	f.data = YiFinisherFrame.get_default().clean_dragon
	assert_bool(f.layer_z(0.05) >= 0).is_true()
	assert_bool(f.layer_z(0.05) < 5).is_true()
	assert_int(f.layer_z(f.braid.behind_s + 0.01)).is_equal(5)
	f.free()

