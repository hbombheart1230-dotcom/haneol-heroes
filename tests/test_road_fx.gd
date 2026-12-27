extends GdUnitTestSuite
## 길을 따라 나는 효과 (RoadFx, 30): 이만주 먼 돌진의 얼음 금 · 모용희 갈고리의 줄과 눈바람.

const CRACK := "res://data/vfx/road/limanju_crack.tres"
const PULL := "res://data/vfx/road/murongxi_pull.tres"


func _far(id: String) -> Array:
	var e := load("res://data/enemies/%s.tres" % id) as EnemyData
	for t: EnemyTraitData in e.traits:
		if t.habit_far_attack:
			return [e.attack_fx, t.habit_far_attack]
	return []


func test_far_attacks_use_their_road() -> void:
	for c: Array in [["four_garrisons_chief", CRACK, EnemyAttackData.Kind.CHARGE], ["yodong_murongxi", PULL, EnemyAttackData.Kind.PULL]]:
		var got := _far(c[0])
		assert_int((got[1] as EnemyAttackData).kind).is_equal(c[2])
		assert_object(RoadFx.of(got[0], got[1])).is_same(load(c[1]))
		assert_bool(EnemyBladeTrail.has_art(got[1], got[0])).is_true()  # 획은 하나


## 원소를 빌려 쓰는 정예·중장은 예전대로, 다른 종류의 공격에도 안 걸린다.
func test_road_only_for_its_owner_and_kind() -> void:
	var got := _far("four_garrisons_chief")
	var borrow := EnemyFxSet.new()
	assert_object(RoadFx.of(borrow, got[1])).is_null()
	var cut := (got[1] as EnemyAttackData).duplicate() as EnemyAttackData
	cut.kind = EnemyAttackData.Kind.THRUST
	assert_object(RoadFx.of(got[0], cut)).is_null()


func test_side_bands_speak_the_same_ice() -> void:
	assert_object((load("res://data/vfx/enemy/limanju_fx.tres") as EnemyFxSet).band_piece.road).is_same(load(CRACK))


## 조각은 맞는 띠 안에 서고, 수가 넘치지 않고, 앞에서 뒤로 차례다.
func test_shards_stand_inside_the_band() -> void:
	for size: Vector2 in [Vector2(620, 110), Vector2(1600, 320)]:
		var n: RoadFx = auto_free(RoadFx.make(load(CRACK), size.x, size.y, 0.0))
		var list := n.shards()
		assert_int(list.size()).is_between(8, RoadFx.SHARD_MAX)
		var last := -100.0
		for s in list:
			var at: Vector2 = s["at"]
			assert_float(absf(at.y)).is_less_equal(size.y * 0.5)
			assert_float(at.x).is_between(0.0, size.x)
			assert_float(at.x).is_greater(last - size.x / list.size())
			last = at.x


## 솟는 조각의 밑동은 곧은 변이 아니라 화면 아래로 뾰족하다 (12-26: 잘린 그림처럼 보였다). 길이 어느 쪽으로 누워도 같다.
func test_shard_foot_points_down() -> void:
	for turn: float in [0.0, 1.2, PI * 0.5]:
		var n: RoadFx = auto_free(RoadFx.make(load(CRACK), 620.0, 110.0, turn))
		var pts := PackedVector2Array()
		var uvs := PackedVector2Array()
		var cols := PackedColorArray()
		var idx := PackedInt32Array()
		n._shard({"at": Vector2(100, 40), "h": 60.0, "lean": Vector2.ZERO}, pts, uvs, cols, idx)
		assert_int(pts.size()).is_equal(12)
		assert_int(idx.size()).is_equal(18)
		var down := Vector2.DOWN.rotated(-turn)
		for face in 3:
			var foot := pts[face * 4 + 3]
			for j in 2:
				assert_float((foot - pts[face * 4 + j]).dot(down)).is_greater(5.0)
			assert_float(cols[face * 4 + 3].a).is_equal(0.0)  # 밑동은 솟지 않는다
			assert_vector(uvs[face * 4 + 3]).is_equal(uvs[face * 4])


func test_leaves_by_itself_and_keeps_global_random() -> void:
	seed(5)
	var want := randi()
	seed(5)
	for p: String in [CRACK, PULL]:
		var n := RoadFx.make(load(p), 480.0, 90.0, 1.2, Vector2(300, 200), true)
		add_child(n)
		n._draw()
		n._process(0.1)
		assert_bool(n.is_queued_for_deletion()).is_false()
		n._process(n.data.life)
		assert_bool(n.is_queued_for_deletion()).is_true()
	assert_int(randi()).is_equal(want)


func test_warmed_before_the_fight() -> void:
	for c: Array in [["limanju", CRACK], ["murongxi", PULL]]:
		var found := FxWarmup.collect([load("res://data/vfx/enemy/%s_fx.tres" % c[0])])
		assert_bool((found["flow"] as Array).has((load(c[1]) as RoadFxData).shader())).is_true()
		assert_bool((found["flow"] as Array).has(IceSpikes.DRY)).is_equal(c[0] == "limanju")  # 마른 붓 송곳


## 옆 띠의 금은 돌진과 같은 쪽으로 달린다 (0.15초 늦게 터져 그때 대장은 저쪽 끝: 가까운 끝에서 그으면 거꾸로였다, 독립 검토 12-25).
func test_side_cracks_run_with_the_charge() -> void:
	for dir: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2(0.6, 0.8)]:
		var l := BandMarkFx.road_line(Vector2(50, 60), dir, 460.0, 320.0)
		assert_float((l["aim"] as Vector2).dot(dir)).is_equal_approx(1.0, 0.001)
		assert_vector(l["a"]).is_equal_approx(Vector2(50, 60) - dir * 230.0, Vector2(0.1, 0.1))
		assert_float(l["w"]).is_equal(320.0)


func _puller(hit: bool) -> Enemy:
	var e: Enemy = auto_free((load("res://scenes/enemy.tscn") as PackedScene).instantiate())
	e.data = load("res://data/enemies/waegun_soldier.tres") as EnemyData
	add_child(e)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 330)
	e.target = p
	e.attack.last_hit = hit
	return e


## 끌린 자국은 정말 맞아 끌릴 때만: 막음·무적이면 갈고리는 길 끝까지 갔다 되감기고, 버팀 중이면 걸려도 안 끌린다.
func test_hook_drags_only_when_the_pull_lands() -> void:
	var d := _far("yodong_murongxi")[1] as EnemyAttackData
	assert_vector(RoadFx.grab(_puller(false), d, Vector2.ZERO, Vector2.DOWN)).is_equal(Vector2(d.length, d.length))
	var e := _puller(true)
	var got := RoadFx.grab(e, d, Vector2.ZERO, Vector2.DOWN)
	assert_float(got.x).is_equal_approx(330.0, 0.1)
	assert_float(got.y).is_between(100.0, d.pull_distance)
	(e.target as Player).cc_guard.take(self, 0.5, 1.0)
	assert_float(RoadFx.grab(e, d, Vector2.ZERO, Vector2.DOWN).y).is_equal(0.0)


## 셈이 읽는 끌리는 초와 길 자료의 끌리는 초가 같다 (갈고리와 영웅이 함께 온다).
func test_hook_and_hero_come_together() -> void:
	assert_float((load(PULL) as RoadFxData).run).is_equal_approx((_far("yodong_murongxi")[1] as EnemyAttackData).pull_time, 0.001)


## 치는 순간 정말 길이 놓이고 (부르는 쪽은 옛 그림을 안 그린다), 옆 띠가 터질 때도 붓 획 대신 길이 놓인다.
func test_strike_and_side_bands_lay_a_road() -> void:
	var was := Feedback.instance
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	var roads := func() -> int: return fb.fx.get_children().filter(func(n: Node) -> bool: return n is RoadFx).size()
	for id: String in ["four_garrisons_chief", "yodong_murongxi"]:
		var got := _far(id)
		var e := _puller(true)
		e.attack.data = got[1]
		e.attack.aim_dir = Vector2.DOWN
		var had: int = roads.call()
		assert_bool(BossElementFx.burst(e, got[1], got[0])).override_failure_message(id).is_true()
		assert_int(roads.call()).is_equal(had + 1)
	var before: int = roads.call()
	assert_bool(BandMarkFx.fill(load("res://data/combat/lane_flanks.tres"), load("res://data/vfx/enemy/limanju_fx.tres"), null, Vector2.ZERO, Vector2.DOWN, 341.0)).is_true()
	assert_int(roads.call()).is_equal(before + 1)
	Feedback.instance = was


## 줄과 바람은 대장 손에서: 손이 어디로 가도 그리는 네모 안에 있고, 3D 몸이 없으면 몸 가운데 그대로.
func test_rope_starts_at_the_hand() -> void:
	assert_vector(RoadFx.hold(Vector2(30, -40))).is_equal(Vector2(30, -40))
	assert_vector(RoadFx.hold(Vector2(900, -900))).is_equal(Vector2(RoadFx.HAND.x, -RoadFx.HAND.y))
	assert_bool(EnemyBladeTrail.hand(null).is_finite()).is_false()
	assert_bool(EnemyBladeTrail.hand(_puller(true)).is_finite()).is_false()


## 네모의 자리 값이 조각·눈송이 표시와 겹치면 모서리가 눈송이로 읽혀 흰 세모가 화면에 떴다 (12-25 영상에서 잡음).
func test_quad_never_looks_like_a_flake_or_shard() -> void:
	for c: Array in [[PULL, -RoadFx.FLAKE + 0.5], [CRACK, -9.5]]:  # 셰이더가 표시로 읽기 시작하는 값
		var n: RoadFx = auto_free(RoadFx.make(load(c[0]), 480.0, 90.0, 0.0))
		for v in n.quad():
			assert_float(v.x).is_greater(float(c[1]))
	assert_str(FileAccess.get_file_as_string("res://shaders/road_pull.gdshader")).contains("UV.x < -999.5")
	assert_str(FileAccess.get_file_as_string("res://shaders/road_crack.gdshader")).contains("UV.x < -9.5")


## 필살 마지막 도약의 얼음 기둥은 굳은 범위 가운데(맞는 자리)에, 평소 도약은 내려선 자리에.
## 게임의 차례 그대로: 반드시 맞는 타(forced)가 범위를 걷은 뒤에 그림을 그린다.
func test_special_spikes_rise_where_it_hits() -> void:
	var e := _puller(true)
	var p := e.target as Player
	p.health.max = 500
	p.health.current = 500
	var land := Vector2(10, 20)
	assert_vector(BossElementFx.spikes(e, land, 150.0, Vector2.DOWN)[0]).is_equal(land)
	e.set_meta(PilsalRange.CENTER, p.global_position)
	e.set_meta(PilsalRange.DIR, Vector2.DOWN)
	e.set_meta(PilsalRange.EXIT, 160.0)
	e.set_meta(PilsalRange.LOCKED, true)
	e.set_meta(BossPilsalAnswer.SURE, true)
	e.attack.data = (load("res://data/enemies/four_garrisons_chief.tres") as EnemyData).boss_feel.big_beat.attack.follow_up
	e.attack.set_meta(BossPilsalAnswer.ATTACK_MUST, e.get_instance_id())
	assert_that(PilsalAnswerMiss.forced(e.attack, p)).is_not_null()
	assert_bool(PilsalRange.active(e)).is_false()
	var got := BossElementFx.spikes(e, land, 150.0, Vector2.DOWN)
	assert_vector(got[0]).is_equal(p.global_position)
	assert_float(got[1]).is_less_equal(160.0 * 0.8)  # 살 곳을 덮지 않는다
	assert_vector(got[2]).is_equal(Vector2.ZERO)
	e.attack.windup_serial += 1  # 다음 타는 평소대로
	assert_vector(BossElementFx.spikes(e, land, 150.0, Vector2.DOWN)[0]).is_equal(land)


## 늦은 타가 걸려 있거나 그 뒤에 범위가 걷혀도, 그새 시작한 평소 도약의 기둥은 제 자리에 솟는다 (독립 검토 12-25).
func test_a_late_special_does_not_move_the_next_leap() -> void:
	var e := _puller(true)
	e.set_meta(PilsalRange.CENTER, Vector2(200, 300))
	e.set_meta(PilsalRange.LOCKED, true)
	assert_vector(BossElementFx.spikes(e, Vector2(10, 20), 150.0, Vector2.DOWN)[0]).is_equal(Vector2(10, 20))
	PilsalRange.clear(e)
	assert_vector(BossElementFx.spikes(e, Vector2(10, 20), 150.0, Vector2.DOWN)[0]).is_equal(Vector2(10, 20))


## 넓은 띠의 솟는 조각은 판이 깨져 퍼지는 차례대로 (가운데 먼저), 길은 앞에서 뒤로.
func test_shards_follow_the_breaking_ice() -> void:
	var wide: RoadFx = auto_free(RoadFx.make(load(CRACK), 341.0, 320.0, 0.0))
	assert_float(wide.born(Vector2(170.5, 0))).is_equal_approx(0.0, 0.001)
	assert_float(wide.born(Vector2(0, 0))).is_equal_approx(wide.born(Vector2(341, 0)), 0.001)
	var road: RoadFx = auto_free(RoadFx.make(load(CRACK), 620.0, 110.0, 0.0))
	assert_float(road.born(Vector2(62, 0))).is_equal_approx(0.1, 0.001)


func test_leap_trail_is_the_same_ice() -> void:
	assert_object(LeapTrail.ROAD.shader()).is_same((load(CRACK) as RoadFxData).shader())
	assert_float(LeapTrail.ROAD.shard_gap).is_equal(0.0)


## 필살의 끝: 도약 길보다 확실히 크고, 한 박자 온전하다가 깨지고, 살 곳은 덮지 않는다 (좁아져서 끝이 가까울 때도).
func test_finale_is_the_biggest_ice_and_leaves_the_way_out() -> void:
	var r := LeapTrail.FINALE
	assert_bool(r.disc).is_true()
	assert_float(r.snap).is_between(0.12, 0.3)
	assert_float(r.life).is_greater(r.snap + 0.5)
	assert_float(160.0 * r.cover * 2.0).is_greater(LeapTrail.WIDTH * 3.0)
	assert_float(LeapTrail.LAND.snap).is_equal(0.0)
	assert_int(int(LeapTrail.LAND.shard_gap)).is_equal(0)
	for x: EnemyAttackData in (load("res://data/enemies/four_garrisons_chief.tres") as EnemyData).phases[0].patterns:
		if x.move_name == "사냥 도약":
			assert_float(x.radius * LeapTrail.LAND.cover * 1.3).is_less(160.0 * r.cover)  # 평소 착지 판보다 확실히 크게
	for exit: float in [160.0, 70.0]:
		for out in PilsalShape.outs(PilsalRange.Kind.RAYS, Vector2.DOWN, exit):  # 살 곳으로 나가는 길
			assert_float(out.length()).is_greater(exit * r.cover)
	var n: RoadFx = auto_free(RoadFx.make(r, 352.0, 352.0, 0.0))
	assert_int(n.shards().size()).is_between(10, RoadFx.SHARD_MAX)
	for s in n.shards():
		assert_float((s["at"] as Vector2).distance_to(Vector2(176, 0))).is_less_equal(176.0 * 0.56)  # 파인 골 안쪽: 얼음 없는 데 서지 않는다


## 도약이 내려서면 정말 얼음판과 기둥이 놓인다: 필살은 굳은 자리에 큰 판, 평소는 내려선 자리에 작은 판. 기둥은 판 위에 (독립 검토 12-25).
func test_landing_lays_ice_under_the_spikes() -> void:
	var was := Feedback.instance
	var fx := load("res://data/vfx/enemy/limanju_fx.tres") as EnemyFxSet
	var leap := (load("res://data/enemies/four_garrisons_chief.tres") as EnemyData).boss_feel.big_beat.attack.follow_up
	for special: bool in [false, true]:
		var world: Node2D = auto_free(Node2D.new())
		add_child(world)
		var spawner := Node2D.new()
		spawner.name = "EnemySpawner"
		world.add_child(spawner)
		var fb: Feedback = auto_free(Feedback.new())
		fb.fx = FxLayer.new()
		world.add_child(fb.fx)
		add_child(fb)
		Feedback.instance = fb
		var mark := Node2D.new()  # 먼저 놓인 예고
		spawner.add_child(mark)
		var e := _puller(true)
		e.reparent(spawner)
		e.attack.data = leap
		e.set_meta(BossElementFx.LEAP_FROM, e.global_position + Vector2(0, -250))
		if special:
			e.set_meta(PilsalRange.CENTER, Vector2(200, 300))
			e.set_meta(PilsalRange.DIR, Vector2.DOWN)
			e.set_meta(PilsalRange.EXIT, 160.0)
			PilsalRange.note_hit(e)
			PilsalRange.clear(e)
		assert_bool(BossElementFx.burst(e, leap, fx)).is_true()
		var ice: Array = spawner.get_children().filter(func(n: Node) -> bool: return n is RoadFx and (n as RoadFx).data.disc)
		var up: Array = spawner.get_children().filter(func(n: Node) -> bool: return n is IceSpikes)
		assert_int(ice.size()).is_equal(1)
		var paths: Array = spawner.get_children().filter(func(n: Node) -> bool: return n is RoadFx and not (n as RoadFx).data.disc)
		assert_int(paths.size()).is_equal(0 if special else 1)  # 필살에는 뛰어온 길이 없다
		assert_int(up.size()).is_equal(1)
		assert_object((ice[0] as RoadFx).data).is_same(LeapTrail.FINALE if special else LeapTrail.LAND)
		assert_vector((up[0] as Node2D).global_position).is_equal(Vector2(200, 300) if special else e.global_position)
		assert_int((up[0] as Node).get_index()).is_greater((ice[0] as Node).get_index())
		assert_int(mark.get_index()).is_greater((ice[0] as Node).get_index())
		assert_int(e.get_index()).is_greater((up[0] as Node).get_index())
	Feedback.instance = was


## 사냥개 부르고 내려찍기 (33): 뛰지 않으니 겨눈 자리가 언다 (예전 도약의 길은 긋지 않는다). 맞는 첫 칸에 판이 다 깔리고 0.3초 넘게 남고 판정의 8할을 넘게 덮는다.
func test_limanju_slam_freezes_the_aimed_spot() -> void:
	var was := Feedback.instance
	var pool := load("res://data/enemies/draw/limanju_four_pool.tres") as BossDrawPool
	var slam: EnemyAttackData = null
	for a: EnemyAttackData in pool.skills:
		if a.resource_name == "draw_hounds_slam":
			slam = a.follow_up
	assert_bool(slam.leap).is_false()
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var spawner := Node2D.new()
	spawner.name = "EnemySpawner"
	world.add_child(spawner)
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = FxLayer.new()
	world.add_child(fb.fx)
	add_child(fb)
	Feedback.instance = fb
	var e := _puller(true)
	e.reparent(spawner)
	e.attack.data = slam
	e.attack.target_point = Vector2(60, 150)
	e.set_meta(BossElementFx.LEAP_FROM, Vector2(-900, 0))
	assert_bool(BossElementFx.burst(e, slam, load("res://data/vfx/enemy/limanju_fx.tres") as EnemyFxSet)).is_true()
	var ice: Array = spawner.get_children().filter(func(n: Node) -> bool: return n is RoadFx)
	var up: Array = spawner.get_children().filter(func(n: Node) -> bool: return n is IceSpikes)
	var paw := RoadFx.paw(load("res://data/vfx/road/limanju_paws.tres") as RoadFxData, Vector2(300, -40), 40.0, Vector2(3, 4))  # 사냥개 발밑: 개 밑에 가운데, 달리는 쪽으로 길쭉
	Feedback.instance = was
	assert_vector(paw.to_global(Vector2(paw.length * 0.5, 0))).is_equal_approx(Vector2(300, -40), Vector2.ONE)
	assert_float(paw.global_transform.x.length() / paw.global_transform.y.length()).is_equal_approx(RoadFx.STRETCH * RoadFx.STRETCH, 0.01)
	assert_float(absf(paw.global_transform.x.angle_to(Vector2(3, 4)))).is_less(0.26)
	assert_int(ice.size()).is_equal(1)
	assert_int(up.size()).is_equal(1)
	assert_vector((up[0] as Node2D).global_position).is_equal(e.attack.target_point)
	assert_object((up[0] as Node2D).material).is_not_null()  # 마른 붓 송곳
	var tall := (up[0] as IceSpikes)._rough.map(func(s: Dictionary) -> float: return (s["tip"] as Vector2).distance_to(s["root"]) / (up[0] as IceSpikes).r)
	assert_int(tall.filter(func(k: float) -> bool: return k > 0.85).size()).is_equal(IceSpikes.LONG.size())
	assert_int(tall.filter(func(k: float) -> bool: return k < 0.72).size()).is_equal(IceSpikes.COUNT - IceSpikes.LONG.size())
	var r := (ice[0] as RoadFx).data
	assert_vector((ice[0] as RoadFx).to_global(Vector2((ice[0] as RoadFx).length * 0.5, 0))).is_equal_approx(e.attack.target_point, Vector2.ONE)
	assert_object(r).is_same(LeapTrail.SLAM)
	assert_float(r.run * 0.9).is_less_equal(RoadFx.START)
	assert_float(r.life * 0.45 - RoadFx.START).is_greater_equal(0.3)  # 판이 스러지기 시작하는 때 (road_crack의 melt)
	var low := 1.0  # 판이 덮는 넓이 ÷ 맞는 원 (road_crack의 corner, 13각형): 씨앗마다
	for salt in 60:
		var c := PackedFloat32Array()
		for k in 13:
			c.append(1.0 - 0.26 * fposmod(sin(k * 4.17 + salt / 60.0 * 23.0) * 43758.5453, 1.0) * (1.0 - 0.55 * r.solid))
		var sum := 0.0
		for k in 13:
			sum += c[k] * c[(k + 1) % 13]
		low = minf(low, sum * 0.5 * sin(TAU / 13.0) / PI * r.cover * r.cover)
	assert_float(low).is_greater_equal(0.8)
	assert_float(r.solid).is_greater(0.5)
	assert_float(LeapTrail.LAND.solid + LeapTrail.FINALE.solid + LeapTrail.ROAD.solid).is_equal(0.0)  # 평소 도약·필살·길은 그대로
