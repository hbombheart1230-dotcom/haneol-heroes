extends GdUnitTestSuite
## 순신 효과 (12-18 사용자 '사임당식으로 전부, 정리판은 비교로'): 사임당식(기본)·정리판 — 같은 용 그림, 판정을 hit_window 안에, 칼 박힘은 마지막 판정에. 지금은 예전 그대로.


func test_file_default_is_brush_and_listed() -> void:
	var f := load(YiFinisherFrame.PATH) as YiFinisherFrame
	assert_int(f.mode).is_equal(YiFinisherFrame.Mode.BRUSH)  # 12-18 사용자 '사임당식으로 전부'
	var it: Dictionary = (load("res://data/feel/test_toggles.tres") as TestTogglesData).items.filter(func(x: Dictionary) -> bool: return x["id"] == &"yi_finisher_frame")[0]
	assert_int(it["values"][it["default"]]).is_equal(YiFinisherFrame.Mode.BRUSH)  # 스위치 기본 차례 = 파일 값
	assert_float(f.hit_window).is_less_equal(0.15)
	var ids: Array = (load("res://data/feel/test_toggles.tres") as TestTogglesData).items.map(func(it: Dictionary) -> StringName: return it["id"])
	assert_bool(ids.has(&"yi_finisher_frame")).is_true()
	assert_bool(ids.has(&"haeryong_size")).is_false()  # 20.13: 작게로 고정, 스위치 지움


func test_brush_same_dragon_and_window() -> void:  # 12-18 '같은 그림으로 방식만': 사임당식도 정리판과 같은 용
	var r := _cast(YiFinisherFrame.Mode.BRUSH)
	assert_int(r["BrushArcFx"]).is_equal(0)
	assert_int(r["InkDragonFx"]).is_equal(1)
	assert_int(r["FanWaveFx"]).is_equal(0)
	assert_int(r["FlipbookFx"]).is_equal(0)
	assert_float(r["max_delay"]).is_less_equal(0.15)
	assert_bool(r["bite_deferred"]).is_true()


func test_clean_one_dragon_no_crest() -> void:
	var r := _cast(YiFinisherFrame.Mode.CLEAN)
	assert_int(r["InkDragonFx"]).is_equal(1)
	assert_int(r["FanWaveFx"]).is_equal(0)
	assert_int(r["BrushArcFx"]).is_equal(0)
	assert_float(r["max_delay"]).is_less_equal(0.15)


func test_now_unchanged() -> void:
	var r := _cast(YiFinisherFrame.Mode.NOW)
	assert_int(r["BrushArcFx"]).is_equal(0)
	assert_int(r["InkDragonFx"]).is_greater_equal(1)
	assert_bool(r["bite_deferred"]).is_false()


func test_last_target_is_latest() -> void:
	var a := Enemy.new()
	var b := Enemy.new()
	var ts: Array[Enemy] = [a, b]
	assert_object(YiFinisherCast.last_target(ts, PackedFloat32Array([0.12, 0.03]))).is_same(a)
	assert_object(YiFinisherCast.last_target([] as Array[Enemy], PackedFloat32Array())).is_null()
	a.free()
	b.free()


func _cast(mode: int) -> Dictionary:
	var f := YiFinisherFrame.get_default()
	var old_mode := f.mode
	f.mode = mode
	var look := HaeryongLook.get_default()
	var old_every := look.dragon_every
	look.dragon_every = 1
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
	f.mode = old_mode
	look.dragon_every = old_every
	GameTime.reset()
	return out
