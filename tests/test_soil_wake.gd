extends GdUnitTestSuite
## 끌려가며 헤집힌 땅 (SoilWake, 갈로한 광폭 33): 간 만큼 고랑과 먼지가 놓이고, 칸은 돌려 쓰고, 놓은 뒤 마르면 사라진다.

const GALO := "res://data/enemies/boss_general.tres"


func _make() -> SoilWake:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var d := (load(GALO) as EnemyData).boss_feel.frenzy_skill.attack.debuff
	var w := SoilWake.make(host, d.palette)
	w.set_process(false)
	return w


func _pull(w: SoilWake, ticks: int) -> void:
	for i in ticks:
		w._process(1.0 / 60.0)
		w.drag(Vector2(i * 6.0, 0), Vector2(360, 0))


func test_the_ground_follows_the_hero() -> void:
	var w := _make()
	_pull(w, 60)
	assert_int(w._path.size()).is_between(20, 28)
	assert_int(w._next).is_between(5, 20)
	var was := w._next
	w.drag(Vector2(900, 0), Vector2(20, 0))  # 거의 서 있으면 안 파인다
	assert_int(w._next).is_equal(was)


## 오래 끌려도 칸과 점이 안 넘친다. 먼지 띠의 너비는 길이를 따라 고르지 않다.
func test_long_pulls_stay_in_bounds_and_never_look_even() -> void:
	var w := _make()
	_pull(w, 600)
	assert_int(w._path.size()).is_less_equal(SoilWake.POINTS)
	assert_int(w._many.instance_count).is_equal(SoilWake.CELLS)
	var wide: Array[float] = []
	for i in 30:
		wide.append(SoilWake.spread(0.5, 200.0 + i * 13.0, w._phase))
	assert_float(wide.max() - wide.min()).is_greater(SoilWake.SPREAD * 0.2)
	assert_float(wide.min()).is_greater(SoilWake.SPREAD * 0.4)


func test_it_dries_and_goes_after_the_rope_is_let_go() -> void:
	var w := _make()
	_pull(w, 30)
	w.done()
	for i in roundi((SoilWake.HOLD + SoilWake.DRY) * 60.0) + 2:
		w._process(1.0 / 60.0)
	assert_bool(w.is_queued_for_deletion()).is_true()


## 세로로 끌리면 먼지가 옆으로, 가로로 끌리면 뒤로 굴러 나간다.
func test_dust_rolls_sideways_when_pulled_up() -> void:
	for side: float in [-1.0, 1.0]:
		assert_float(absf(SoilWake.splay(Vector2.UP, side).x)).is_greater(0.9)
		assert_float(SoilWake.splay(Vector2.RIGHT, side).x).is_greater(0.99)
	assert_float(SoilWake.splay(Vector2.UP, 1.0).x * SoilWake.splay(Vector2.UP, -1.0).x).is_less(0.0)


## 내닫는 몸을 스스로 따라가다 멈추면 마른다. 빠르게 가도 자국이 잇따른다 (갈다합 왕복 돌진).
func test_it_follows_a_charging_body_and_then_dries() -> void:
	var w := _make()
	var body: Node2D = auto_free(Node2D.new())
	add_child(body)
	w.follow(body, Vector2.RIGHT, 0.28, 50.0, 1.2)
	for i in 17:
		body.global_position.x += 27.0
		w._process(1.0 / 60.0)
	assert_float(w._done).is_greater_equal(0.0)
	assert_int(w._path.size()).is_greater(12)
	assert_int(w._next).is_between(14, 30)


## 가다가 멎으면 끝에서 늦은 눈발을 터뜨리지 않고, 몸이 사라지면 그 자리에서 마른다.
func test_a_broken_charge_ends_quietly() -> void:
	var w := _make()
	var body: Node2D = auto_free(Node2D.new())
	add_child(body)
	w.follow(body, Vector2.RIGHT, 0.4, 50.0, 1.2)
	for i in 8:
		body.global_position.x += 27.0
		w._process(1.0 / 60.0)
	var thrown := w._next
	for i in 20:
		w._process(1.0 / 60.0)
	assert_float(w._done).is_greater_equal(0.0)
	assert_int(w._next).is_equal(thrown)
	var lost := _make()
	var gone := Node2D.new()
	add_child(gone)
	lost.follow(gone, Vector2.RIGHT, 0.4, 50.0, 1.2)
	gone.global_position.x += 27.0
	lost._process(1.0 / 60.0)
	assert_float(lost._done).is_less(0.0)
	gone.free()
	lost._process(1.0 / 60.0)
	assert_float(lost._done).is_greater_equal(0.0)


func test_galdahap_ploughs_the_snow() -> void:
	var s := load("res://data/enemies/frenzy_skill/galdahap.tres") as BossFrenzySkillData
	assert_object(s.plough).is_not_null()
	assert_object(s.stroke_for(EnemyAttackData.Kind.CHARGE)).is_not_null()


## 진짜 길: 갈다합의 광폭 돌진을 치는 순간 눈 자국 하나가 놓여 몸을 따라간다.
func test_the_real_charge_lays_the_snow() -> void:
	var was := Feedback.instance
	var world: Node2D = auto_free(Node2D.new())
	add_child(world)
	var fb := Feedback.new()
	fb.fx = FxLayer.new()
	world.add_child(fb.fx)
	world.add_child(fb)
	var sp := EnemySpawner.new()
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.horde_enabled = false
	var p := Player.new()
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	world.add_child(p)
	p.set_physics_process(false)
	p.global_position = Vector2(0, 200)
	sp.target = p
	world.add_child(sp)
	sp.set_physics_process(false)
	var d := load("res://data/enemies/jurchen_chieftain.tres") as EnemyData
	var e := sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	var a := d.boss_feel.frenzy_skill.attack.duplicate() as EnemyAttackData
	a.set_meta(BossFrenzySkill.MARK, 0)
	e.attack.data = a
	e.attack.aim_dir = Vector2.DOWN
	assert_bool(BossFrenzySkillFx.strike(e)).is_true()
	var laid := world.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is SnowWake)
	assert_int(laid.size()).is_equal(1)
	assert_object((laid[0] as SnowWake)._body).is_same(e)
	assert_float((laid[0] as SnowWake)._wide).is_equal_approx(a.width * 0.5, 0.001)
	Feedback.instance = was


## 눈은 흙과 다른 셰이더·다른 움직임: 옆으로 꺾지 않고, 솟지 않고, 더 오래 남는다.
func test_snow_is_not_recoloured_soil() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var s := SnowWake.lay(host, FlowPaletteData.new())
	assert_object((s.material as ShaderMaterial).shader).is_not_same(SoilWake.SHADER)
	assert_float(s._rise).is_less(0.2)
	assert_float(s._hold + s._dry).is_greater(SoilWake.HOLD + SoilWake.DRY)
	SnowWake.warm(host)
	assert_int((host.get_child(0) as SnowWake)._path.size()).is_greater(1)


func test_no_palette_or_sim_means_no_picture() -> void:
	assert_object(SoilWake.make(self, null)).is_null()
	var was := GameTime.clock
	GameTime.clock = func() -> float: return 0.0
	var made := SoilWake.make(self, FlowPaletteData.new())
	GameTime.clock = was
	assert_object(made).is_null()


## 예열은 띠까지 그린다 (고랑 점이 있어야 그 길이 돈다).
func test_the_warm_up_has_a_track_to_draw() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	SoilWake.warm(host)
	assert_int((host.get_child(0) as SoilWake)._path.size()).is_greater(1)


## 치는 힘 (12-28): 몸이 가는 동안과 직후에는 꽉 찬 획 (길 전체), 그 뒤 가라앉아 눈길. 흙은 처음부터 가라앉은 채.
func test_the_snow_stays_a_full_stroke_until_just_after_the_charge() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var s := SnowWake.lay(host, FlowPaletteData.new())
	assert_float(s.fresh()).is_equal(1.0)
	s._t = 1.0
	assert_float(s.fresh()).is_equal(1.0)
	s.done()
	s._t = 1.15
	assert_float(s.fresh()).is_equal_approx(1.0, 0.001)
	s._t = 1.35
	assert_float(s.fresh()).is_between(0.2, 0.8)
	s._t = 1.6
	assert_float(s.fresh()).is_equal(0.0)
	assert_float(SoilWake.make(host, FlowPaletteData.new()).fresh()).is_equal(0.0)


## 되돌아 달린 새 획은 가라앉은 옛 길 위에, 몸보다는 아래에.
func test_a_new_track_lies_over_the_old_one() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var foe := Node2D.new()
	host.add_child(foe)
	var old := SnowWake.lay(host, FlowPaletteData.new())
	var new := SnowWake.lay(host, FlowPaletteData.new())
	assert_int(old.get_index()).is_less(new.get_index())
	assert_int(new.get_index()).is_less(foe.get_index())
