extends GdUnitTestSuite
## 오죽헌 꿈속 검은 용 (33): 몸이 머리의 길을 늦게 따라오고, 꼬리치기가 큰 타에 화면 안에서 보이고, 영웅 둘레가 비고, 오죽이 휘었다 돌아온다.

const EVENT := preload("res://data/stages/setpieces/ojuk_dream_dragon.tres")
const SIZE := Vector2(720, 1280)
const VIEWS: Array[Vector2] = [Vector2(660, 1174), Vector2(720, 1280), Vector2(660, 1467), Vector2(1058, 1174)]  # 실제로 보이는 화면 (16:9, 기준, S20, 폴드 안쪽)
const TICK := 1.0 / 60.0
const FAR := Vector2(-9999, -9999)


func _plan() -> DreamDragonPlan:
	var p := DreamDragonPlan.new(EVENT.show.scene as DreamDragonSceneData, EVENT.sweep.strokes[0])
	p.size = SIZE
	return p


func test_head_is_the_hit_and_the_body_follows_the_same_way() -> void:
	var p := _plan()
	for u: float in [-1.0, -0.7, -0.4]:
		p.pose(u, FAR)
		assert_float(p.spine[0].distance_to(p.s.head(u, SIZE))).override_failure_message("u %.1f" % u).is_less(10.0)
	p.pose(-0.7, FAR)
	var mid := p.spine[10]
	var later := p.head_way(-0.7) - p.d.body_len * 10.0 / (p.d.joints - 1)
	assert_float(mid.distance_to(p.on(later).origin)).override_failure_message("마디는 머리가 지난 자리에").is_less(p.d.wave.y)


func test_it_winds_across_the_whole_width() -> void:
	var p := _plan()
	var turns := 0
	var was := 0
	for k in 60:
		var x := p.s.head(-1.35 + k * 0.021, SIZE).x / SIZE.x
		var side := -1 if x < 0.3 else (1 if x > 0.7 else 0)
		if side != 0 and side != was:
			turns += 1
			was = side
	assert_int(turns).override_failure_message("좌우 끝을 번갈아").is_greater_equal(4)


func test_tail_lash_is_big_and_on_screen_at_the_big_hit() -> void:
	var p := _plan()
	var low := INF
	var high := -INF
	for k in 10:
		p.pose(-0.14 + k * 0.02, FAR)
		var tail := p.spine[p.d.joints - 1]
		assert_bool(Rect2(Vector2.ZERO, SIZE).grow(60.0).has_point(tail)).override_failure_message("꼬리 끝 %s" % tail).is_true()
		low = minf(low, tail.y)
		high = maxf(high, tail.y)
	assert_float(high - low).override_failure_message("꼬리가 내려친 거리").is_greater(500.0)
	p.pose(0.2, FAR)
	var seen := 0
	for q in p.spine:
		seen += 1 if Rect2(Vector2.ZERO, SIZE).has_point(q) else 0
	assert_int(seen).override_failure_message("큰 타 0.2초 뒤에도 몸이 남아야").is_greater(10)


func test_body_never_folds() -> void:
	var p := _plan()
	for hero: Vector2 in [FAR, Vector2(360, 587), Vector2(300, 450), Vector2(470, 760)]:
		p.begin()
		for k in 50:
			p.pose(-1.3 + k * 0.035, hero)
			for j in range(2, p.spine.size()):
				var bend := absf((p.spine[j - 1] - p.spine[j - 2]).angle_to(p.spine[j] - p.spine[j - 1]))
				assert_float(bend).override_failure_message("영웅 %s 때 %.2f 마디 %d" % [hero, -1.3 + k * 0.035, j]).is_less(1.0)


func test_hero_keeps_his_room() -> void:
	for view in VIEWS:
		var p := _plan()
		p.size = view
		for part: Vector2 in [Vector2(0.5, 0.5), Vector2(0.4, 0.45), Vector2(0.65, 0.6), Vector2(0.25, 0.7), Vector2(0.8, 0.6)]:
			var hero := part * view
			var body := INF
			var head := INF
			p.begin()
			for k in 114:
				p.pose(-1.35 + k * TICK, hero)
				for j in p.spine.size():
					body = minf(body, p.spine[j].distance_to(hero) - p.half(float(j) / (p.d.joints - 1)))
				for c in p.d.head_round:
					head = minf(head, (p.spine[0] + p.face * c.x).distance_to(hero) - c.y)
			assert_float(body).override_failure_message("화면 %s 영웅 %s 몸 %.0f" % [view, part, body]).is_greater_equal(p.d.hero_room - 6.0)
			assert_float(head).override_failure_message("화면 %s 영웅 %s 머리 %.0f" % [view, part, head]).is_greater_equal(p.d.hero_room - 12.0)


## 한 틱에 마디가 튀지 않는다: 서 있는 영웅, 몸을 가로질러 위·아래로 달리는 영웅.
func test_body_never_teleports() -> void:
	for view in VIEWS:
		var p := _plan()
		p.size = view
		for run: float in [0.0, -300.0, 300.0]:
			for part: Vector2 in [Vector2(0.5, 0.5), Vector2(0.8, 0.6)]:
				var was := PackedVector2Array()
				var most := 0.0
				p.begin()
				for k in 114:
					var t := k * TICK
					p.pose(-1.35 + t, part * view + Vector2(view.x * 0.1 * sin(t * 3.0), run * (t - 0.95)) * signf(absf(run)))
					for j in was.size():
						most = maxf(most, p.spine[j].distance_to(was[j]))
					was = p.spine.duplicate()
				assert_float(most).override_failure_message("화면 %s 영웅 %s 달리기 %.0f: 한 틱에 %.0fpx" % [view, part, run, most]).is_less(260.0)


func test_bamboos_lie_down_one_by_one_and_come_back() -> void:
	var p := _plan()
	var first := {}
	for i in p.d.bamboo_at.size():
		var root := p.d.bamboo_at[i] * SIZE
		var most := 0.0
		for k in 100:
			var u := -1.4 + k * 0.02
			var b := absf(p.bend(i, u, root))
			most = maxf(most, b)
			if b > 0.4 and not first.has(i):
				first[i] = u
		assert_float(most).override_failure_message("오죽 %d" % i).is_greater(0.7)
		assert_float(absf(p.bend(i, 1.6, root))).is_less(0.12)
	assert_int(first.size()).is_equal(p.d.bamboo_at.size())
	var whens := {}
	for i: int in first:
		whens[snappedf(first[i], 0.02)] = true
	assert_int(whens.size()).override_failure_message("한꺼번에 눕지 않게").is_greater_equal(3)


func test_numbers_and_own_art() -> void:
	var d := EVENT.show.scene as DreamDragonSceneData
	assert_float(EVENT.enemy_damage * EVENT.commander_scale).is_equal(45.0)
	assert_str(d.body_tex.resource_path).is_equal("res://assets/vfx/ally/ink_dragon_body.png")
	assert_str(d.head_tex.resource_path).is_equal("res://assets/vfx/ally/ink_dragon_head.png")
	assert_int(d.lash_u.size()).is_equal(d.lash_at.size())
	assert_array(d.warm_textures()).has_size(4)


## 굽은 곳이 각지지 않게 마디 사이를 나눠도 마디는 그대로 지나고, 꺾임이 확 준다 (35).
func test_bends_are_drawn_round() -> void:
	const PAINTER := preload("res://scripts/world/hazards/dream_dragon_painter.gd")
	var p := _plan()
	for u: float in [-0.9, -0.5, 0.0]:
		p.pose(u, FAR)
		var way: PackedVector2Array = PAINTER.smooth(p.spine, 3)
		assert_int(way.size()).is_equal((p.spine.size() - 1) * 3 + 1)
		assert_vector(way[30]).is_equal_approx(p.spine[10], Vector2.ONE * 0.01)
		assert_float(_sharpest(way)).override_failure_message("때 %.1f" % u).is_less(_sharpest(p.spine) * 0.75)


func _sharpest(way: PackedVector2Array) -> float:
	var most := 0.0
	for j in range(2, way.size()):
		most = maxf(most, absf((way[j - 1] - way[j - 2]).angle_to(way[j] - way[j - 1])))
	return most


## 머리가 돌 때 납작해지지도 둘로 보이지도 않는다: 넘어가는 내내 크기 그대로, 가운데에서 한 번에 뒤집힌다 (35).
func test_head_turns_at_full_size() -> void:
	const PAINTER := preload("res://scripts/world/hazards/dream_dragon_painter.gd")
	for k in 21:
		var roll := -1.0 + k * 0.1
		var xf: Transform2D = PAINTER.upright(roll)
		assert_float(xf.y.length()).override_failure_message("넘어감 %.1f" % roll).is_equal(1.0)
		if absf(roll) > 0.05:
			assert_float(xf.y.y).is_equal(signf(roll))


## 돈 뒤 머리가 거꾸로(턱이 위로) 남지 않고, 굽이마다 한 번만 바뀐다 (35).
func test_head_is_upright_after_each_turn() -> void:
	const PAINTER := preload("res://scripts/world/hazards/dream_dragon_painter.gd")
	for view in VIEWS:
		var p := _plan()
		p.size = view
		var now: Vector2 = PAINTER.tilt(p, -1.35, -1.0, 0.0, 1.0)
		var flips := 0
		for k in range(1, 78):
			var was := now.x
			var u := -1.35 + k * TICK
			now = PAINTER.tilt(p, u, TICK, now.x, now.y)
			flips += 1 if (was >= 0.0) != (now.x >= 0.0) else 0
			p.pose(u, FAR)
			if absf(p.face.x) > 0.35:
				assert_bool(PAINTER.upright(now.x).y.y == signf(p.face.x)).override_failure_message("화면 %s 때 %.2f 거꾸로" % [view, u]).is_true()
		assert_int(flips).override_failure_message("화면 %s" % view).is_equal(3)
