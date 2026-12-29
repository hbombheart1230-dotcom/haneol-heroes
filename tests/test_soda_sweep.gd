extends GdUnitTestSuite
## 소다 (12-23): 해적칼 쓸기에 초승달 그림·긁힌 자국 없음 (띠는 test_flow_ribbon), 불길 바닥 = 땅 위 낮은 불길 (갈색 원·고리 없음). 판정·피해·시간은 그대로.


func _fxset() -> EnemyFxSet:
	return load("res://data/vfx/enemy/tsushima_fx.tres") as EnemyFxSet


func test_sweep_has_no_picture() -> void:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.CONE
	d.radius = 310.0
	assert_object(EnemyAttackFx.pick(d, _fxset(), EnemyFxSet.Slot.STRIKE)).is_null()
	assert_bool(_fxset().element.mark_cone).is_false()


func test_floor_is_live_flames() -> void:
	var d := load("res://data/enemies/patch/soda_burning_deck.tres") as GroundPatchData
	assert_float(d.radius).is_equal(105.0)
	assert_float(d.hurt_frac).is_equal(0.015)
	assert_float(d.duration).is_equal(5.0)
	for e in FlowFlames.scatter(d.radius, d.flame.spots, 5.0):  # 짧은 불마다 판정 원 안 (바깥 것은 끝에 닿는지: test_zone_flaws_37)
		assert_float((e[0] as Vector2).length()).is_less_equal(d.radius + 0.1)
	for f in DirAccess.get_files_at("res://data/enemies/patch"):
		var o := load("res://data/enemies/patch/" + f.trim_suffix(".remap")) as GroundPatchData
		if o and o != d:
			assert_object(o.flame).override_failure_message(f).is_null()


func _sweeps() -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var boss := load("res://data/enemies/tsushima_pirate_chief.tres") as EnemyData
	var lists: Array = [boss.patterns, boss.boss_feel.extra_phase.patterns]
	for ph: BossPhaseData in boss.phases:
		lists.append(ph.patterns)
	lists.append((load("res://data/enemies/draw/soda_four_pool.tres")).skills)
	for l: Array in lists:
		for a: EnemyAttackData in l:
			while a:
				if a.live_anim == &"l_sweep" and not out.has(a):
					out.append(a)
				a = a.follow_up
	return out


## 33: 부채 대신 몸 앞을 가로지르는 띠. 앞에 서면 맞고, 옆으로 나가거나 발밑으로 파고들면 안 맞는다. 옛 부채(310)보다 멀리 닿지 않는다.
func test_sweep_is_a_band_with_two_ways_out() -> void:
	var all := _sweeps()
	assert_int(all.size()).is_greater_equal(4)
	for d in all:
		assert_bool(d.swept()).is_true()
		assert_int(d.pick_kind).is_equal(int(EnemyAttackData.Kind.CONE))
		var a := EnemyAttack.new(d, 0.0)
		a.aim_origin = Vector2.ZERO
		a.aim_dir = Vector2.DOWN
		assert_bool(a.contains(Vector2(0, d.band_ahead))).is_true()
		assert_bool(a.contains(Vector2(0, 90))).override_failure_message("발밑").is_false()
		assert_bool(a.contains(Vector2(d.length * 0.5 + 15.0, d.band_ahead))).is_false()
		assert_bool(a.contains(Vector2(0, 312))).is_false()


## 붙어 서면 늘 안 맞는 자리가 없다 (메인 12-27): 소다가 다가서는 거리 어디에 가만히 서 있어도 맞는다. 예고가 뜬 뒤 파고들면 안 맞는다.
func test_standing_close_is_not_a_safe_spot() -> void:
	var hero: Player = auto_free(Player.new())
	add_child(hero)
	for d in _sweeps():
		for far: float in [10.0, 30.0, 50.0, 74.0, 98.0, 116.0, 140.0, 200.0]:  # 몸이 영웅을 막지 않아 몸 안까지 걸어 들어올 수 있다
			var a := EnemyAttack.new(d, 0.0)
			hero.global_position = Vector2(500, 500) + Vector2.DOWN * far
			EnemyAttackPhase._aim(a, Vector2(500, 500), hero, d.windup, Vector2.ZERO)
			assert_bool(a.contains(hero.global_position)).override_failure_message("%s %.0f" % [d.move_name, far]).is_true()
			assert_float(a.walkup_px).is_between(-160.0, 0.0)
			if far > 90.0 and far < 120.0:
				assert_bool(a.contains(hero.global_position + Vector2.UP * 60.0)).is_false()


## 적장 사냥의 작은 몸 (GiantForm.scaled): 띠 자리·물러섬도 같이 줄어, 몸 앞부터 시작 거리 가까이까지 서 있으면 맞는다.
func test_a_smaller_body_still_hits_in_front() -> void:
	var hero: Player = auto_free(Player.new())
	add_child(hero)
	hero.set_physics_process(false)
	var k := 0.457
	for src in _sweeps():
		var d := GiantForm.scaled(src, k, 0.0)
		assert_float(d.band_ahead).is_equal_approx(src.band_ahead * k, 0.01)
		for far: float in [15.0, 40.0, 72.0, 85.0, 100.0]:
			var a := EnemyAttack.new(d, 0.0)
			hero.global_position = Vector2.DOWN * far
			EnemyAttackPhase._aim(a, Vector2.ZERO, hero, d.windup, Vector2.ZERO)
			assert_bool(a.contains(hero.global_position)).override_failure_message("%.0f" % far).is_true()


## 연속기 둘째 타: 내닫는 중에 예고가 떠도 물러설 거리를 내닫기 끝 자리로 다시 셈한다 (그대로 멈추면 맞는다). 몸은 칠 때 예고 자리에.
func test_reading_a_dash_in_takes_the_step_back_again() -> void:
	var hero: Player = auto_free(Player.new())
	add_child(hero)
	hero.set_physics_process(false)
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	hero.global_position = Vector2.DOWN * 240.0
	var b: Enemy = sp.spawn_at(load("res://data/enemies/tsushima_pirate_chief.tres"), Vector2.ZERO)
	b.set_physics_process(false)
	var d: EnemyAttackData = _sweeps().filter(func(x: EnemyAttackData) -> bool: return x.follow_up != null and x.follow_up.band_give > 0.0)[0].follow_up
	hero.request_dash(Vector2.UP)
	hero.velocity = Vector2.UP * 1300.0
	hero._dash_time_left = 0.1
	var a := b.attack
	a.state = EnemyAttack.State.WINDUP
	a.data = d
	a._chain_hit = true
	a._timer = d.windup
	EnemyAttackPhase._aim(a, b.global_position, hero, d.windup, Vector2.ZERO)
	assert_float(a.walkup_px).is_equal(0.0)
	BossFrameRead.aim(b)
	assert_float(a.walkup_px).is_less(-40.0)
	var end := BossFrameRead.dash_end(hero)
	assert_bool(a.contains(end)).is_true()
	assert_vector(b.global_position + EnemySteer.busy(b) * a._windup_total).is_equal_approx(a.aim_origin, Vector2.ONE)
	a.state = EnemyAttack.State.READY
	b.free()
	EnemyAttack.active_windups = 0
