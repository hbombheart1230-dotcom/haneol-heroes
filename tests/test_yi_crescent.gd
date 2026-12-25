extends GdUnitTestSuite
## 순신 칼바람 초승달 검기 (12-25 사용자 "초승달 모양으로 하고 그려지는 속도를 높혀줘", YiCrescentFx): 그림만.
## 획마다 0.07초 안에 그어져 판정 순간에 다 그어지고, 자리는 맞는 거리 안·영웅 앞, 한 번에 둘셋만.

const YI := preload("res://data/heroes/yi_sun_sin.tres")
const FRAME := 1.0 / 60.0

var world: Node2D
var player: Player
var ctx: SkillContext


func before_test() -> void:
	world = auto_free(Node2D.new())
	add_child(world)
	player = Player.new()
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	world.add_child(player)
	player.set_physics_process(false)
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = world
	var fx := FxLayer.new()
	world.add_child(fx)
	ctx.fx = fx


func _storm() -> BladeStormSkill:
	return (YI.kit.charge as BladeStormSkill).duplicate() as BladeStormSkill


func _cuts() -> Array:
	return ctx.fx.get_children().filter(func(n: Node) -> bool: return n is BladeCutFx)


func test_yi_uses_the_crescent_and_warms_it() -> void:
	var l := _storm().look.crescent
	assert_object(l).is_not_null()
	assert_object(FxWarmup.flow_shader(l.cut)).is_same(BladeCutFx.SHADER)
	assert_array(FxWarmup.collect([YI])["flow"]).contains([BladeCutFx.SHADER])


## 긋기 0.05~0.07초, 처음이 빠르고 끝에서 눌러앉음. 마르기 0.14초 안. 막타도 짧게.
func test_strokes_are_fast_and_ease_out() -> void:
	var l := _storm().look.crescent
	assert_float(l.cut.draw).is_between(0.05, 0.07)
	assert_float(l.last.draw).is_less_equal(0.12)
	assert_float(l.dry.y).is_less_equal(0.14)
	var half := BladeCutFx.at_time(l.cut, l.cut.draw * 0.5).x
	assert_float(half - l.cut.start_k).is_greater((1.0 - half) * 1.5)
	assert_float(BladeCutFx.at_time(l.cut, l.cut.draw).x).is_equal_approx(1.0, 0.001)


## 자리: 불룩한 끝이 겨눈 쪽, 획 어디도 맞는 거리의 105%를 안 넘고 뒤로 안 나간다. 가장 먼 획은 90% 너머. 이웃 칼은 서로 다르다.
func test_places_stay_inside_the_reach_and_in_front() -> void:
	var s := _storm()
	var l := s.look.crescent
	for dir: Vector2 in [Vector2.RIGHT, Vector2.UP]:
		var far := 0.0
		var before: Array = []
		for k in 27:
			var p := YiCrescentFx.place(s, Vector2.ZERO, dir, k)
			assert_float((p[3] as Vector2).dot(dir)).is_greater(0.25)
			var fx := BladeCutFx.play(world, l.cut, p[0], p[1], p[2], p[3])
			for i in 21:
				var at := fx.to_global(fx.at(i / 20.0, 0.0))
				far = maxf(far, at.length())
				assert_float(at.length()).override_failure_message("k=%d" % k).is_less_equal(s.radius * 1.05)
				assert_float(at.dot(dir)).override_failure_message("k=%d" % k).is_greater(-s.radius * 0.1)
			fx.free()
			if not before.is_empty():
				assert_float((p[0] as Vector2).distance_to(before[0])).is_greater(20.0)
			before = p
		assert_float(far).is_greater(s.radius * 0.9)


## 다 모은 칼바람: 잔 칼마다 획 하나, 판정 순간에 다 그어져 있고, 또렷한 획(긋는 중 ~ 반쯤 마른)은 한 번에 셋까지.
func test_drawn_by_the_hit_and_few_at_once() -> void:
	var s := _storm()
	var l := s.look.crescent
	var at := s.cut_times(18, 1.1)
	for k in 17:
		BladeStormFx.cut(ctx, s, Vector2.ZERO, Vector2.RIGHT, k, 18, at[k], at[k + 1] - at[k])
	var t := 0.0
	var seen := {}
	while t < 1.1:
		for n in player.get_children():
			if n is TickDelay:
				(n as TickDelay).tick(FRAME)
		t += FRAME
		for c in _cuts():
			if not seen.has(c.get_instance_id()):
				seen[c.get_instance_id()] = true
				var k := seen.size() - 1
				if k > 0:
					assert_float(t + l.cut.draw).override_failure_message("k=%d" % k).is_less_equal(at[k] + FRAME + 0.001)
					assert_float(t + l.cut.draw).is_greater(at[k] - FRAME - 0.001)
			var b := c as BladeCutFx
			b.set_process(false)
			b._t += FRAME
			if b._t >= b.data.draw + b.data.hold + b.data.dry * 0.5:
				b.free()
		assert_int(_cuts().size()).is_less_equal(3)
	assert_int(seen.size()).is_equal(17)


## 막타: 맞는 끝까지, 앞 부채만 (고리 아님). 넓게 패는 획도 길어지게, 완성은 작은 획이 먼저.
func test_last_stroke_sweeps_the_fan_once() -> void:
	var s := _storm()
	assert_float(YiCrescentFx.last_deg(s)).is_between(150.0, 185.0)
	s.cone_deg = 240.0
	assert_float(YiCrescentFx.last_deg(s)).is_less_equal(185.0)
	YiCrescentFx.last(ctx, s, Vector2.ZERO, Vector2.RIGHT, 0.0)
	var fx := _cuts()[0] as BladeCutFx
	assert_float(fx.at(0.7, 0.0).length()).is_equal_approx(s.radius, 0.5)
	fx.free()
	YiCrescentFx.grand_last(ctx, s, Vector2.ZERO, Vector2.RIGHT, 0.1)
	assert_int(_cuts().size()).is_equal(2)
	var small := YiCrescentFx.place(s, Vector2.ZERO, Vector2.RIGHT, 0)
	s.radius *= 1.2
	var big := YiCrescentFx.place(s, Vector2.ZERO, Vector2.RIGHT, 0)
	assert_float((big[0] as Vector2).distance_to(big[1])).is_equal_approx((small[0] as Vector2).distance_to(small[1]) * 1.2, 0.5)


## 그만두면 (구역 넘기) 남은 획은 안 나온다.
func test_stopped_context_draws_no_more() -> void:
	var s := _storm()
	BladeStormFx.cut(ctx, s, Vector2.ZERO, Vector2.RIGHT, 5, 18, 0.3)
	ctx.stopped = true
	for i in 30:
		for n in player.get_children():
			if n is TickDelay:
				(n as TickDelay).tick(FRAME)
	assert_int(_cuts().size()).is_equal(0)
