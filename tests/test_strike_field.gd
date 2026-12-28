extends GdUnitTestSuite
## 위험한 곳을 가득 채우는 필살 (33, StrikeField): 조각은 위험한 곳 안에만, 한가운데는 칠 때 정확히, 예열은 그 대장 판에서만.

const FRAMES := {"res://data/combat/frame_silla.tres": PilsalRange.Kind.TWICE, "res://data/combat/boss_frame_murongxi.tres": PilsalRange.Kind.PAIR,
	"res://data/combat/boss_frame_limanju.tres": PilsalRange.Kind.RAYS}


func _field(f: BossFrameData, dir: Vector2) -> StrikeField:
	var v: StrikeField = auto_free(f.pilsal_field.make())
	v.setup(f.pilsal_field, f.pilsal_range_kind, Vector2(30, -20), dir, f.pilsal_range_exit, f.pilsal_range_size, 0.8,
		f.pilsal_range_first if f.pilsal_range_kind == PilsalRange.Kind.TWICE else StrikeField.FAR)
	add_child(v)
	v.set_process(false)
	return v


func test_every_boss_has_its_field() -> void:
	for path: String in FRAMES:
		var f := load(path) as BossFrameData
		assert_int(f.pilsal_range_kind).is_equal(FRAMES[path])
		assert_object(f.pilsal_field).override_failure_message(path).is_not_null()
		assert_object(f.pilsal_field.palette).is_not_null()
		assert_object(f.pilsal_field.shader()).is_not_null()
		assert_bool(PilsalShapeFx.moves(f)).is_true()


## 칠 때 닿는 조각은 모두 맞는 곳에, 먼저 닿는 조각은 모두 살 곳에 (그림이 거짓말하지 않게).
func test_pieces_stay_where_they_hurt() -> void:
	for path: String in FRAMES:
		var f := load(path) as BossFrameData
		for deg in range(0, 360, 45):
			var v := _field(f, Vector2.from_angle(deg_to_rad(deg)))
			assert_int(v._rows.size()).is_between(40, 260)
			for r in v._rows:
				var at := r["at"] as Vector2
				var late := not (v is ArrowRain) or (r["col"] as Color).r > 0.5  # 먼저 떨어지는 것은 화살 비에만
				assert_bool(PilsalRange.inside(v.kind, v.center, v.dir, v.exit, at, v.size)).override_failure_message("%s %d도 %s" % [path, deg, at]).is_equal(late)


## 꽂힌 화살대는 살 곳 쪽으로 기울어도 줄을 넘지 않는다. 큰 화살은 하나, 영웅 가까이에.
func test_shafts_do_not_cross_the_line() -> void:
	var f := load("res://data/combat/frame_silla.tres") as BossFrameData
	var a := f.pilsal_field as ArrowRainData
	for dir: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2.LEFT, Vector2.RIGHT]:
		var v := _field(f, dir) as ArrowRain
		var leads := 0
		for r in v._rows:
			var px := float(r["size"])
			if (r["col"] as Color).r < 0.5 or px <= 0.0:
				continue
			var top := (r["at"] as Vector2) - v.way.rotated(r["lean"]) * px * ArrowRain.STUCK
			assert_float((top - v.center).dot(v.dir)).is_less(v.exit)
			if px >= a.lead_px:
				leads += 1
				assert_float(r["delay"]).is_equal(0.0)
		assert_int(leads).is_equal(1)


## 날아오는 화살도 살 곳 위로는 안 지난다 (살 곳이 위일 때): 보이는 길 끝까지 맞는 곳.
func test_late_arrows_do_not_fly_over_the_safe_half() -> void:
	var v := _field(load("res://data/combat/frame_silla.tres"), Vector2.UP) as ArrowRain
	var short := 0
	for r in v._rows:
		var c := (r["col"] as Color).r
		if c < 0.5 or float(r["size"]) <= 0.0:
			continue
		var far := (c - 0.55) / 0.45 * ArrowRain.CLIP
		short += int(far < ArrowRain.CLIP - 1.0)
		assert_float(((r["at"] as Vector2) - v.way.rotated(r["lean"]) * far - v.center).dot(v.dir)).is_less(v.exit + 1.0)
	assert_int(short).is_greater(5)


## 눈마루는 일어서서 말리는 내내, 얼음 창은 튀어 오른 끝까지 살 곳을 안 건드린다.
func test_whole_motion_stays_in_the_danger() -> void:
	for deg: float in [-75.0, -105.0, 0.0, 60.0, 140.0]:
		for i in 4:
			var v := _field(load("res://data/combat/boss_frame_murongxi.tres"), Vector2.from_angle(deg_to_rad(deg))) as SnowWall
			for r in v._rows:
				for q in SnowWall.HULL:
					for go: float in [-1.0, 0.0, 0.7]:  # 밀려와서 지나갈 때까지
						var p := (r["at"] as Vector2) + Vector2(q.x * signf(r["lean"]), q.y) * float(r["size"]) + Vector2(signf(r["lean"]) * (r["col"] as Color).r * 100.0 * go, 0.0)
						assert_bool(PilsalRange.inside(v.kind, v.center, v.dir, v.exit, p, v.size)).override_failure_message("%s도 %s" % [deg, p]).is_true()
			var top := v._rows.map(func(r: Dictionary) -> float: return r["size"]).max() as float
			if deg < 0.0:
				assert_float(top).is_greater(170.0)  # 주연은 남는다
	for deg: float in [90.0, 0.0, 30.0]:
		var v := _field(load("res://data/combat/boss_frame_limanju.tres"), Vector2.from_angle(deg_to_rad(deg)))
		for r in v._rows:
			var p := (r["at"] as Vector2) + Vector2(sin(r["lean"]), -cos(r["lean"])) * float(r["size"]) * 1.16
			assert_bool(PilsalRange.inside(v.kind, v.center, v.dir, v.exit, p, v.size)).is_true()


## 시뮬에는 없고, 게임에서는 친 뒤 제 손으로 사라지며 접히면 바로 걷힌다. 넓은 화면은 더 넓게 채운다.
func test_life_of_a_field() -> void:
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	p.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var e := sp.spawn_at(load("res://data/enemies/silla_relief_chief.tres"), Vector2(0, -150))
	e.set_physics_process(false)
	var look := (load("res://data/combat/frame_silla.tres") as BossFrameData).pilsal_field
	e.set_meta(PilsalRange.CENTER, Vector2.ZERO)
	e.set_meta(PilsalRange.DIR, Vector2.DOWN)
	GameTime.clock = func() -> float: return 1.0
	assert_object(StrikeField.start(e, look, 0.8)).is_null()
	GameTime.clock = Callable()
	var v := StrikeField.start(e, look, 0.8)
	assert_object(v).is_not_null()
	v.set_process(false)
	v.strike()
	v._process(0.1)
	assert_bool(v.is_queued_for_deletion()).is_false()
	v._process(2.0)
	assert_bool(v.is_queued_for_deletion()).is_true()
	var w := StrikeField.start(e, look, 0.8)
	w.set_process(false)
	e.remove_meta(PilsalRange.CENTER)
	w._process(0.016)
	assert_bool(w.is_queued_for_deletion()).is_true()
	var wide: StrikeField = auto_free(look.make())
	wide.area = Rect2(-640, -720, 1280, 1440)
	wide.setup(look, PilsalRange.Kind.TWICE, Vector2.ZERO, Vector2.DOWN, 200.0, 0.0, 0.8, 0.35)
	assert_int(wide._rows.size()).is_greater(v._rows.size())


## 때: 치기 전엔 남은 초, 친 뒤엔 음수. 먼저 치는 쪽은 떨어졌다는 표가 붙어야 닿는다.
func test_time_left_follows_the_blow() -> void:
	var v := _field(load("res://data/combat/frame_silla.tres"), Vector2.DOWN)
	v._t = 0.3
	assert_vector(v.due()).is_equal_approx(Vector2(0.05, 0.5), Vector2.ONE * 0.001)
	v._t = 0.4
	assert_float(v.due().x).is_greater(0.0)
	v._fell_at = 0.36
	assert_float(v.due().x).is_equal_approx(-0.04, 0.001)
	v.strike()
	assert_float(v.due().y).is_equal_approx(0.0, 0.001)
	v._after = 0.2
	assert_float(v.due().y).is_equal_approx(-0.2, 0.001)


func test_warmed_only_where_used() -> void:
	for path: String in FRAMES:
		var sh := (load(path) as BossFrameData).pilsal_field.shader()
		assert_array(FxWarmup.collect([load(path)])["flow"]).contains([sh])
		var host: Node2D = auto_free(Node2D.new())
		add_child(host)
		assert_bool(StrikeField.warm_shader(host, sh)).is_true()
		assert_int(host.get_child_count()).is_equal(1)
	assert_array(FxWarmup.collect([load("res://data/combat/frame_gyeongbok.tres")])["flow"]).not_contains([ArrowRain.SHADER])
