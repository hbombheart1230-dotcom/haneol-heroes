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
	_run(f, 0.13)
	assert_float(f._angle[0][8]).is_greater(0.9)
	assert_float(f._angle[1][8]).is_greater(0.8)  # 맞부딪침
	assert_float(f._angle[0][8]).is_greater(f._angle[0][0] - 0.2)  # 영웅 곁(가운데)부터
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
