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
	# 요동 '궁수'는 둥근 탄(musket_ball)을 쏜다 → 총수 효과 (화승총 번쩍·연기)
	var yodong := load("res://data/enemies/yodong_archer.tres") as EnemyData
	assert_bool(TroopHitFx.is_gun(yodong.patterns[0])).is_true()


func test_contact_stays_inside_reach() -> void:
	var o := Vector2.ZERO
	assert_vector(TroopHitFx.contact(EnemyAttackData.Kind.THRUST, o, Vector2(0, 100), Vector2.DOWN, 150.0, 20.0)).is_equal(Vector2(0, 100))
	assert_vector(TroopHitFx.contact(EnemyAttackData.Kind.THRUST, o, Vector2(0, 400), Vector2.DOWN, 150.0, 20.0)).is_equal(Vector2(0, 150))
	assert_vector(TroopHitFx.contact(EnemyAttackData.Kind.SLAM, o, Vector2(30, 70), Vector2.DOWN, 80.0, 20.0)).is_equal(Vector2(30, 70))


func test_grunt_gets_flash_arc_and_ground_mark() -> void:
	var l := _layer()
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.CONE))
	assert_int(l.live_on(L.ADD)).is_equal(1)  # 찬 빛 번짐 (별 심 없음)
	assert_int(l.live_on(L.TOP)).is_equal(2)  # 먹 심 + 붓 호
	assert_int(l.live_on(L.FLOOR)).is_equal(1)  # 짧은 바닥 자국 (몸 → 바닥 이음)


## 12-24 troops-29: 졸병 찌르기 = 초승달 대신 곧은 한 획 + 끝의 튐 둘, 내려찍기 = 바닥에서 바깥으로 그어지는 획 + 흙먼지.
func test_grunt_thrust_is_a_straight_stroke() -> void:
	var l := _layer()
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.THRUST))
	assert_int(l.live_on(L.TOP)).is_equal(1 + 3)  # 먹 심 + 한 획 + 튐 둘
	assert_int(l.live_on(L.FLOOR)).is_equal(1)


func test_grunt_slam_lands_on_the_floor() -> void:
	var d := TroopHitData.get_default()
	var l := _layer()
	TroopHitFx.play(l, _enemy(EnemyAttackData.Kind.SLAM))
	assert_int(l.live_on(L.TOP)).is_equal(1)  # 먹 심만 (초승달 없음)
	assert_int(l.live_on(L.FLOOR)).is_equal(d.slam_streaks + d.slam_dust + 1)
	var l2 := _layer()  # 정예는 제 기술 그림이 있어 예전 그대로
	TroopHitFx.play(l2, _enemy(EnemyAttackData.Kind.SLAM, func(e: Enemy) -> void: e.data.is_elite = true))
	assert_int(l2.live_on(L.FLOOR)).is_equal(1)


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
