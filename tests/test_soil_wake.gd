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
