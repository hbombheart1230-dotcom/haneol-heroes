extends GdUnitTestSuite
## 긴 칼바람(줄 모드, 12-28): 완성과 같은 가로 줄 쌓기로 그려지고, 그림이 닿는 자리 = 맞는 자리 (보이는 줄들이 덮은 띠 안만).

const YI := preload("res://data/heroes/yi_sun_sin.tres")


func _lance() -> BladeStormSkill:
	var s := (YI.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill
	s.look = s.look.duplicate() as BladeStormLook  # 줄 시험은 평평한 채움 판 (33 새 붓획은 test_yi_crescent)
	s.look.crescent = s.look.crescent.duplicate() as YiCrescentData
	s.look.crescent.tex_stroke = false
	s.line_k = 1
	s.cone_deg *= 0.38
	s.radius += 140.0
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


func test_rows_come_evenly_through_the_whole_cast_and_start_near() -> void:  # 12-28: 어느 0.1초에도 물결 하나, 줄 묶음마다 영웅 가까이서 (near 70)
	var s := _lance()
	var l := s.look.crescent
	var n := 10
	var total := 1.1
	var r := YiCrescentFx.rows(s, n)
	var prev := -1.0
	for j in r:
		var t := YiCrescentFx.row_time(l, j, r, total, s)
		if prev >= 0.0:
			assert_float(t - prev).is_between(0.0, 0.25)  # 줄은 keep_rows(3)줄이 함께 남으니 줄 사이가 한 줄 수명(3칸)보다 짧으면 어느 0.1초에도 물결이 있다
		prev = t
	assert_float(prev).is_greater(total * 0.7)  # 끝까지 이어진다 (앞 1.3초에 몰리지 않는다)
	var starts := 0
	for j in r:
		if is_equal_approx(YiCrescentFx.row_dist(s, l, j, r), l.line_near):
			starts += 1
	assert_int(starts).is_equal(2 if r < 8 else 3)  # 줄 8 미만 묶음 둘, 이상 셋: 각 묶음의 첫 줄이 영웅 앞 line_near
