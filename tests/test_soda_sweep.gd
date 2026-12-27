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
	for row in d.flame.rows:
		for p in FlowFlames.ends(d.radius, row, 5.0):
			assert_float(p.length()).is_equal_approx(d.radius, 0.1)  # 두 끝 = 판정 끝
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


## 불길의 휜 획: 띠 안에서만 지나가고 가운데가 띠의 바깥 끝에 닿는다. 칼이 가는 쪽으로 간다.
func test_flame_stays_inside_the_band() -> void:
	var flow := _fxset().element.sweep_flow
	assert_float(flow.bow + flow.thick).is_less_equal(1.0)
	for aim: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2(0.6, -0.8)]:
		var d := _sweeps()[0]
		var a := EnemyAttack.new(d, 0.0)
		a.aim_origin = Vector2(300, 200)
		a.aim_dir = aim
		var ax := d.long_axis(a.aim_origin, aim)
		var fx: FlowLineFx = auto_free(FlowLineFx.sweep(self, flow, ax[0], ax[1], float(ax[2]), aim))
		var mid := a.aim_origin
		for i in 21:
			for v: float in [0.0, 1.0]:
				var p := fx.position + fx.at(i / 20.0, v).rotated(fx.rotation)
				var c := a.aim_origin + aim * d.band_ahead
				assert_bool(a.contains(c + (p - c) * 0.995)).override_failure_message("%s %d %.0f" % [aim, i, v]).is_true()
				if i == 10 and v == 1.0:
					mid = p
		assert_bool(a.contains(mid + aim * 4.0)).is_false()
