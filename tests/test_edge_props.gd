extends GdUnitTestSuite
## 가장자리 둑·큰 소품 앞 가림·막는 원 밑동 맞춤 (2026-12-03 초충도 수박밭 시안).

const ST := "res://data/stages/chochungdo.tres"
const HERO_R := 22.0  # main.tscn 영웅 몸 원


func test_field_exits_are_clear_of_blockers() -> void:
	var st := load(ST) as StageTheme
	for e in st.zones[0].exits:
		for c in st.map_blockers:
			assert_float(e.distance_to(Vector2(c.x, c.y))).is_greater(c.z + HERO_R)


## ㉮ 구역 넘기 길: 오른쪽 끝을 따라 난간(872,724)으로 곧장 걸으면 끝 바위에 끼지 않고 내려간다
## (끝에 닿은 바위는 원 가운데를 테두리 밖 45px에 둬, 부딪히면 안쪽으로 미끄러져 돈다 — 원 두 개면 사이 홈에 끼고,
## 영웅 몸(떠 있는 움직임)은 15도 안으로 정면에 부딪히면 미끄러지지 않고 선다).
func test_walk_down_right_edge_reaches_exit() -> void:
	var st := load(ST) as StageTheme
	var obs: Obstacles = auto_free(Obstacles.new())
	add_child(obs)
	obs.build(st.map_blockers)
	var body: CharacterBody2D = auto_free(CharacterBody2D.new())
	body.collision_mask = Obstacles.LAYER
	body.motion_mode = CharacterBody2D.MOTION_MODE_FLOATING  # main.tscn 영웅과 같게 (wall_min_slide_angle 15도 기본)
	var shape := CollisionShape2D.new()
	shape.shape = CircleShape2D.new()
	(shape.shape as CircleShape2D).radius = HERO_R
	body.add_child(shape)
	add_child(body)
	body.global_position = Vector2(869, -260)
	await get_tree().physics_frame
	var goal := Vector2(872, 724)
	for i in 360:  # 6초, 초당 330px
		body.velocity = (goal - body.global_position).normalized() * 330.0
		body.move_and_slide()
		body.global_position = WalkArea.clamp_point(st.walk_area, body.global_position)
		await get_tree().physics_frame
		if body.global_position.distance_to(goal) < 60.0:
			break
	assert_float(body.global_position.distance_to(goal)).is_less(60.0)


func test_field_entry_is_clear_of_blockers() -> void:  # 들어서는 자리가 수박 원에 박혀 있었다 (예전 191)
	var st := load(ST) as StageTheme
	for c in st.map_blockers:
		assert_float(st.zones[0].entry.distance_to(Vector2(c.x, c.y))).is_greater(c.z + HERO_R)


## 주머니 없음 (난이도 탐침 ㉮·㉯): 원과 원, 원과 테두리 사이 틈은 겹치거나(붙음) 영웅 지름보다 넓다 — 영웅·들쥐가 끼어 머물 틈이 없게.
func test_no_pockets_narrower_than_hero() -> void:
	var st := load(ST) as StageTheme
	var r := Rect2(-870, -1370, 1740, 2740)  # 수박밭 걷는 영역
	var d := HERO_R * 2.0
	var list := st.map_blockers
	for i in list.size():
		var a := list[i]
		for g in [a.x - a.z - r.position.x, r.end.x - a.x - a.z, a.y - a.z - r.position.y, r.end.y - a.y - a.z]:
			assert_bool(g <= 0.0 or g >= d).override_failure_message("벽 주머니 %s 틈 %.0f" % [a, g]).is_true()
			# 쐐기: 벽을 넘는 원은 가운데가 영웅 걷는 줄보다 밖 (15도 넘게 비스듬히 부딪혀 안쪽으로 미끄러지게).
			# 수박(-742,888)만 예외 — 그림이 벽에서 380px라 가운데를 밖에 두면 들어서는 자리(-769,700)를 덮는다.
			if g <= 0.0 and not is_equal_approx(a.x, -742.0):
				assert_float(g + a.z).override_failure_message("벽 쐐기 %s" % a).is_less_equal(HERO_R - (a.z + HERO_R) * sin(deg_to_rad(15.0)))
		for j in range(i + 1, list.size()):
			var b := list[j]
			var gap := Vector2(a.x, a.y).distance_to(Vector2(b.x, b.y)) - a.z - b.z
			assert_bool(gap < 0.0 or gap >= d).override_failure_message("원 사이 주머니 %s %s 틈 %.0f" % [a, b, gap]).is_true()


func test_blockers_sit_on_prop_bases_not_leaves() -> void:
	var st := load(ST) as StageTheme
	for c in st.map_blockers:  # 잎·꽃을 덮던 큰 원(200)은 밑동·바위 크기로
		assert_float(c.z).is_less_equal(180.0)


func test_behind_only_above_base_and_near_box() -> void:
	var d := PropOccluderData.new()
	var box := Rect2(0, 0, 200, 300)
	assert_bool(PropOccluders.behind(Vector2(100, 250), box, 300.0, d)).is_true()
	assert_bool(PropOccluders.behind(Vector2(100, 320), box, 300.0, d)).is_false()  # 밑동 앞(아래)
	assert_bool(PropOccluders.behind(Vector2(400, 250), box, 300.0, d)).is_false()  # 옆으로 멀리
	assert_bool(PropOccluders.behind(Vector2(100, -200), box, 300.0, d)).is_false()  # 그림 위로 멀리


func test_edge_points_face_outward() -> void:
	var rect := PackedVector2Array([Vector2(-100, -100), Vector2(100, -100), Vector2(100, 100), Vector2(-100, 100)])
	for poly in [rect, _reversed(rect)]:
		var pts := EdgeBank.edge_points(poly, 20.0)
		assert_int(pts.size()).is_equal(40)
		for p in pts:
			var at: Vector2 = p[0]
			var out: Vector2 = p[1]
			assert_float((at + out * 10.0).length()).is_greater(at.length())


func test_arena_sets_up_bank_and_occluders_for_field() -> void:
	var arena: Arena = auto_free(Arena.new())
	add_child(arena)
	var st := load(ST) as StageTheme
	arena.apply_theme(st)
	assert_bool(arena.bank.visible).is_true()
	var occ := arena.occluders
	assert_bool(occ.is_physics_processing()).is_true()
	var hero: Node2D = auto_free(Node2D.new())
	add_child(hero)
	occ.player = hero
	hero.global_position = Vector2(700, -100)  # 오이 시렁 밑동(104) 위 = 뒤
	for i in 20:
		await get_tree().physics_frame
	assert_int(occ.shown_count()).is_greater(0)
	hero.global_position = Vector2(0, 300)  # 빈 가운데
	for i in 20:
		await get_tree().physics_frame
	assert_int(occ.shown_count()).is_equal(0)


func _reversed(p: PackedVector2Array) -> PackedVector2Array:
	var r := p.duplicate()
	r.reverse()
	return r
