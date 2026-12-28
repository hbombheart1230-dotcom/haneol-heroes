extends PilsalWindowRig
## 소다 기꺾 당위성 (사용자 12-23): 화약통이 터지면 불이 0.5초 넘게 바닥을 달려 소다에게 닿은 뒤에 기꺾. 판정·보상은 그대로.
## 12-28: 몸 둘레를 돌던 통은 뺐다 — 불은 소다 몸에서 터진다.


## 도화선 폭발·도는 통은 소다 광폭에서 빠졌다 (광폭 새 기술, 12-23): 통과 도화선이 같이 도는 코드는 시험 자료로 본다.
func _fuse(b: Enemy) -> FuseBlast:
	var f := BossFrame.of(b)
	var old := FuseBlast.of(b)
	if old:
		b.remove_meta(FuseBlast.META)
		old.free()
	f.frenzy_fuse = load("res://tests/data/soda_fuse.tres")
	return FuseBlast.start(b)


func after_test() -> void:
	(load("res://data/combat/boss_frame_soda.tres") as BossFrameData).frenzy_fuse = null  # 소다 제 자료에는 없다 (12-28)
	super.after_test()


func _soda() -> Enemy:
	var b := _open(load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData)
	assert_bool(_waiting(b)).is_true()
	return b


func test_fire_runs_before_he_breaks() -> void:
	var b := _soda()
	var d := BossPilsalAnswer.data_of(b)
	assert_float(d.fire_run_time).is_greater_equal(0.5)
	var keg: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	keg.health.current = 0
	keg.health.died.emit(keg)
	_step(b, 2)
	assert_bool(b.has_meta(PilsalFireRun.AT)).is_true()
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()  # 불이 달리는 중
	_step(b, roundi((d.fire_run_time - 0.1) / DT))
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_false()
	_step(b, 12)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_bool(b.has_meta(PilsalFireRun.AT)).is_false()
	assert_int(int(b.get_meta(BossPilsalAnswer.OK, 0))).is_equal(1)
	assert_object(FuseBlast.of(b)).is_null()  # 도는 통 없이도 기꺾 (12-28)
	_drop()


## 창 끝에 터뜨려도 불이 닿을 때까지 기다려 준다.
func test_blowing_it_at_the_last_moment_still_counts() -> void:
	var b := _soda()
	while now < float(b.get_meta(BossPilsalAnswer.UNTIL)) - 0.1:
		_step(b)
	var keg: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	keg.health.current = 0
	keg.health.died.emit(keg)
	_step(b, 60)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_bool(b.has_meta(BossPilsalAnswer.MUST_HIT)).is_false()
	_drop()


## (시험 자료) 도화선 통이 있는 대장이면 — 그 통이 먼저 터진 것으로: 불이 닿을 때 피해 없이 다시 채우기로 넘어가고, 그 뒤 도화선이 돌아도 밀린 폭발이 나오지 않는다.
func test_the_carried_keg_starts_over() -> void:
	var b := _soda()
	var f := _fuse(b)
	f.set_physics_process(false)
	f.t = 5.5  # 붉은 예고 중이던 통
	var keg: Enemy = (b.get_meta(BossPilsalAnswer.TARGETS) as Array)[0]
	keg.health.current = 0
	keg.health.died.emit(keg)
	var hp := player.health.current
	for i in 70:
		_step(b)
		f._physics_process(DT)
	assert_bool(b.has_meta(BossFrame.GROGGY)).is_true()
	assert_bool(bool(f.state().lit)).is_false()
	assert_int(f.blasts).is_equal(0)
	assert_int(player.health.current).is_equal(hp)
	_drop()


## 다시 채우는 중에 화약통 필살이 열리면 새 통에 곧바로 불이 붙는다 (터질 통이 늘 있게).
func test_the_keg_is_there_when_the_finisher_opens() -> void:
	var b := _soda()
	var f := _fuse(b)
	f.t = f.data.first_burn + 0.4
	assert_bool(bool(f.state().lit)).is_false()
	FuseBlast.relight(b)
	assert_bool(bool(f.state().lit)).is_true()
	assert_float(float(f.state().left)).is_equal_approx(f.data.burn, 0.01)
	var was := f.t
	FuseBlast.relight(b)
	assert_float(f.t).is_equal(was)
	_drop()


func test_trail_starts_at_the_keg_and_ends_at_him() -> void:
	var pts := PilsalFireRun.trail(Vector2(0, 400), Vector2.ZERO)
	assert_vector(pts[0]).is_equal_approx(Vector2(0, 400), Vector2.ONE)
	assert_vector(pts[pts.size() - 1]).is_equal_approx(Vector2.ZERO, Vector2.ONE)
	assert_float(PilsalFireRun.reach(0.0, 0.6)).is_equal(0.0)
	assert_float(PilsalFireRun.reach(0.6, 0.6)).is_equal(1.0)
	assert_float(PilsalFireRun.reach(0.3, 0.6)).is_between(0.25, 0.5)


## 소다가 화면 밖이어도 통 터짐은 화면 안에서 보인다.
func test_the_blast_stays_on_screen() -> void:
	var view := Rect2(0, 0, 500, 800)
	assert_vector(PilsalFireRun.on_screen(Vector2(250, -400), view)).is_equal(Vector2(250, 0))
	assert_vector(PilsalFireRun.on_screen(Vector2(250, 300), view)).is_equal(Vector2(250, 300))
	assert_vector(PilsalFireRun.on_screen(Vector2(9, -9), Rect2())).is_equal(Vector2(9, -9))
