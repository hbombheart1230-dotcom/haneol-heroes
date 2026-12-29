extends GdUnitTestSuite
## 말 탄 중장의 돌진 그림이 달리는 몸(ChargeRun)과 맞는다 (36): 길은 달리기 시작할 때, 몸짓은 실제 간 거리로, 땅의 답은 실제로 섰을 때.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const RIDER := preload("res://data/enemies/fg_rider.tres")
const DT := 1.0 / 60.0

var hero: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()
	GameTime.reset_all()
	hero = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	add_child(hero)
	hero.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	GameTime.reset_all()


## 예고를 다 채우고 막 달리기 시작한 다라치.
func _launched(at: Vector2) -> Enemy:
	hero.global_position = at
	hero.health.max = 9999
	hero.health.current = 9999
	var e: Enemy = sp.spawn_at(RIDER, Vector2.ZERO)
	e.set_physics_process(false)
	e.global_position = Vector2.ZERO
	var a := e.attack
	a.data = a.patterns.filter(func(x: EnemyAttackData) -> bool: return x.kind == EnemyAttackData.Kind.CHARGE)[0]
	a.shot_gate = Callable()
	a.hold_left = 0.0
	assert_bool(a.begin_windup(Vector2.ZERO, hero)).is_true()
	assert_object(RiderFx.of(e).road).is_null()  # 예고 동안은 길이 없다
	a._timer = DT * 0.5
	e._physics_process(DT)
	assert_object(e.charge_run).is_not_null()
	return e


## 설 때까지 진짜 틀로. 반환 = 매 틱의 [간 몫, 상태].
func _ride(e: Enemy, each: Callable = Callable()) -> Array:
	var fx := RiderFx.of(e)
	var out := []
	e.set_physics_process(true)
	for i in 120:
		await get_tree().physics_frame
		if each.is_valid():
			each.call(i)
		out.append([fx.gone, fx.run])
		if fx.run != RiderFx.Run.GOING:
			break
	return out


func test_the_road_starts_with_the_run_not_with_the_blow() -> void:
	var e := _launched(Vector2(0, 300))
	var fx := RiderFx.of(e)
	assert_int(fx.run).is_equal(RiderFx.Run.GOING)
	assert_object(fx.road).is_not_null()
	assert_vector(fx.road._path[0]["at"] as Vector2).is_equal(Vector2.ZERO)
	assert_float(fx.gone).is_equal(0.0)


## 비켜서면: 간 몫이 자리와 같이 늘고, 미끄러짐까지 끝난 자리에서 섰다고 본다.
func test_a_missed_charge_stands_where_the_slide_ends() -> void:
	var e := _launched(Vector2(0, 300))
	var stop := e.charge_run.stop
	var base := e.charge_run.base
	hero.global_position = Vector2(400, 300)
	var log := await _ride(e)
	var fx := RiderFx.of(e)
	assert_int(fx.run).is_equal(RiderFx.Run.STOOD)
	assert_float(e.global_position.distance_to(stop)).is_less(3.0)
	assert_float(stop.distance_to(base)).is_greater(20.0)
	assert_float(fx.gone).is_equal(1.0)
	assert_float(fx.after).is_greater(0.0)  # 미끄러지는 동안 이미 버텼다
	for i in range(1, log.size()):
		assert_float(log[i][0]).is_greater_equal(log[i - 1][0])


## 맞히면 덜 미끄러진다: 그래도 실제로 선 그 자리에서.
func test_a_landed_charge_stands_after_the_short_slide() -> void:
	var e := _launched(Vector2(0, 200))
	var stop := e.charge_run.stop
	await _ride(e)
	assert_int(hero.health.current).is_less(9999)
	assert_int(RiderFx.of(e).run).is_equal(RiderFx.Run.STOOD)
	assert_float(e.global_position.distance_to(stop)).is_greater(20.0)


## 협공(FoePairs)처럼 맞은 틱에 공격 칸이 원래 것으로 돌아가도, 몸이 설 때까지 길과 몸짓이 이어진다.
func test_a_swapped_attack_does_not_cut_the_run() -> void:
	var e := _launched(Vector2(0, 340))
	var other: EnemyAttackData = e.attack.patterns.filter(func(x: EnemyAttackData) -> bool: return x.kind != EnemyAttackData.Kind.CHARGE)[0]
	await _ride(e, func(i: int) -> void:
		if i == 2:
			e.charge_run = null
			e.attack.data = other)
	var fx := RiderFx.of(e)
	assert_int(fx.run).is_equal(RiderFx.Run.STOOD)
	assert_float(fx.gone).is_equal(1.0)
	assert_bool(fx.riding(e.attack)).is_true()  # 버티는 동안도


## 달리다 멈춰지면: 길을 놓고, 그 자세에서 버티고, 땅의 답은 없다.
func test_a_cut_charge_lets_go_and_does_not_burst() -> void:
	var e := _launched(Vector2(0, 340))
	var road := RiderFx.of(e).road
	await _ride(e, func(i: int) -> void:
		if i == 2:
			e._stop_charge())
	var fx := RiderFx.of(e)
	assert_int(fx.run).is_equal(RiderFx.Run.CUT)
	assert_float(fx.gone).is_less(1.0)
	assert_float(road._done).is_greater_equal(0.0)


func test_share_follows_the_real_place() -> void:
	assert_float(RiderFx.share(Vector2.ZERO, Vector2(0, 200), Vector2(0, 50))).is_equal_approx(0.25, 0.001)
	assert_float(RiderFx.share(Vector2.ZERO, Vector2(0, 200), Vector2(0, 260))).is_equal(1.0)
	var d := RIDER.rider
	assert_float(RiderPose.at(d, 1.0, 0.4, 0.0001)).is_equal_approx(RiderPose.at(d, 1.0, 0.4, 0.0), 0.002)  # 끊긴 자세에서 튀지 않는다
	assert_float(RiderPose.at(d, 1.0, 0.4, d.brake)).is_equal_approx(d.pose.w, 0.001)


## 협공 몰이는 띠가 넓어도 (200) 말이 내는 길과 터짐은 제 돌진만 하다.
func test_a_wide_herding_lane_does_not_blow_up_the_burst() -> void:
	var fx := RiderFx.of(_launched(Vector2(0, 340)))
	var herd := (load("res://data/pairs/herd_ambush.tres") as FoePairData).herd
	assert_float(herd.width).is_greater(fx.data.wide_max)
	assert_float(fx.wide(fx.move)).is_equal(fx.move.width)
	assert_float(fx.wide(herd)).is_less_equal(fx.move.width * 1.2)
