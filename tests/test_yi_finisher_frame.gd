extends GdUnitTestSuite
## 순신 효과 사임당식 (12-18 사용자 '사임당식으로 전부'): 손그림 용, 판정을 hit_window 안에, 칼 박힘은 마지막 판정에.


func test_file_values() -> void:
	var f := load(YiFinisherFrame.PATH) as YiFinisherFrame
	assert_bool(f.is_brush()).is_true()  # 12-18 사용자 '사임당식으로 전부'
	assert_float(f.hit_window).is_less_equal(0.35)  # 33: 0.15 → 0.34 (휘감기 0.22 + 멈칫 0.08 + 달려듦 0.04, 사용자 12-28 "너무 빨리 지나가버리던데")


func test_brush_same_dragon_and_window() -> void:  # 12-18 '같은 그림으로 방식만'
	var r := _cast()
	assert_int(r["BrushArcFx"]).is_equal(0)
	assert_int(r["InkDragonFx"]).is_equal(1)
	assert_int(r["FanWaveFx"]).is_equal(0)
	assert_int(r["FlipbookFx"]).is_equal(0)
	assert_float(r["max_delay"]).is_less_equal(f_window())
	assert_bool(r["bite_deferred"]).is_true()


func f_window() -> float:
	return YiFinisherFrame.get_default().hit_window + 0.001


func test_last_target_is_latest() -> void:
	var a := Enemy.new()
	var b := Enemy.new()
	var ts: Array[Enemy] = [a, b]
	assert_object(YiFinisherCast.last_target(ts, PackedFloat32Array([0.12, 0.03]))).is_same(a)
	assert_object(YiFinisherCast.last_target([] as Array[Enemy], PackedFloat32Array())).is_null()
	a.free()
	b.free()


func _cast() -> Dictionary:
	var f := YiFinisherFrame.get_default()
	GameTime.reset()
	var fb := Feedback.new()
	fb.decals = VfxDecals.new()
	add_child(fb.decals)
	var old_fb := Feedback.instance
	Feedback.instance = fb
	var player := Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres") as HeroData
	add_child(player)
	player.global_position = Vector2(400, 300)
	player.facing = Vector2.RIGHT
	var es: Array = []
	for i in 3:
		var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
		e.data = load("res://data/enemies/heavy.tres")
		add_child(e)
		e.set_physics_process(false)
		e.global_position = player.global_position + Vector2.from_angle(-0.6 + 0.6 * i) * 150.0
		es.append(e)
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = load("res://scenes/projectile.tscn")
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return es
	ctx.finisher_bite = BladeBiteData.new()
	var s := (player.hero.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
	var dir := s.fan_dir(ctx, player.global_position)
	var targets := s.fan_targets(ctx, player.global_position, dir)
	var md := 0.0
	for d in YiFinisherCast.delays_of(s, f, player.global_position, dir, targets):
		md = maxf(md, d)
	s.cast(ctx, 0.0)
	var out := {"max_delay": md, "bite_deferred": ctx.finisher_bite == null}
	for k in ["BrushArcFx", "InkDragonFx", "FanWaveFx", "FlipbookFx"]:
		out[k] = get_children().filter(func(c: Node) -> bool: return c.get_script() and (c.get_script() as Script).get_global_name() == k).size()
	Feedback.instance = old_fb
	for d in get_tree().get_nodes_in_group(TickDelay.GROUP):
		d.queue_free()
	for c in get_children():
		if c == player or es.has(c) or c == fb.decals or c is FlipbookFx or c is InkDragonFx or c is FanWaveFx or c is BrushArcFx:
			remove_child(c)
			c.free()
		else:
			c.queue_free()
	fb.free()
	GameTime.reset()
	return out
