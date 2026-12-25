extends GdUnitTestSuite
## 필살 마지막 타의 새 모양 (PilsalShape, 12-23): 어디 서 있어도 내닫기 한 번이면 살 곳이 있다 · 걸어서는 못 나간다 ·
## 예고 그림과 판정이 같은 셈 · 대장 자료. 전장·구역은 모두 훑는다.

const LOCK := 0.8  # 굳은 뒤 치기까지
const REACT := 0.35
## 내닫기 하나로만 가는 거리 (끝 미끄러짐 포함, 그 뒤 안 걸음 — giant-check가 셈, 12-23).
const DASH_ONLY := {"gwanggaeto": 233.0, "sejong": 263.0, "shin_saimdang": 287.0, "yi_sun_sin": 311.0}
const FRAMES := {
	"res://data/combat/frame_gyeongbok.tres": PilsalRange.Kind.HALF,  # 갈다합 눈사태
	"res://data/combat/boss_frame_kurushima.tres": PilsalRange.Kind.HALF,  # 구루시마 물결
	"res://data/combat/boss_frame_chochungdo2_mantis.tres": PilsalRange.Kind.CROSS,  # 죽림공 엇갈린 낫
	"res://data/combat/boss_frame_galohan.tres": PilsalRange.Kind.LANE,  # 갈로한 말 떼
	"res://data/combat/boss_frame_cc_frog.tres": PilsalRange.Kind.POCKET,  # 오이당 곁
	"res://data/combat/boss_frame_soda.tres": PilsalRange.Kind.FAN,  # 소다 등 뒤
	"res://data/combat/boss_frame_murongxi.tres": PilsalRange.Kind.PAIR,  # 모용희 잔잔한 골목 둘
	"res://data/combat/boss_frame_limanju.tres": PilsalRange.Kind.RAYS,  # 이만주 얼음 금 셋
	"res://data/combat/frame_silla.tres": PilsalRange.Kind.TWICE,  # 오시와케 두 번 오는 화살 비
	"res://data/combat/boss_frame_mukpodo_squirrel.tres": PilsalRange.Kind.FOLD,  # 묵포공 화폭 접기
}
const BARE := ["murongxi", "limanju", "frame_silla", "mukpodo"]  # 치는 그림은 새 도구가 나오면 (메인 12-23)
## 모양마다 빗나가도 되는 각 (내닫기만 · 이어 걸으면): 나갈 틈의 넓이가 다르다.
const CROOKED := {
	PilsalRange.Kind.HALF: Vector2(30, 30), PilsalRange.Kind.LANE: Vector2(30, 30), PilsalRange.Kind.CROSS: Vector2(8, 20),
	PilsalRange.Kind.POCKET: Vector2(20, 18), PilsalRange.Kind.FAN: Vector2(25, 40),
	PilsalRange.Kind.PAIR: Vector2(24, 19), PilsalRange.Kind.RAYS: Vector2(15, 25), PilsalRange.Kind.TWICE: Vector2(30, 30), PilsalRange.Kind.FOLD: Vector2(20, 16),
}


func _heroes() -> Array[Resource]:
	var out: Array[Resource] = []
	for h: String in ["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"]:
		out.append(load("res://data/heroes/%s.tres" % h))
	return out


func _walk(hd: Resource) -> float:
	return float(hd.move_speed) * (LOCK - REACT)


func _dash(hd: Resource) -> float:
	return float(hd.dash_distance) + float(hd.move_speed) * (LOCK - REACT - float(hd.dash_duration))


func test_walking_is_not_enough_but_one_dash_is() -> void:
	for path: String in FRAMES:
		var f := load(path) as BossFrameData
		assert_int(f.pilsal_range_kind).override_failure_message(path).is_equal(FRAMES[path])
		assert_float(f.pilsal_range_lock).is_equal(LOCK)
		var need := PilsalShape.outs(f.pilsal_range_kind, Vector2.UP, f.pilsal_range_exit)[0].length()
		for hd in _heroes():
			assert_float(_walk(hd)).override_failure_message("%s %s 걸어서 나감" % [path, hd.id]).is_less(need)
			assert_float(DASH_ONLY[String(hd.id)]).override_failure_message("%s %s 내닫기만으로 못 나감" % [path, hd.id]).is_greater(need + 30.0)
			assert_float(_dash(hd)).override_failure_message("%s %s 내닫아도 못 나감" % [path, hd.id]).is_greater(need + 40.0)


## 빗나간 내닫기도 산다: 반쪽은 30도 (이어 걷지 않아도), 엇갈린 두 줄은 8도 (이어 걸으면 20도).
func test_a_crooked_dash_still_gets_out() -> void:
	for path: String in FRAMES:
		var f := load(path) as BossFrameData
		var deg: Vector2 = CROOKED[FRAMES[path]]
		for hd in _heroes():
			for o in PilsalShape.outs(f.pilsal_range_kind, Vector2.UP, f.pilsal_range_exit):
				for side: float in [-1.0, 1.0]:
					var only := o.normalized().rotated(deg_to_rad(side * deg.x)) * float(DASH_ONLY[String(hd.id)])
					var on := o.normalized().rotated(deg_to_rad(side * deg.y)) * _dash(hd)
					for end: Vector2 in [only, on]:
						assert_bool(PilsalRange.inside(f.pilsal_range_kind, Vector2.ZERO, Vector2.UP, f.pilsal_range_exit, end, f.pilsal_range_size)).override_failure_message("%s %s %s" % [path, hd.id, end]).is_false()


## 살 곳이 '저 너머'가 아니라 '자리'인 모양은 지나치지도 않는다: 내닫고 손을 안 떼도 (가장 멀리 가는 순신, 반응 0.25초) 그 안이다.
## (12-23 재기: 가로로 놓인 틈 220에서 순신·사임당이 지나쳐 36번에 16번 맞았다 → 틈을 내닫는 쪽으로 길게)
func test_a_held_dash_does_not_overshoot() -> void:
	for path: String in FRAMES:
		var f := load(path) as BossFrameData
		for hd in _heroes():
			var far := float(hd.dash_distance) + float(hd.move_speed) * (LOCK - 0.25 - float(hd.dash_duration)) + 15.0
			for o in PilsalShape.outs(f.pilsal_range_kind, Vector2.UP, f.pilsal_range_exit):
				assert_bool(PilsalRange.inside(f.pilsal_range_kind, Vector2.ZERO, Vector2.UP, f.pilsal_range_exit, o.normalized() * far, f.pilsal_range_size)).override_failure_message("%s %s %.0f" % [path, hd.id, far]).is_false()


## 살 곳 끝은 정말 위험한 곳의 끝이다: 바로 앞은 맞고 바로 뒤는 산다. 가운데는 늘 맞는다.
func test_outs_end_at_the_edge() -> void:
	var c := Vector2(300, -200)
	for kind: int in CROOKED:
		for deg in range(0, 360, 30):
			var d := Vector2.from_angle(deg_to_rad(deg))
			assert_bool(PilsalRange.inside(kind, c, d, 200.0, c, 80.0)).is_true()
			for o in PilsalShape.outs(kind, d, 200.0):
				assert_bool(PilsalRange.inside(kind, c, d, 200.0, c + o * 0.98, 80.0)).is_true()
				assert_bool(PilsalRange.inside(kind, c, d, 200.0, c + o * 1.02, 80.0)).is_false()


## 그림에 쓰는 짧은 다각형도 화면 안에서는 판정과 같다.
func test_drawn_shape_is_the_hit_shape() -> void:
	for kind: int in CROOKED:
		var d := Vector2.from_angle(0.7)
		var drawn := PilsalShape.zones(kind, Vector2.ZERO, d, 170.0, PilsalShape.VIEW, 90.0)
		for x in range(-600, 601, 50):
			for y in range(-600, 601, 50):
				var p := Vector2(x, y)
				var seen := drawn.any(func(z: PackedVector2Array) -> bool: return Geometry2D.is_point_in_polygon(p, z))
				assert_bool(seen).is_equal(PilsalRange.inside(kind, Vector2.ZERO, d, 170.0, p, 90.0))


## 치는 획의 먹도 위험한 곳 안에만 (살 곳에 획이 떨어지면 거짓말이 된다), 대장마다 획 자료가 있다.
func test_strokes_stay_in_the_danger() -> void:
	for path: String in FRAMES:
		var f := load(path) as BossFrameData
		if BARE.any(func(b: String) -> bool: return path.contains(b)):
			continue
		if f.pilsal_slide:  # 눈사태는 제 시험이 본다 (test_snow_slide)
			continue
		assert_object(f.pilsal_blow_stroke).override_failure_message(path).is_not_null()
		assert_object(f.pilsal_blow_stroke.body_tex).is_not_null()
		for deg in range(0, 360, 45):
			var d := Vector2.from_angle(deg_to_rad(deg))
			var all := PilsalShapeFx.strokes(f.pilsal_range_kind, Vector2.ZERO, d, f.pilsal_range_exit, f.pilsal_range_size)
			assert_int(all.size()).is_equal(2 if f.pilsal_range_kind == PilsalRange.Kind.CROSS else 1)  # 큰 획 하나 (낫만 둘)
			for st in all:
				var line := PilsalStroke.smooth(st["path"], 48)
				for i in range(1, 48):
					if f.pilsal_range_kind == PilsalRange.Kind.CROSS and i > 6 and i < 42:
						continue  # 엇갈리는 가운데: 한 줄의 폭이 다른 줄 위에 있다
					var n := (line[i + 1] - line[i - 1]).normalized().orthogonal()
					for side: float in [-1.0, 1.0]:
						var p := line[i] + n * side * float(st["w"]) * 0.5
						assert_bool(PilsalRange.inside(f.pilsal_range_kind, Vector2.ZERO, d, f.pilsal_range_exit, p, f.pilsal_range_size)).override_failure_message("%s %d도 %d %s" % [line[i], deg, i, p]).is_true()


## 놓인 쪽은 트여 있는 한 그대로 (예고가 뒤집히지 않게), 막히면 옮긴다. 반쪽은 대장에게서 먼 쪽을 먼저 비운다.
func test_side_is_steady_and_away_from_the_boss() -> void:
	var s := PilsalPushPlan.Space.new()
	var ud := PackedFloat32Array([-90, 90])
	var half := PilsalRange.Kind.HALF
	assert_vector(PilsalShape.place(PilsalRange.Kind.TWICE, Vector2.ZERO, Vector2(0, 100), ud, 200.0, Vector2.ZERO, s)["dir"]).is_equal_approx(Vector2.UP, Vector2.ONE * 0.001)
	var a := PilsalShape.place(half, Vector2.ZERO, Vector2(0, -100), ud, 280.0, Vector2.ZERO, s)
	assert_vector(a["dir"]).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.001)
	var b := PilsalShape.place(half, Vector2.ZERO, Vector2(0, 100), ud, 280.0, a["dir"], s)
	assert_vector(b["dir"]).is_equal_approx(Vector2.DOWN, Vector2.ONE * 0.001)
	s.area = PackedVector2Array([Vector2(-900, -900), Vector2(900, -900), Vector2(900, 200), Vector2(-900, 200)])
	var c := PilsalShape.place(half, Vector2.ZERO, Vector2(0, 100), ud, 280.0, a["dir"], s)
	assert_vector(c["dir"]).is_equal_approx(Vector2.UP, Vector2.ONE * 0.001)
	s.area = PackedVector2Array()
	var side := PilsalShape.place(half, Vector2.ZERO, Vector2(0, 100), ud, 280.0, Vector2.RIGHT, s)  # 막혀서 옆으로 갔던 것은 바라는 쪽이 트이면 돌아온다
	assert_float(absf((side["dir"] as Vector2).y)).is_greater(0.99)


## 밀려오던 눈사태는 범위가 걷히면 남지 않고, 친 뒤에는 이어받아 제 손으로 마른다. 평소 타격 그림은 그 타에만 거둔다.
func test_creeping_avalanche_never_outlives_its_range() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/sejong.tres")
	add_child(p)
	p.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/jurchen_chieftain.tres"), Vector2(0, -200))
	e.set_physics_process(false)
	var live := func() -> int:
		return sp.get_children().filter(func(n: Node) -> bool: return n is SnowSlide and not n.is_queued_for_deletion()).size()
	PilsalRange.start(e)
	PilsalRange.lock_now(e)
	assert_int(live.call()).is_equal(1)
	PilsalRange.clear(e)
	assert_int(live.call()).is_equal(0)
	PilsalRange.start(e)
	PilsalRange.lock_now(e)
	assert_bool(PilsalShapeFx.took(e)).is_false()
	PilsalBlowFx.play(e)
	PilsalRange.clear(e)
	assert_int(live.call()).is_equal(1)
	assert_bool(PilsalShapeFx.took(e)).is_true()
	e.attack.windup_serial += 1
	assert_bool(PilsalShapeFx.took(e)).is_false()


## 뛰어 앉는 대장: 굳는 순간 살 곳에 맞춰 서 있고, 오이당은 살 곳 한가운데, 소다는 꼭짓점과 영웅 사이. 그림 높이는 땅에서 시작해 땅에서 끝난다.
func test_hopping_bosses_land_with_the_lock() -> void:
	var now := [10.0]
	EnemyAttack.clock = func() -> float: return now[0]
	for id: String in ["cc_frog", "tsushima_pirate_chief"]:
		var p: Player = auto_free(Player.new())
		var h := Health.new()
		h.name = "Health"
		p.add_child(h)
		p.hero = load("res://data/heroes/sejong.tres")
		add_child(p)
		p.set_physics_process(false)
		var sp: EnemySpawner = auto_free(EnemySpawner.new())
		sp.enemy_scene = load("res://scenes/enemy.tscn")
		sp.target = p
		add_child(sp)
		sp.set_physics_process(false)
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id), Vector2(90, -120))
		e.set_physics_process(false)
		var f := BossFrame.of(e)
		PilsalRange.start(e)
		PilsalRange.lock_before(e, 1.8)
		var top := 0.0
		for i in 120:
			now[0] += 1.0 / 60.0
			PilsalRange.tick(e)
			top = maxf(top, EnemyLeap.lift(e))
			if e.has_meta(PilsalRange.LOCKED):
				break
		assert_bool(e.has_meta(PilsalRange.LOCKED)).is_true()
		assert_float(top).override_failure_message(id).is_greater(f.pilsal_hop_px * 0.8)
		assert_float(EnemyLeap.lift(e)).is_equal_approx(0.0, 0.01)
		var want := PilsalShape.stand(f.pilsal_range_kind, e.get_meta(PilsalRange.DIR), PilsalRange.exit_of(e), f.pilsal_range_size)
		assert_vector(e.global_position - p.global_position).override_failure_message(id).is_equal_approx(want, Vector2.ONE)
		assert_bool(PilsalRange.hits(e, p)).is_true()
		p.global_position = e.global_position if id == "cc_frog" else e.global_position + (e.get_meta(PilsalRange.DIR) as Vector2) * 160.0
		assert_bool(PilsalRange.hits(e, p)).override_failure_message(id).is_false()
		PilsalRange.clear(e)
		var at := e.global_position  # 늦은 타: 바로 굳어도 순간 이동하지 않고 0.3초에 뛰어가 선다
		p.global_position = at + Vector2(0, 500)
		PilsalRange.start(e)
		PilsalRange.lock_now(e)
		assert_float(e.global_position.distance_to(at)).override_failure_message(id).is_less(5.0)
		for i in 20:
			now[0] += 1.0 / 60.0
			PilsalRange.tick(e)
		assert_vector(e.global_position).override_failure_message(id).is_equal_approx(PilsalHop.goal(e, f), Vector2.ONE)
		assert_float(EnemyLeap.lift(e)).is_equal(0.0)
		PilsalRange.clear(e)
	EnemyAttack.clock = Callable()


## 두 번 떨어지는 필살: 굳고 0.35초 뒤 살 곳 쪽에 먼저 (거기 있으면 약하게 다침), 그 뒤로는 살고, 칠 때는 영웅 쪽 반이 맞는다.
func test_first_fall_then_that_side_is_safe() -> void:
	var now := [10.0]
	EnemyAttack.clock = func() -> float: return now[0]
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/gwanggaeto.tres")
	add_child(p)
	p.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/silla_relief_chief.tres"), Vector2(0, -150))
	e.set_physics_process(false)
	for early: bool in [false, true]:
		p.global_position = Vector2.ZERO
		p.health.current = p.health.max
		PilsalRange.start(e)
		PilsalRange.lock_now(e)
		var out := (e.get_meta(PilsalRange.OUTS) as PackedVector2Array)[0] * 1.3
		if early:
			p.global_position = out
		for i in 26:
			now[0] += 1.0 / 60.0
			PilsalRange.tick(e)
		assert_bool(e.has_meta(PilsalRange.FELL)).is_true()
		assert_bool(p.health.current < p.health.max).is_equal(early)
		assert_bool(PilsalRange.hits(e, p)).is_equal(not early)
		p.global_position = out
		var hp := p.health.current
		PilsalRange.tick(e)
		assert_int(p.health.current).is_equal(hp)
		assert_bool(PilsalRange.hits(e, p)).is_false()
		PilsalRange.clear(e)
		assert_bool(e.has_meta(PilsalRange.FELL)).is_false()
	EnemyAttack.clock = Callable()


## 말 떼는 저마다의 빠르기로 달리되 띠를 안 벗어나고, 겹쳐 뭉치지 않고, 1.2초 안에 다 지나간다.
func test_herd_keeps_its_lane_and_its_room() -> void:
	var h: PilsalHerd = auto_free(PilsalHerd.new())
	h.half = 174.0
	h.pace = 2150.0
	h.gather()
	var speeds := {}
	for i in 72:
		h.step(1.0 / 60.0)
		for a in h.at.size():
			assert_float(absf(h.at[a].y)).is_less_equal(174.0)
		if i == 20:
			for a in h.at.size():
				speeds[roundi(h.vel[a].x / 20.0)] = true
				for b in range(a + 1, h.at.size()):
					assert_float(h.at[a].distance_to(h.at[b])).override_failure_message("%d %d" % [a, b]).is_greater(30.0)
	assert_int(speeds.size()).is_greater_equal(3)
	for p in h.at:
		assert_float(p.x).is_greater(h.far)


## 모든 전장·구역의 바닥 칸과 모서리·바위 곁에서: 가장 느린 광개토가 내닫기 한 번으로 살 곳에 닿는다.
func test_a_way_out_from_everywhere() -> void:
	var reach := _dash(_heroes()[0])
	var bad := PackedStringArray()
	var n := 0
	var tight := 0
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null:
			continue
		var fields: Array = [["무대", st.walk_area, st.map_blockers]]
		for z in st.zones:
			fields.append([z.title, z.walk_area if z.walk_area.size() >= 3 else st.walk_area, st.map_blockers if z.background_path == "" else z.blockers])
		for field: Array in fields:
			var s := PilsalPushPlan.Space.new()
			s.area = field[1]
			s.body_r = 22.0
			for c: Vector3 in field[2]:
				s.rocks.append(c)
			if s.area.size() < 3:
				continue
			for p in _spots(s):
				for path: String in FRAMES:
					var fr := load(path) as BossFrameData
					var at := PilsalShape.place(fr.pilsal_range_kind, p, p + Vector2(0, -120), fr.pilsal_range_prefer, fr.pilsal_range_exit, Vector2.ZERO, s, fr.pilsal_range_size)
					n += 1
					if float(at["exit"]) < fr.pilsal_range_exit - 0.5:
						tight += 1
					var ok := false
					for o: Vector2 in at["outs"]:
						var end := p + o.normalized() * minf(PilsalShape.free_len(p, o.normalized(), reach, s), reach)
						ok = ok or not PilsalRange.inside(fr.pilsal_range_kind, p, at["dir"], at["exit"], end, fr.pilsal_range_size)
					if not ok:
						bad.append("%s %s %s %s" % [st.id, field[0], Vector2i(p), path.get_file()])
	print("[shape-out] %d자리, 좁아서 줄인 곳 %d, 못 나가는 곳 %d" % [n, tight, bad.size()])
	assert_int(n).is_greater(5000)
	assert_array(bad.slice(0, 20)).override_failure_message("못 나가는 곳 %d: %s" % [bad.size(), ", ".join(bad.slice(0, 20))]).is_empty()


## 바닥 칸 (230px, 레인이 짧게 — 110으로 93,714자리를 훑었을 때도 못 나가는 곳 0, 12-23) + 테두리 꼭짓점 안쪽 + 바위 둘레 네 쪽.
func _spots(s: PilsalPushPlan.Space) -> PackedVector2Array:
	var box := Rect2(s.area[0], Vector2.ZERO)
	var mid := Vector2.ZERO
	for v in s.area:
		box = box.expand(v)
		mid += v / s.area.size()
	var out := PackedVector2Array()
	var y := box.position.y
	while y < box.end.y:
		var x := box.position.x
		while x < box.end.x:
			out.append(Vector2(x, y))
			x += 230.0
		y += 230.0
	for v in s.area:
		out.append(WalkArea.clamp_point(s.area, v + (mid - v).normalized() * 3.0))
	for c in s.rocks:
		for i in 4:
			out.append(Vector2(c.x, c.y) + Vector2.from_angle(TAU * i / 4.0 + 0.4) * (c.z + s.body_r + 1.0))
	var good := PackedVector2Array()
	for p in out:
		if WalkArea.contains(s.area, p) and not Array(s.rocks).any(func(c: Vector3) -> bool: return p.distance_to(Vector2(c.x, c.y)) < c.z + s.body_r) \
				and range(24).any(func(i: int) -> bool: return PilsalShape.free_len(p, Vector2.from_angle(TAU * i / 24.0), 40.0, s) >= 40.0):
			good.append(p)  # 어느 쪽으로도 40px을 못 가는 틈 (한산 아래 끝 바위와 난간 사이 한 점)은 걸어 들어갈 수도 없다
	return good
