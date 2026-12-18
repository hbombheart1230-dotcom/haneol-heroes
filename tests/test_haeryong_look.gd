extends GdUnitTestSuite
## 해룡참 크기 (12-18 '너무 크고 계속 때려'): 큰 용은 N번째마다, 겹물결은 물마루만, 판정은 그대로.


var _frame_mode := 0


## 이 묶음은 4타 틀 '지금' 길을 본다 (20.13부터 기본은 정리판 A).
func before_test() -> void:
	_frame_mode = YiFinisherFrame.get_default().mode
	YiFinisherFrame.get_default().mode = YiFinisherFrame.Mode.NOW


func after_test() -> void:
	YiFinisherFrame.get_default().mode = _frame_mode as YiFinisherFrame.Mode


func _look(every: int, size: float, linger: float, twins: bool, rebeat: bool, crest: bool = true) -> HaeryongLook:
	var l := HaeryongLook.new()
	l.dragon_every = every
	l.size_k = size
	l.linger_k = linger
	l.twins = twins
	l.rebeat_dragon = rebeat
	l.rebeat_crest = crest
	return l


func test_dragon_every_third_starts_with_one() -> void:
	var l := _look(3, 1.0, 1.0, true, true)
	var p := Node.new()
	var got: Array = []
	for i in 7:
		got.append(l.dragon_now(p))
	assert_array(got).is_equal([true, false, false, true, false, false, true])
	assert_bool(_look(1, 1.0, 1.0, true, true).dragon_now(p)).is_true()
	p.free()


func test_shape_scales_size_and_tail_not_shared_data() -> void:
	var d := load("res://data/heroes/ink_dragon/yi_sun_sin.tres") as InkDragonData
	var fx := InkDragonFx.new()
	fx.data = d
	fx.size_k = 2.0
	_look(1, 0.6, 0.5, false, false).shape(fx)
	assert_float(fx.size_k).is_equal_approx(1.2, 0.001)
	assert_float(fx.data.body_len).is_equal_approx(d.body_len * 0.5, 0.001)
	assert_float(d.body_len).is_equal_approx(0.6, 0.001)  # 원본 데이터는 그대로
	fx.free()


## 실제 cast: '작게'에서 겹물결 3이어도 첫 해룡참은 용 하나, 둘째는 용 없이 물마루, 맞는 적 수는 같다.
func test_cast_small_dragon_once_and_hits_same() -> void:
	var old := HaeryongLook._d
	var counts: Array = []
	for mode in [_look(1, 1.0, 1.0, true, true), _look(3, 0.8, 1.0, false, false, false)]:
		HaeryongLook._d = mode
		counts.append(_cast_twice())
	HaeryongLook._d = old
	var now: Array = counts[0]
	var small: Array = counts[1]
	assert_int(int(now[0])).is_greater(int(small[0]))  # 지금: 첫 해룡참에 용 여럿 (겹물결마다)
	assert_int(int(small[0])).is_equal(1)
	assert_int(int(small[1])).is_equal(0)  # 둘째 해룡참: 용 없음
	assert_int(int(small[2])).is_equal(1)  # 대신 물마루 하나
	assert_int(int(small[5])).is_less_equal(1)  # 겹물결 다시 베기는 그림 없음 (첫 해룡참 물마루뿐)
	assert_int(int(small[3])).is_equal(int(now[3]))  # 겹물결 다시 베기 맞힘 그대로 (그림만 바뀜)


func _cast_twice() -> Array:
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
	var e: Enemy = (load("res://scenes/enemy.tscn") as PackedScene).instantiate()
	e.data = load("res://data/enemies/heavy.tres")
	add_child(e)
	e.set_physics_process(false)
	e.global_position = player.global_position + Vector2(60, 0)
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.projectile_scene = load("res://scenes/projectile.tscn")
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return [e]
	var hit_n := [0]
	e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: hit_n[0] += 1)
	var s := (player.hero.kit.tap as HaeryongSkill).duplicate() as HaeryongSkill
	s.beats = 3
	s.cast(ctx, 0.0)
	var d1 := _count(InkDragonFx)
	for i in 12:  # 겹물결 두 번 (0.22·0.44초) 지남 — 물리 틱 대신 TickDelay를 손으로 (sim_world와 같음)
		for d in get_tree().get_nodes_in_group(TickDelay.GROUP):
			(d as TickDelay).tick(0.05)
	var d1b := _count(InkDragonFx)
	var w0 := _count(FanWaveFx)
	var w1 := w0
	s.cast(ctx, 0.0)
	var d2 := _count(InkDragonFx) - d1b
	var w2 := _count(FanWaveFx) - w0
	var hits: int = hit_n[0]
	Feedback.instance = old_fb
	for d in get_tree().get_nodes_in_group(TickDelay.GROUP):
		d.queue_free()  # 남은 겹물결 예약 (도는 중일 수 있어 바로 풀지 않음)
	for c in get_children():
		if c == player or c == e or c == fb.decals or c is FlipbookFx or c is InkDragonFx or c is FanWaveFx or c is DamageZone:
			remove_child(c)
			c.free()
		else:
			c.queue_free()
	fb.free()
	GameTime.reset()
	return [d1b, d2, w2, hits, d1, w1]


func _count(t: Variant) -> int:
	return get_children().filter(func(c: Node) -> bool: return is_instance_of(c, t)).size()
