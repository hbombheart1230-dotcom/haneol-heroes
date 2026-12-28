extends GdUnitTestSuite
## 묵포공의 움직이는 것들 (12-23): 벌은 한 줄기로 예고 원 바깥만 돈다.

const SQUIRREL := preload("res://data/enemies/mukpodo_squirrel.tres")


func test_bees_circle_outside_the_tell() -> void:
	var b: BeeStream = auto_free(BeeStream.new())
	b.d = BeeStreamData.new()
	b.ring = 120.0 + b.d.clear
	b._vel = Vector2(b.d.speed, 0)
	b._path.append(Vector2.ZERO)
	for i in 90:
		b.lead(1.0 / 60.0)
		if i > 30:
			assert_float(b._head.length()).is_between(121.0, 230.0)
	assert_float(b.trail(200.0).distance_to(b._head)).is_less_equal(200.5)
	assert_float(b.trail(200.0).distance_to(b._head)).is_greater(60.0)  # 뒤처져 줄을 짓는다


func test_only_the_boss_uses_them() -> void:
	var el: BossElementSet = SQUIRREL.attack_fx.element
	assert_object(el.stream).is_not_null()
	assert_object((load("res://data/vfx/enemy/garden_fx.tres") as EnemyFxSet).element).is_null()  # 정예·중장은 빌려 쓴다: 예전대로


## 33 앞발 할퀴기 첫 타: 부채 대신 나란한 발톱 세 줄. 가만히 서면 가운데 줄에 맞고, 줄 사이 틈(영웅 몸보다 넓다)이나 옆으로 비키면 안 맞는다.
func test_claw_is_three_lines_with_safe_gaps() -> void:
	var d: EnemyAttackData = SQUIRREL.patterns[0]
	assert_str(d.move_name).is_equal("앞발 할퀴기")
	assert_bool(d.swept()).is_true()
	assert_int(d.pick_kind).is_equal(int(EnemyAttackData.Kind.CONE))
	assert_float(d.line_gap).is_greater(52.0)  # 영웅 몸 지름 = Player.body_radius 26 × 2
	for aim: Vector2 in [Vector2.DOWN, Vector2(0.6, -0.8)]:
		var a := EnemyAttack.new(d, 0.0)
		a.aim_origin = Vector2.ZERO
		a.aim_dir = aim
		for y: float in [50.0, 110.0, 180.0]:
			assert_bool(a.contains(aim * y)).override_failure_message("%d" % y).is_true()
		assert_bool(a.contains(aim * 231.0)).is_false()  # 옛 부채(230)보다 멀리 닿지 않는다
		var rows := d.strips(Vector2.ZERO, aim)
		assert_int(rows.size()).is_equal(3)
		for i in rows.size():
			var mid: Vector2 = (rows[i][0] + rows[i][1]) * 0.5
			assert_bool(a.contains(mid)).is_true()  # 예고하는 줄 = 맞는 줄
			if i > 0:
				var gap: Vector2 = (mid + (rows[i - 1][0] + rows[i - 1][1]) * 0.5) * 0.5
				var n := d.tilt_dir(aim).orthogonal()
				for k: float in [-27.0, 0.0, 27.0]:
					assert_bool(a.contains(gap + n * k)).override_failure_message("틈 %d %.0f" % [i, k]).is_false()


## 줄 사이 틈은 안 맞는 자리지만 예고 밖은 아니다: 틈을 스쳐 지나 다른 줄에 멈추면 피한 것이 아니다. 띠 밖으로 나가야 빠져나간 것.
func test_crossing_a_gap_is_not_an_escape() -> void:
	var d: EnemyAttackData = SQUIRREL.patterns[0]
	var a := EnemyAttack.new(d, 0.0)
	a.aim_origin = Vector2.ZERO
	a.aim_dir = Vector2.DOWN
	var rows := d.strips(Vector2.ZERO, a.aim_dir)
	var one: Vector2 = (rows[0][0] + rows[0][1]) * 0.5
	var two: Vector2 = (rows[1][0] + rows[1][1]) * 0.5
	assert_bool(EnemyAttackHit.contains(a, (one + two) * 0.5)).is_false()
	assert_bool(EnemyAttackHit.covers(a, (one + two) * 0.5)).is_true()
	assert_bool(EnemyAttackHit.covers(a, one + (one - two))).is_false()
	var hero: Player = auto_free(Player.new())
	add_child(hero)
	hero.set_physics_process(false)
	hero._dash_time_left = 0.1
	var gap := (one + two) * 0.5
	var out := one + (one - two)
	for row: Array in [[one, gap, two, false], [one, gap, out, true], [gap, gap, out, false]]:  # 줄 → 틈 → 다른 줄 / 줄 → 틈 → 밖 / 틈 → 밖
		var b := EnemyAttack.new(d, 0.0)
		b.aim_origin = Vector2.ZERO
		b.aim_dir = Vector2.DOWN
		b._was_inside = b.contains(row[0])
		hero._dash_start_pos = row[0]
		for i in 3:
			hero.global_position = row[i]
			b._check_escape(hero)
		assert_bool(b._evaded).override_failure_message(str(row)).is_equal(row[3])
	assert_int(HeroKnockData.new().knock_for(d, true, true)).is_equal(HeroKnockData.Knock.FLY)  # 부채였을 때와 같이 날아간다


## 33: 세 대장의 비스듬한 띠 = 전에 쓰던 시트의 붓 한 획 (매끈한 도형 아님). 맞는 줄마다 하나, 0.08초에 끝까지, 친 뒤 0.15초는 온전하고 0.4초 안에 옅어지며 다 마르고, 가운데 길이 판정 안이다.
func test_band_brushes_follow_the_hit_lines() -> void:
	for row: Array in [["res://data/enemies/mukpodo_squirrel.tres", 3], ["res://data/enemies/chochungdo2_mantis.tres", 2], ["res://data/enemies/tsushima_pirate_chief.tres", 1]]:
		var boss := load(row[0]) as EnemyData
		var d: EnemyAttackData = boss.patterns.filter(func(x: EnemyAttackData) -> bool: return x.band_tilt_deg != 0.0)[0]
		var b := BossElementFx.band_brush(boss.attack_fx, d)
		assert_object(b).override_failure_message(row[0]).is_not_null()
		assert_int(b.sheet_half.size()).is_equal(b.sheet_lines.size())
		assert_float(b.draw_on).is_less_equal(0.08)
		var late := b.echo_delay * (int(row[1]) - 1)
		var full := b.hold - late if b.before_hit else b.draw_on + b.hold - b.start_age()  # 친 뒤 첫 획이 온전한 시간
		var last := b.hold + b.dry if b.before_hit else b.life() - b.start_age() + late  # 친 뒤 마지막 획이 다 마를 때
		assert_float(full).is_greater_equal(0.149)
		assert_float(last).is_between(0.34, 0.42)
		assert_float(b.dry_fade).is_greater(0.3)
		assert_bool(EnemyBladeTrail.has_art(d, boss.attack_fx)).is_true()
		for aim: Vector2 in [Vector2.DOWN, Vector2.UP, Vector2(0.6, -0.8)]:
			var a := EnemyAttack.new(d, 0.0)
			a.aim_origin = Vector2(300, 200)
			a.aim_dir = aim
			var all := BossElementFx.sweep(self, b, d.strips(a.aim_origin, aim), aim)
			assert_int(all.size()).is_equal(row[1])
			for fx in all:
				assert_float(float((fx.material as ShaderMaterial).get_shader_parameter("taper"))).override_failure_message("시트 획은 폭 번호를 끈다 " + row[0]).is_equal(0.0)  # 켜지면 조각으로 깨진다
				fx._build(0.0, 1.0)
				assert_int(fx._uvs.size()).is_equal(fx._pts.size())
				for i in range(5, 18):  # 양 끝은 마른 붓이 조금 넘는다
					assert_bool(a.contains(fx.global_position + fx.point(i / 20.0))).override_failure_message("%s %s %d" % [row[0], aim, i]).is_true()
				for uv in fx._uvs:
					assert_bool(Rect2(-0.06, -0.06, 1.12, 1.12).has_point(uv)).is_true()
				fx.queue_free()


## 판정이 한꺼번이니 세 획 모두 치는 순간에 다 그어져 있다 (메인 12-27). 예고가 끊기면 사라지고, 겨눔이 바뀌면 새 자리로 옮긴다.
func test_all_three_claws_are_drawn_when_it_hits() -> void:
	var was := Feedback.instance
	var fb: Feedback = auto_free(Feedback.new())
	var world: FxLayer = auto_free(FxLayer.new())
	add_child(world)
	fb.fx = world
	Feedback.instance = fb
	var e: Enemy = auto_free(preload("res://scenes/enemy.tscn").instantiate())
	e.data = SQUIRREL
	add_child(e)
	e.set_physics_process(false)
	var d: EnemyAttackData = SQUIRREL.patterns[0]
	var a := EnemyAttack.new(d, 0.0)
	e.attack = a
	a.state = EnemyAttack.State.WINDUP
	a.aim_origin = Vector2(300, 200)
	a.aim_dir = Vector2.DOWN
	a._timer = d.windup
	a._windup_total = d.windup
	BossElementFx.lead_brush(e)
	var early: Array = e.get_meta(BossElementFx.LEAD)
	assert_int(early.size()).is_equal(3)
	for fx: ElementStrokeFx in early:
		assert_float(fx.tip()).is_equal(0.0)  # 아직 안 보인다
	a._timer = 0.05
	early[0]._process(0.016)
	early[2]._process(0.016)
	assert_float(early[0].tip()).is_greater(early[2].tip())  # 하나씩 어긋나게
	a._timer = 0.0
	assert_bool(BossElementFx.brush_band(e, d)).is_true()
	for fx: ElementStrokeFx in early:
		assert_float(fx.tip()).is_equal_approx(1.0, 0.001)
		fx.queue_free()
	a._timer = d.windup
	BossElementFx.lead_brush(e)
	var old: Array = e.get_meta(BossElementFx.LEAD)
	a._timer = 0.05
	a.aim_dir = Vector2.RIGHT
	old[0]._process(0.016)
	var turned: Array = e.get_meta(BossElementFx.LEAD)
	assert_bool(old[0].is_queued_for_deletion()).is_true()
	assert_bool(turned[0] == old[0]).is_false()
	a.state = EnemyAttack.State.READY
	turned[0]._process(0.016)
	assert_bool(turned[0].is_queued_for_deletion()).is_true()
	Feedback.instance = was


## 다가와 치기 시작하는 거리 끝에 가만히 서 있어도 첫 타가 닿는다 (메인 12-27: 늘 안 맞는 자리 없게). 몸 바로 앞부터.
func test_every_standing_distance_is_hit() -> void:
	var list: Array = [SQUIRREL.patterns[0]]
	for x: EnemyAttackData in (load("res://data/enemies/draw/jungnim_pool.tres")).skills:  # 죽림공 낫은 덮친 뒤 이어지는 기술
		if x.follow_up and x.follow_up.band_tilt_deg != 0.0:
			list.append(x.follow_up)
	var mantis := load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData
	var pools: Array = [mantis.patterns]
	for ph: BossPhaseData in mantis.phases:
		pools.append(ph.patterns)
	for pool: Array in pools:  # 낫 2연 (두 타 모두)
		for x: EnemyAttackData in pool:
			while x:
				if x.band_tilt_deg != 0.0 and not x.leap and not list.has(x):
					list.append(x)
				x = x.follow_up
	assert_int(list.size()).is_greater_equal(4)
	for d: EnemyAttackData in list:
		var a := EnemyAttack.new(d, 0.0)
		a.aim_origin = Vector2.ZERO
		a.aim_dir = Vector2.DOWN
		var y := 60.0
		while y <= d.trigger_range:
			assert_bool(a.contains(Vector2.DOWN * y)).override_failure_message("%s %.0f" % [d.live_anim, y]).is_true()
			y += 5.0


## 제자리에서 가로로 베는 띠는 다시 들어오는 기술로 고르지 않는다 (부채였을 때와 같이).
func test_bands_are_not_entry_moves() -> void:
	var r := load("res://data/combat/boss_reentry.tres") as BossReentryData
	assert_object(BossReentry.entry_of([SQUIRREL.patterns[0]], 200.0, r, 0.0)).is_null()


## 죽림공 낫 2연만은 예전처럼 다시 다가드는 기술이다 (빠지면 그만큼 낫이 줄고 덮치기만 늘었다).
func test_jungnim_double_cut_still_enters() -> void:
	var r := load("res://data/combat/boss_reentry.tres") as BossReentryData
	var mantis := load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData
	var bands := mantis.patterns.filter(func(x: EnemyAttackData) -> bool: return x != null and x.band_tilt_deg != 0.0)
	assert_array(bands).is_not_empty()
	var got := BossReentry.entry_of(bands, 200.0, r, 0.0)
	assert_object(got).is_not_null()
	assert_str(String(got.live_anim)).is_equal("l_combo")
