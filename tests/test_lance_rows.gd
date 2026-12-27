extends GdUnitTestSuite
## 긴 칼바람(줄 모드, 12-28): 완성과 같은 가로 줄 쌓기로 그려지고, 그림이 닿는 자리 = 맞는 자리 (보이는 줄들이 덮은 띠 안만).

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _lance() -> BladeStormSkill:
	var s := (YI.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill
	s.line_k = 1
	s.cone_deg *= 0.44
	s.radius += 75.0
	return s


func test_line_mode_draws_rows_not_short_arcs() -> void:
	var s := _lance()
	assert_bool(s.is_line()).is_true()
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var player := Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	world.add_child(player)
	player.set_physics_process(false)
	var ctx := SkillContext.new()
	ctx.player = player
	ctx.world = world
	var fx := FxLayer.new()
	world.add_child(fx)
	ctx.fx = fx
	var n := 10
	var at := s.cut_times(n, 1.1)
	for k in n - 1:
		YiCrescentFx.cut(ctx, s, Vector2.ZERO, Vector2.RIGHT, k, at[k], 0.1, false, n, at[n - 1] - at[k])
	assert_array(player.get_children().filter(func(c: Node) -> bool: return c is TickDelay)).is_not_empty()  # k == 0 이 줄 전부를 박자로 건다 (짧은 획 n-1개가 아니라)


func test_the_hit_band_is_where_the_rows_are_drawn() -> void:
	var s := _lance()
	var n := 10
	var total := 1.1
	var late := total * 0.9
	var r := YiCrescentFx.rows(s, n)
	var far := YiCrescentFx.row_dist(s, s.look.crescent, r - 1, r)
	var on_line := Vector2(far * 0.9, 0.0)
	assert_bool(YiCrescentFx.touches_rows(s, Vector2.ZERO, Vector2.RIGHT, n, total, late, on_line, 14.0)).is_true()
	assert_bool(YiCrescentFx.touches_rows(s, Vector2.ZERO, Vector2.RIGHT, n, total, late, Vector2(far * 0.9, far * 0.9), 14.0)).is_false()  # 줄 폭 밖 옆
	assert_bool(YiCrescentFx.touches_rows(s, Vector2.ZERO, Vector2.RIGHT, n, total, 0.0, on_line, 14.0)).is_false()  # 아직 줄이 안 간 먼 적
