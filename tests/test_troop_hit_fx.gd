extends GdUnitTestSuite
## 졸개·정예·중장 '친 순간' (TroopHitFx·PaintFlashLayer, 12-17): 받을 적·병종 그림·층·조각 상한.

const L := PaintFlashLayer.Layer


func _enemy(kind: EnemyAttackData.Kind, setup: Callable = Callable()) -> Enemy:
	var e: Enemy = auto_free(Enemy.new())
	e.data = EnemyData.new()
	e.body_radius = 20.0
	var a := EnemyAttackData.new()
	a.kind = kind
	a.length = 150.0
	a.radius = 80.0
	e.attack = EnemyAttack.new(a)
	e.attack.aim_dir = Vector2.DOWN
	e.attack.target_point = Vector2(0, 120)
	if setup.is_valid():
		setup.call(e)
	return e


func _layer() -> PaintFlashLayer:
	return auto_free(PaintFlashLayer.new())


func test_data_default_with_painted_art() -> void:
	var d := TroopHitData.get_default()
	for t in [d.flash_art, d.arc_art, d.splat_art, d.spark_art, d.stroke_art]:
		assert_object(t).is_not_null()
	assert_bool(TroopHitData.enabled()).is_true()


func test_bosses_and_archers_are_left_out() -> void:
	assert_bool(TroopHitFx.eligible(_enemy(EnemyAttackData.Kind.THRUST))).is_true()
	var boss := _enemy(EnemyAttackData.Kind.SLAM, func(e: Enemy) -> void: e.data.is_boss = true)
	assert_bool(TroopHitFx.eligible(boss)).is_false()
	var archer := _enemy(EnemyAttackData.Kind.SHOOT)
	assert_bool(TroopHitFx.eligible(archer)).is_false()  # 화살 그림 탄 (shot_look 없음)
	var gun := _enemy(EnemyAttackData.Kind.SHOOT, func(e: Enemy) -> void: e.attack.data.shot_look = ShotLookData.new())
	assert_bool(TroopHitFx.eligible(gun)).is_true()
	assert_bool(TroopHitFx.is_gun(gun.attack.data)).is_true()


func test_real_troops_classify() -> void:
	var gunner := load("res://data/enemies/waegun_gunner.tres") as EnemyData
	assert_bool(TroopHitFx.is_gun(gunner.attack)).is_true()
	var archer := load("res://data/enemies/jurchen_archer.tres") as EnemyData
	assert_bool(TroopHitFx.is_archer(archer.attack)).is_true()
	# 활을 든 명궁 넷은 화살을 쏜다 (33, 메인 12-28 — 전에는 둥근 탄에 총구 불이었다)
	for id: String in ["yodong_archer", "fg_archer", "silla_archer", "gu_yan_wall_archer"]:
		var bow := load("res://data/enemies/%s.tres" % id) as EnemyData
		var shots := bow.patterns.filter(func(d: EnemyAttackData) -> bool: return d.kind == EnemyAttackData.Kind.SHOOT)
		assert_int(shots.size()).override_failure_message(id).is_greater(0)
		for d: EnemyAttackData in shots:
			assert_bool(TroopHitFx.is_archer(d)).override_failure_message(id).is_true()


func test_contact_stays_inside_reach() -> void:
	var o := Vector2.ZERO
	assert_vector(TroopHitFx.contact(EnemyAttackData.Kind.THRUST, o, Vector2(0, 100), Vector2.DOWN, 150.0, 20.0)).is_equal(Vector2(0, 100))
	assert_vector(TroopHitFx.contact(EnemyAttackData.Kind.THRUST, o, Vector2(0, 400), Vector2.DOWN, 150.0, 20.0)).is_equal(Vector2(0, 150))
	assert_vector(TroopHitFx.contact(EnemyAttackData.Kind.SLAM, o, Vector2(30, 70), Vector2.DOWN, 80.0, 20.0)).is_equal(Vector2(30, 70))


func test_grunt_gets_flash_arc_and_ground_mark() -> void:
	var l := _layer()
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.THRUST))
	assert_int(l.live_on(L.ADD)).is_equal(1)  # 찬 빛 번짐 (별 심 없음)
	assert_int(l.live_on(L.TOP)).is_equal(0)  # 먹 심·옛 호 대신
	assert_int(l.live_on(L.FRONT)).is_equal(1)  # 막 위의 한 획 (39)
	assert_int(l.live_on(L.FLOOR)).is_equal(1)  # 짧은 바닥 자국 (몸 → 바닥 이음)


## 12-24 troops-29: 졸병 내려찍기는 그 바닥이 튄다 (GroundHitFx, 전투 화면에서만). 39: 맞혔으면 막 위에 기운 붓 호 하나.
func test_grunt_slam_strokes_only_above_the_veil() -> void:
	var l := _layer()
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.SLAM))
	assert_int(l.live_on(L.TOP)).is_equal(0)
	assert_int(l.live_on(L.FRONT)).is_equal(1)  # 비스듬한 붓 호
	assert_int(l.live_on(L.FLOOR)).is_equal(1)
	var l2 := _layer()  # 정예는 제 기술 그림이 있어 예전 그대로
	TroopHitFx.play(l2, _enemy(EnemyAttackData.Kind.SLAM, func(e: Enemy) -> void: e.data.is_elite = true))
	assert_int(l2.live_on(L.TOP)).is_equal(2)


func test_heavy_sparks_and_commander_mark() -> void:
	var l := _layer()
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.CONE, func(e: Enemy) -> void: e.data.super_armor = true))
	assert_int(l.live_on(L.ADD)).is_equal(1 + TroopHitData.get_default().sparks)
	var l2 := _layer()
	TroopHitFx.play(l2, _enemy(EnemyAttackData.Kind.CONE, func(e: Enemy) -> void: e.data.is_elite = true))
	assert_int(l2.live_on(L.FLOOR)).is_equal(1)  # 정예: 바닥 자국


func test_gunner_muzzle_and_smoke_no_arc() -> void:
	var l := _layer()
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.SHOOT, func(e: Enemy) -> void: e.attack.data.shot_look = ShotLookData.new()))
	assert_int(l.live_on(L.ADD)).is_equal(2)  # 총구 번짐 + 불 혀
	assert_int(l.live_on(L.TOP)).is_equal(1)
	assert_int(l.live_count()).is_equal(3)


func test_layer_caps_and_expires() -> void:
	var l := _layer()
	var tex := TroopHitData.get_default().flash_art
	for i in PaintFlashLayer.CAP + 20:
		l.put(L.ADD, tex, Vector2.ZERO, Vector2.ZERO, Vector2.ONE * 10.0, 0.0, 0.0, 0.1 + i * 0.001, Color.WHITE)
	assert_int(l.live_count()).is_equal(PaintFlashLayer.CAP)  # 넘치면 가장 오래된 칸을 덮음
	l.step(1.0)
	assert_int(l.live_count()).is_equal(0)


## 39: 막 위의 획은 영웅을 맞힌 졸병 것만 — 빗나감·정예·총은 아니다. 붓끝은 영웅 몸에, 떼로 맞아도 새 것 둘만.
func test_only_a_grunt_that_hit_the_hero_strokes_above_the_veil() -> void:
	var d := TroopHitData.get_default()
	var l := _layer()
	assert_int(l._front.z_index).is_greater(HurtCueData.get_default().veil_z)
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.THRUST), false)
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.CONE, func(e: Enemy) -> void: e.data.is_elite = true))
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.SHOOT, func(e: Enemy) -> void: e.attack.data.shot_look = ShotLookData.new()))
	assert_int(l.live_on(L.FRONT)).is_equal(0)
	var chest := Vector2(200, 0)
	for kind: int in [EnemyAttackData.Kind.SLAM, EnemyAttackData.Kind.CONE, EnemyAttackData.Kind.CHARGE, EnemyAttackData.Kind.THRUST]:
		for r: float in [34.0, 90.0]:  # 방패병도 졸병 획의 길이를 넘지 않는다
			var one := _layer()
			TroopHitFx.hit_line(one, d, kind, Vector2.ZERO, 34.0, Vector2.RIGHT, chest, r)
			var way := Vector2.from_angle(one._rot[0])
			assert_float((one._pos[0] + way * one._size[0].x * 0.5).distance_to(chest)).is_less_equal(d.hit_back + d.hit_push + 0.1)
			assert_float(way.x).is_greater(0.8)
			assert_float(maxf(one._size[0].x, one._size[0].y)).is_less_equal(d.hit_long + 0.1)
	HeroOcclusion.hero_covered = true
	var hid := _layer()
	TroopHitFx.hit_line(hid, d, EnemyAttackData.Kind.THRUST, Vector2.ZERO, 34.0, Vector2.RIGHT, chest, 34.0)
	HeroOcclusion.hero_covered = false
	assert_int(hid.live_on(L.FRONT)).is_equal(0)
	assert_int(hid.live_on(L.TOP)).is_equal(1)
	for i in 5:
		TroopHitFx.hit_line(l, d, EnemyAttackData.Kind.THRUST, Vector2(i * 1000, 0), 34.0, Vector2.RIGHT, Vector2(i * 1000 + 150, 0), 40.0)
	assert_int(l.live_on(L.FRONT)).is_equal(d.hit_most)
	assert_int(l.live_count()).is_equal(range(l._t.size()).filter(func(i: int) -> bool: return l._t[i] >= 0.0).size())
	var xs: Array = range(l._t.size()).filter(func(i: int) -> bool: return l._t[i] >= 0.0 and l._layer[i] == L.FRONT).map(func(i: int) -> int: return i)
	for i: int in xs:
		assert_float(l._pos[i].x).is_greater(3000.0)  # 남은 것은 마지막 둘


## 찌르기: 제 몸을 덮는 길이는 획의 1/4까지, 멀면 붓끝이 영웅 몸에, 붙어 있으면 꿰뚫고 나온다. 꼬리는 가늘고 옅게.
func test_a_thrust_barely_covers_its_own_body() -> void:
	var d := TroopHitData.get_default()
	for far: float in [40.0, 75.0, 110.0, 150.0, 260.0]:
		var from := TroopHitFx.thrust_from(d, far, 34.0)
		assert_float(34.0 - from).is_less_equal(d.hit_long * d.hit_over + 0.1)
		assert_float(from + d.hit_long).is_greater_equal(far)
	assert_float(TroopHitFx.thrust_from(d, 260.0, 34.0) + d.hit_long).is_equal_approx(260.0, 0.1)
	var b := InkBatch.new()
	PaintFlashLayer.dried(b, Transform2D.IDENTITY, Vector2(100, 20), Color.WHITE, Color.WHITE, 0.4)
	assert_float(b.colors[0].a).is_equal(0.0)
	assert_float(absf(b.points[0].y)).is_less(1.0)
	assert_float(b.colors[b.colors.size() - 1].a).is_equal(1.0)
