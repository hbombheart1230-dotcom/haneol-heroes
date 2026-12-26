extends GdUnitTestSuite
## 해룡참 많이의 꽈배기 용 (32, 사용자 12-26 "4마리까지 꽈배기 어때?"): 마리 수·꼬임 폭·갈라져 물기·피해 합.

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _fx(beats: int, reach := 224.0, deg := 150.0) -> YiDragonBraid:
	var fx := YiDragonBraid.new()
	fx.braid = YiBraidData.get_default()
	fx.data = YiFinisherFrame.get_default().clean_dragon
	fx.size_k = GrowthStep.k(fx.data.size_by_stage, 0)
	fx.n = clampi(beats, 2, fx.braid.most)
	fx.all_at_once = beats > fx.braid.most
	fx.reach = reach
	fx.half = deg_to_rad(deg) * 0.5
	auto_free(fx)
	return fx


func _tip(fx: YiDragonBraid, i: int) -> Vector2:
	return fx.strand_at(i, fx.exit_p(i) + fx.braid.out_len)


## 0장은 예전 용 하나, 1·2·3장은 둘·셋·넷, 넷째 장은 넷 그대로이고 한꺼번에 문다.
func test_count_follows_cards() -> void:
	for beats in [1, 2, 3, 4, 5]:
		var r: Dictionary = await _cast(beats)
		assert_int(r["plain"]).override_failure_message("beats %d" % beats).is_equal(1 if beats == 1 else 0)
		assert_int(r["n"]).override_failure_message("beats %d" % beats).is_equal([0, 0, 2, 3, 4, 4][beats])
		assert_bool(r["all"]).is_equal(beats == 5)


## 한 번 쓴 피해 = 첫 벰 + 더해진 용마다 절반, 넷째 장의 덧용은 all_damage배.
func test_damage_sum() -> void:
	var s := YI.kit.tap as HaeryongSkill
	for beats in [1, 2, 4, 5]:
		assert_int((await _cast(beats))["damage"]).override_failure_message("beats %d" % beats).is_equal(
			s.damage + (beats - 1) * roundi(s.damage * s.beat_ratio * (YiBraidData.get_default().all_damage if beats == 5 else 1.0)))


## 하나씩 문다 (한꺼번에가 아니면 0.02초 넘게 떨어져), 넷째 장은 같은 틀.
func test_bites_one_by_one() -> void:
	var fx := _fx(4)
	for i in range(1, 4):
		assert_float(fx.bite_at(i) - fx.bite_at(i - 1)).is_greater_equal(0.02)
		assert_float(fx.strand_p(i, fx.bite_at(i))).is_equal_approx(fx.exit_p(i) + fx.braid.out_len, 0.001)
	var g := _fx(5)
	assert_float(g.bite_at(0)).is_equal(g.bite_at(3))


## 멈춘 틀에서 머리를 셀 수 있다: 마지막 무는 틀에 머리끼리 머리 높이의 0.7배 넘게 떨어진다.
func test_heads_stand_apart_at_the_bite() -> void:
	for beats in [2, 3, 4, 5]:
		var fx := _fx(beats)
		var tall := fx.data.head_size.y * fx.size_k * YiBraidData.of(fx.braid.head_k, fx.n)
		for i in range(1, fx.n):
			assert_float(_tip(fx, i).distance_to(_tip(fx, i - 1))).override_failure_message("beats %d 머리 %d" % [beats, i]).is_greater(tall * 0.7)


## 다 채운 꼬인 몸 전체의 폭은 175px(31의 큰 용 96px의 1.8배) 안, 바깥 끝은 닿는 끝, 두 용은 앞뒤를 바꿔 가며 지난다.
func test_braid_band_and_over_under() -> void:
	for beats in [2, 3, 4]:
		var f := _fx(beats)
		assert_float(YiBraidData.of(f.braid.swing_px, f.n) * 2.0 + f.data.body_width * 1.3 * YiBraidData.of(f.braid.body_k, f.n)).is_less_equal(176.0)
	var fx := _fx(2)
	var body := fx.data.body_width * fx.size_k * YiBraidData.of(fx.braid.body_k, 2)
	var lo := INF
	var hi := -INF
	var front := {}
	for k in 60:
		var p := lerpf(fx.data.rise * 1.1, fx.exit_p(1), k / 59.0)
		for i in 2:
			var d := fx.strand_at(i, p).length()
			lo = minf(lo, d)
			hi = maxf(hi, d)
		front[cos(fx._turn(0, p)) > cos(fx._turn(1, p))] = true
	assert_float(hi + body * 0.5).is_between(fx.reach * 0.93, fx.reach + 0.5)
	assert_float(hi - lo).is_less_equal(YiBraidData.of(fx.braid.swing_px, 2) * 2.0 + 0.5)
	assert_int(front.size()).is_equal(2)


## 머리가 적 위로 올라오는 것은 0.1초까지, 전체는 예전 곁 용(0.65초)보다 짧다. 넓혀도 길이 한 바퀴를 닫지 않는다.
func test_short_and_never_a_ring() -> void:
	for beats in [2, 3, 4, 5]:
		var fx := _fx(beats, 300.0, 230.0)
		assert_float(fx.braid.over_before + fx.braid.over_after).is_less_equal(0.1001)
		assert_float(fx.life()).is_less(0.65)
		var span := absf(_tip(fx, 0).angle_to(fx.strand_at(fx.n - 1, 0.0)))
		assert_float(span).is_greater(0.6)


## 넓게 = 두께: 61 → 96px, 큰 용의 바깥 끝은 장마다 닿는 끝에 맞고, 비늘은 굵기에 맞춰 되풀이된다.
func test_wide_is_thickness() -> void:
	var d := YiFinisherFrame.get_default().clean_dragon
	for i in 5:
		assert_float(d.body_width * d.size_by_stage[i]).is_equal_approx([61.0, 69.0, 78.0, 87.0, 96.0][i], 1.0)
	var fx := InkDragonFx.new()
	fx.data = d
	fx.size_k = d.size_by_stage[4]
	fx.reach = 230.0
	fx.edge_fit = true
	assert_float(fx.mid() + 48.0).is_between(218.0, 230.0)
	fx.free()
	assert_float(InkDragonFx.skin_u(0.0, 60.0)).is_equal(InkDragonFx.SKIN_HEAD)
	assert_float(InkDragonFx.skin_u(100.0, 60.0)).is_equal_approx(InkDragonFx.skin_u(160.0, 96.0), 0.001)


func _cast(beats: int) -> Dictionary:
	GameTime.reset()
	var player := Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = YI
	add_child(player)
	player.global_position = Vector2(400, 300)
	player.facing = Vector2.RIGHT
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/heavy.tres")
	add_child(e)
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
	await get_tree().create_timer(0.6).timeout
	out["damage"] = 100000 - e.health.current
	for c in get_children():
		c.queue_free()
	await get_tree().process_frame
	return out
