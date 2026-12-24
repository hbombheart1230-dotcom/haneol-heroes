extends GdUnitTestSuite
## 묵포공 '그림 폭 접기'의 진짜 종이 (12-23, FoldPaper): 그림일 뿐 판정·예고는 그대로이고, 종이는 늘 멀쩡한 값으로 펼쳐지고 접힌다.

const SQUIRREL := preload("res://data/enemies/mukpodo_squirrel.tres")


func _paper() -> FoldPaper:
	var f: FoldPaper = auto_free(FoldPaper.new())
	f.dir = Vector2.RIGHT
	f.across = Vector2.DOWN
	f._u = 1.0
	for side in 2:
		f._angle[side].resize(FoldPaper.STATIONS)
		f._spin[side].resize(FoldPaper.STATIONS)
		f._bend[side].resize(FoldPaper.STATIONS)
		f._grid[side].resize(FoldPaper.STATIONS * (FoldPaper.CROSS + 1))
	return f


func _run(f: FoldPaper, secs: float) -> void:
	for i in int(secs * 120.0):
		f._t += 1.0 / 120.0
		f._spring(1.0 / 120.0)
	f._shape()


func test_the_skill_keeps_its_band_and_uses_the_paper() -> void:
	var fold: EnemyAttackData = SQUIRREL.patterns.filter(func(a: EnemyAttackData) -> bool: return a.marks != null and a.marks.pull_to_line > 0.0)[0]
	assert_bool(fold.marks.fold_paper).is_true()
	assert_float(fold.windup).is_equal_approx(0.9, 0.001)
	assert_float(fold.marks.band_width).is_equal(220.0)
	assert_float(fold.marks.band_length).is_equal(1500.0)


func test_flat_paper_covers_the_band() -> void:
	var f := _paper()
	_run(f, 0.3)
	assert_float(f.on(0, 0.5, 1.0).y).is_between(-125.0, -95.0)  # 두 쪽이 접힌 선에서 띠 반폭까지
	assert_float(f.on(1, 0.5, 1.0).y).is_between(75.0, 112.0)
	assert_float(f.on(0, 0.0, 0.0).x).is_equal_approx(-750.0, 0.1)
	assert_float(f.on(0, 1.0, 0.0).x).is_equal_approx(750.0, 0.1)


func test_folding_stands_both_pages_then_shows_the_hero() -> void:
	var f := _paper()
	f.phase = FoldPaper.Phase.FOLD
	for side in 2:
		f._angle[side].fill(f.d.clap_angle)  # 치는 틀 (fold())
	_run(f, 0.05)
	assert_float(f._angle[0][8]).is_greater(1.0)
	assert_float(f._angle[1][8]).is_greater(0.9)  # 맞부딪침
	_run(f, 0.09)
	assert_float(f._angle[1][8]).is_less(f._angle[1][0])  # 앞쪽은 영웅 곁(가운데)부터 눕는다
	_run(f, 0.32)
	assert_float(f._angle[1][8]).is_less(0.9)  # 앞쪽은 다시 눕는다
	for side in 2:
		for p in f._grid[side]:
			assert_bool(p.is_finite()).is_true()


func test_no_paper_in_simulation() -> void:
	var was := GameTime.clock
	GameTime.clock = func() -> float: return 1.0
	assert_object(FoldPaper.attach(auto_free(BossMark.new()))).is_null()
	GameTime.clock = was


## 30: 치기 직전 팽팽해지고, 치는 바로 그 틀에 두 쪽이 다 맞닿아 있다 (판정이 읽는 값은 안 바뀐다). 먹 터짐은 하나뿐이고 스스로 없어진다.
func test_pages_meet_on_the_strike_frame() -> void:
	var f := _paper()
	f.mark = auto_free(BossMark.new())
	f.mark.source = auto_free(Enemy.new())
	f.mark.source.attack = EnemyAttack.new(SQUIRREL.patterns[1])
	f.mark.source.attack.state = EnemyAttack.State.WINDUP
	f._wind = 0.9
	add_child(f)
	f.set_process(false)
	for left: float in [0.5, 0.2, 0.12]:
		f.mark.source.attack._timer = left
		f._process(1.0 / 60.0)
		assert_float(f._angle[0][8]).is_less(0.4)  # 아직 누워 있다
	f.mark.source.attack._timer = 0.002
	f._process(1.0 / 60.0)
	assert_float(f.mark.source.attack._timer).is_equal_approx(0.002, 0.0001)
	for side in 2:
		assert_float(f._angle[side][0]).is_greater(1.2)
		assert_float(f._angle[side][8]).is_greater(1.2)
	f.fold()
	assert_float(f._angle[0][8]).is_equal_approx(f.d.clap_angle, 0.001)
	var bursts := f.find_children("*", "PaperBurst", true, false)
	assert_int(bursts.size()).is_equal(1)
	bursts[0]._process(1.0)
	assert_bool(bursts[0].is_queued_for_deletion()).is_true()


func test_paper_shaders_are_warmed() -> void:
	assert_array(FxWarmup.collect([SQUIRREL])["flow"]).contains([FoldPaper.SHADER, PaperBurst.SHADER, PaperPicture.SHADER])


## 종이에 비치는 바닥: 띠 자리의 것만, 누웠을 때 제자리에 그대로 겹친다.
func test_floor_lands_on_the_paper_where_it_stands() -> void:
	var pic := PaperPicture.new(Vector2(100, 50), Vector2.RIGHT, Vector2.DOWN, 1000.0, 110.0)
	for at: Vector2 in [Vector2(100, 50), Vector2(-300, 120), Vector2(420, -40)]:
		var q := pic.spot(at)
		assert_vector(pic.ground(int(q.x), q.y, q.z)).is_equal_approx(at, Vector2(0.01, 0.01))
	assert_float(pic.overlap(Rect2(0, 0, 80, 80))).is_equal_approx(6400.0, 1.0)
	assert_float(pic.overlap(Rect2(0, 400, 80, 80))).is_equal(0.0)


## 먹 줄기는 맞는 띠(반폭)를 넘지 않는다: 안전한 자리에 그림이 닿으면 맞은 것으로 보인다. 방울만 조금 더 튄다.
func test_ink_stays_in_the_band() -> void:
	assert_float(PaperBurst.REACH).is_between(110.0 * 0.9, 110.0 * 1.05)
	assert_float(PaperBurst.HALF).is_less(110.0 * 1.7)
	assert_str(FileAccess.get_file_as_string("res://shaders/paper_burst.gdshader")).contains("float reach = reach_px * power * (0.30 + 0.70 * big * sqrt(big));")
