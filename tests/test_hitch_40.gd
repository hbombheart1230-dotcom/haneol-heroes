extends GdUnitTestSuite
## 끊김 (40): 다시 쓰는 묶음이 새로 만든 것과 비트까지 같고, 영웅 3D 화면 크기를 바꾼 횟수를 기록이 센다.

const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")


func after_test() -> void:
	TelegraphPaint.clear_cache()
	TelegraphRing.clear_cache()
	GruntSquads.clear()


## 고치기 전 채움: 한지 고리와 먹 고리를 그때마다 통째로 만든다.
func _old_fill(inner: float, outer: float, s: TelegraphStyleData, k: float, seed: float) -> Array:
	var n := maxi(32, int(TAU * outer * 0.8 / s.seg_px))
	var mid := lerpf(inner, outer, clampf(TelegraphPaint._bleed(s, k), 0.0, 1.0))
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var w := Vector2(s.ring_wobble, s.ring_feather)
	_old_annulus(pts, cols, uvs, idx, inner, outer, outer, n, Color(Ink.PAPER, s.paper_under_alpha), w, seed)
	if mid > inner + 0.5:
		_old_annulus(pts, cols, uvs, idx, inner, mid, outer, n, Color(s.fill_color(), TelegraphPaint._ink_alpha(s, k)), w, seed + 5.0)
	return [idx, pts, cols, uvs]


func _old_annulus(pts: PackedVector2Array, cols: PackedColorArray, uvs: PackedVector2Array, idx: PackedInt32Array,
		r0: float, r1: float, box: float, n: int, col: Color, w: Vector2, seed: float) -> void:
	var base := pts.size()
	var g := TelegraphPaint.GRAIN_UV
	var clear := Color(col, 0.0)
	var band := r1 - r0
	var sq := TelegraphPaint.squash()
	for i in n + 1:
		var t := TAU * i / n
		var u := Vector2(cos(t), sin(t) * sq)
		var j := i % n
		var ro := r1 * (1.0 - w.x * (0.55 * TelegraphPaint._wave(j, seed, 0.7) + 0.45 * TelegraphPaint._hash(j, seed)))
		var ri := maxf(r0 * (1.0 - w.x * 0.5 * (TelegraphPaint._wave(j, seed + 9.0, 1.3) - 0.5) * 2.0), 0.0)
		var f := minf(w.y, band * 0.4) if band > 0.0 else 0.0
		for e in [[ro + f, clear], [ro - f * 0.5, col], [ri + f * 0.5, col], [maxf(ri - f, 0.0), clear]]:
			var p: Vector2 = u * float(e[0])
			pts.append(p)
			cols.append(e[1])
			uvs.append(g.position + (p / Vector2(box, box * sq) * 0.5 + Vector2(0.5, 0.5)) * g.size)
		if i > 0:
			var q := base + (i - 1) * 4
			for m in 3:
				idx.append_array(PackedInt32Array([q + m, q + 4 + m, q + 5 + m, q + m, q + 5 + m, q + 1 + m]))


func test_ring_fill_is_the_same_mesh() -> void:
	var s := TelegraphStyleData.default()
	for row: Array in [[140.0, 380.0, 1.0], [0.0, 90.0, 3.5], [33.3, 41.7, 0.0], [60.0, 220.5, 7.0]]:
		for k: float in [0.0, 0.013, 0.37, 0.5, 0.991, 1.0, 0.37]:  # 먼저 만든 묶음을 다시 쓴 뒤에도
			var was := _old_fill(row[0], row[1], s, k, row[2])
			var now := TelegraphRing._fill_mesh(row[0], row[1], s, k, row[2])
			for i in 4:
				assert_bool(now[i] == was[i]).override_failure_message("%s k=%s 칸 %d" % [row, k, i]).is_true()


## 부채·띠 채움의 삼각형은 엔진이 그릴 때마다 나누던 것과 같다.
func test_fill_keeps_the_engine_triangles() -> void:
	var node: Node2D = auto_free(Node2D.new())
	add_child(node)
	node.draw.connect(func() -> void:
		TelegraphPaint._fill(node, TelegraphPaint.Rim.CONE, 200.0, 0.7, Vector2.ZERO, 0.3, Vector2.ONE, Color.RED)
		TelegraphPaint._fill(node, TelegraphPaint.Rim.BAND, 260.0, 30.0, Vector2.ZERO, 0.3, Vector2.ONE, Color.RED)
		TelegraphPaint._fill(node, TelegraphPaint.Rim.CONE, 150.0, PI, Vector2.ZERO, 0.0, Vector2.ONE, Color.RED))
	node.queue_redraw()
	await get_tree().process_frame
	await get_tree().process_frame
	assert_int(TelegraphPaint._cache.size()).is_equal(3)
	for e: Array in TelegraphPaint._cache.values():
		assert_int((e[2] as PackedInt32Array).size()).is_greater(0)
		assert_bool(e[2] == Geometry2D.triangulate_polygon(e[0])).is_true()


## 표가 꽉 차면 먼저 만든 절반만 지운다 (떠 있는 예고가 한 틀에 모두 다시 만들어지지 않게).
func test_trim_drops_only_the_older_half() -> void:
	var c := {}
	for i in 9:
		c[i] = i
	TelegraphRing.trim(c, 10)
	assert_int(c.size()).is_equal(9)
	TelegraphRing.trim(c, 9)
	assert_array(c.keys()).is_equal([5, 6, 7, 8])


## 무리 자리는 사람마다 따로 센 것과 같다: 각·수·안팎이 바뀌어도.
func test_squad_spots_match_a_fresh_count() -> void:
	var sd := GruntSquadData.get_default()
	var s := GruntSquads.Squad.new()
	s.center = Vector2(12.0, -7.0)
	for n: int in [3, 5]:
		s.ids.clear()
		for i in n:
			s.ids.append(i)
		for inside: bool in [false, true]:
			s.inside = inside
			for theta: float in [0.2, 2.9, 0.2]:
				var d: FormationData = sd.inside if inside else sd.wait
				var out := Vector2.from_angle(theta)
				for i in n:
					var fresh := WalkArea.clamp_point(GruntSquads._ground, s.center + out * d.radius + FormationLayout.offsets(d, n, -out)[i])
					assert_bool(GruntSquads._spot(s, i, sd, theta) == fresh).is_true()


## 정예는 쓸 사본 하나만 만든다 (예전엔 졸병 배율 사본을 만들고 버렸다). 고르는 것은 예전과 같다.
func test_spawn_makes_only_the_copy_it_uses() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	var calls := []
	var d := EnemyData.new()
	sp.elite_data = EnemyData.new()
	assert_object(SpawnEntry.scaled(sp, d, false)).is_same(d)
	assert_object(SpawnEntry.scaled(sp, d, true)).is_same(d)
	sp.data_scaler = func(e: EnemyData) -> EnemyData:
		calls.append("data")
		return e
	assert_object(SpawnEntry.scaled(sp, d, true)).is_same(d)  # 정예 배율이 없으면 졸병 배율
	sp.elite_scaler = func(e: EnemyData) -> EnemyData:
		calls.append("elite")
		return e
	SpawnEntry.scaled(sp, d, true)
	SpawnEntry.scaled(sp, d, false)
	assert_object(SpawnEntry.scaled(sp, sp.elite_data, true)).is_null()
	assert_array(calls).is_equal(["data", "elite", "data"])


## 세게 맞아 굽힐 때마다 3D 화면을 두 번 다시 잡는다 (넓힘·줄임). wide_hold를 크게 두면 판 내내 한 번 — 끊김 기록(view_n)이 그대로 센다.
func test_log_counts_hero_view_resizes() -> void:
	var was: Variant = ProjectSettings.get_setting("hh/art/live3d", true)
	ProjectSettings.set_setting("hh/art/live3d", true)
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/shin_saimdang.tres")
	var c := SkillCaster.new()
	c.name = "SkillCaster"
	c.player = p
	c.projectile_scene = PROJECTILE_SCENE
	c.world = self
	c.enemy_source = func() -> Array: return []
	p.add_child(c)
	add_child(p)
	var v := PlayerView.new()
	v.player = p
	p.add_child(v)
	v.set_physics_process(false)
	ProjectSettings.set_setting("hh/art/live3d", was)
	var rig: Node = v.get("rig")
	assert_object(rig).is_not_null()
	var live: Live3DHeroData = v.get(&"live")
	var hold := live.wide_hold
	var counts := []
	for secs: float in [hold, 3600.0]:
		live.wide_hold = secs
		FrameLogTally.reset()
		for hit in 4:
			v.call(&"pose_body", Vector2.ZERO, Vector2.ZERO, 0.0, 0.5, 1.0)
			v._update_sprite(0.016)
			v.call(&"pose_body", Vector2.ZERO, Vector2.ZERO, 0.0, 0.0, 0.0)
			for i in 10:
				v._update_sprite(1.0)
		counts.append(FrameLogTally.view_n)
	live.wide_hold = hold
	assert_array(counts).is_equal([8, 1])
	assert_int(FrameLogTally.ago_ms(FrameLogTally.view_at_us)).is_greater_equal(0)
	FrameLogTally.reset()
	assert_int(FrameLogTally.view_n).is_equal(0)


## 물리 틱이 끝나 다음 일이 시작될 때까지가 엔진 몫으로 쌓이고, 틀 끝에 비운다.
func test_log_splits_the_physics_engine_share() -> void:
	var x := FrameLogExtra.new(null)
	x.server(false)
	assert_int(x.srv_us).is_equal(0)  # 시작이 없으면 세지 않는다
	x.server(true)
	OS.delay_usec(2000)
	x.server(false)
	var one := x.srv_us
	assert_int(one).is_greater_equal(2000)
	OS.delay_usec(2000)
	x.server(false)
	assert_int(x.srv_us).is_equal(one)
	x.reset()
	assert_int(x.srv_us).is_equal(0)
