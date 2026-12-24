extends GdUnitTestSuite
## 사임당 큰 나비 그림 (28): 그림 자리에 꽂혀 있고, 날아오른 나비가 꽂히고, 적이 사라지면 흩어지고, 스스로 사라진다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")

var ctx: SkillContext
var en: Enemy


func before_test() -> void:
	GameTime.reset()
	ctx = SkillContext.new()
	ctx.fx = auto_free(FxLayer.new())
	ctx.hit_stop_enabled = false
	add_child(ctx.fx)


func after_test() -> void:
	GameTime.reset()


func _place(at: Vector2) -> void:
	en = ENEMY_SCENE.instantiate()
	en.data = load("res://data/enemies/waegun_elite.tres")
	add_child(auto_free(en))
	en.set_physics_process(false)
	en.global_position = at


func test_picture_slots_are_filled() -> void:
	assert_bool(CritterPile.on_launch.is_valid()).is_true()
	assert_bool(CritterPile.on_slam.is_valid()).is_true()


func test_more_critters_make_a_bigger_butterfly() -> void:
	_place(Vector2(50, 60))
	var small := SaButterflyFx.launch(ctx, en, 8, [Vector2(50, 60)])
	var big := SaButterflyFx.launch(ctx, en, 12, [Vector2(50, 60)])
	assert_float(big.size).is_greater(small.size)
	assert_float(SaButterflyFx.launch(ctx, en, 99, []).size).is_equal(big.size)


func test_launched_butterfly_is_the_one_that_slams() -> void:
	_place(Vector2(50, 60))
	var fx := SaButterflyFx.launch(ctx, en, 10, [Vector2(20, 60), Vector2(80, 60)])
	fx._process(0.5)
	SaButterflyFx.slam(ctx, en, 10, 500)
	assert_bool(fx.hit).is_true()
	assert_bool(en.has_meta(SaButterflyFx.META)).is_false()
	SaButterflyFx.slam(ctx, en, 10, 250)  # 거듭 꽃잎: 둘째는 작은 새 나비
	var all := ctx.fx.get_children().filter(func(c: Node) -> bool: return c is SaButterflyFx)
	assert_int(all.size()).is_equal(2)
	assert_float((all[1] as SaButterflyFx).size).is_less(fx.size)
	fx._process(SaButterflyFx.AFTER + 0.01)
	assert_bool(fx.is_queued_for_deletion()).is_true()


func test_scatters_when_no_slam_comes() -> void:
	_place(Vector2.ZERO)
	var fx := SaButterflyFx.launch(ctx, en, 9, [Vector2.ZERO], 0.5)
	fx._process(0.8)
	assert_bool(fx.is_queued_for_deletion()).is_false()
	fx._process(0.2)
	fx._process(0.35)
	assert_bool(fx.is_queued_for_deletion()).is_true()
	assert_bool(fx.hit).is_false()


func test_scatters_at_once_when_the_target_falls() -> void:
	_place(Vector2.ZERO)
	var fx := SaButterflyFx.launch(ctx, en, 9, [Vector2.ZERO], 0.4)
	fx._process(0.1)
	en.health.current = 0
	fx._process(0.05)
	assert_float(fx._since).is_greater(0.0)
	fx._process(0.3)
	assert_bool(fx.is_queued_for_deletion()).is_true()


func test_follows_a_moving_target() -> void:
	_place(Vector2.ZERO)
	var fx := SaButterflyFx.launch(ctx, en, 9, [Vector2.ZERO], 0.4)
	en.global_position = Vector2(80, 30)
	fx._process(0.1)
	assert_vector(fx.global_position).is_equal(Vector2(80, 30))


func test_rise_mesh_has_one_stroke_per_critter() -> void:
	assert_object(SaButterflyFx.rise_mesh([], Vector2.ZERO, Vector2(0, -200))).is_null()
	var one := SaButterflyFx.rise_mesh([Vector2.ZERO], Vector2.ZERO, Vector2(0, -200)).surface_get_array_len(0)
	assert_int(SaButterflyFx.rise_mesh([Vector2.ZERO, Vector2(30, 0), Vector2(-30, 0)], Vector2.ZERO, Vector2(0, -200)).surface_get_array_len(0)).is_equal(one * 3)


## 그림은 시간을 멈추지 않는다 (맞는 순간의 멈춤은 규칙의 것).
func test_picture_never_stops_time() -> void:
	ctx.hit_stop_enabled = true
	_place(Vector2.ZERO)
	var fx := SaButterflyFx.launch(ctx, en, 9, [Vector2.ZERO], 0.42)
	for i in 30:
		fx._process(0.016)
	assert_bool(GameTime.is_stopped()).is_false()


func test_slam_on_a_freed_target_is_safe() -> void:
	_place(Vector2.ZERO)
	var fx := SaButterflyFx.launch(ctx, en, 9, [Vector2.ZERO], 0.42)
	en.free()
	fx._process(0.1)
	assert_bool(fx.hit).is_false()
	fx._process(0.35)
	assert_bool(fx.is_queued_for_deletion()).is_true()


func test_warm_draws_all_three_shaders() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	SaButterflyFx.warm(host)
	var fx := host.get_child(0) as SaButterflyFx
	assert_bool(fx._strokes.visible and fx._body.visible and fx._burst.visible).is_true()
	fx._process(0.01)
	assert_bool(fx._strokes.visible).is_true()


## 쌓임 소식은 벌레 패 두 장인 사임당일 때만, STACK_EVERY틱에 한 번만 센다.
func test_stack_news_needs_saimdang() -> void:
	var was := CritterPile.on_stack
	var heard := []
	CritterPile.on_stack = func(e: Enemy, n: int, _need: int) -> void: heard.append([e, n])
	for id: String in ["gwanggaeto", "shin_saimdang"]:
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		p.hero = (load("res://data/heroes/%s.tres" % id) as HeroData).duplicate_deep(Resource.DEEP_DUPLICATE_INTERNAL)
		if p.hero.kit.tap is CritterSkill:
			(p.hero.kit.tap as CritterSkill).count += 2  # 벌레 패 두 장
		add_child(p)
		p.set_physics_process(false)
		CritterPile._stack_at = -1000
		CritterPile.note_stack(p)
		CritterPile.note_stack(p)
		assert_int(heard.size()).override_failure_message(id).is_equal(1 if id == "shin_saimdang" else 0)
	assert_int(heard[0][1]).is_equal(0)
	CritterPile.on_stack = was
