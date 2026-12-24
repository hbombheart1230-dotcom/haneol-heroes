extends GdUnitTestSuite
## 떼 함성 돌격 (신라 왜병 고참, GroupChargeData·GroupCharge): 영웅이 가까우면 외치고 shout_time초 뒤 둘레 졸병과 고참이
## 한꺼번에 돌진 예고, 피해는 졸병 공격 피해 그대로, 돌진이 끝나 쉬면 원래 공격으로 돌아옴.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const VETERAN := preload("res://data/enemies/silla_wae_veteran.tres")
const SOLDIER := preload("res://data/enemies/silla_wae_soldier.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.set_process(false)
	sp.set_physics_process(false)
	add_child(sp)


func _spawn(d: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(d, at)
	e.set_physics_process(false)
	return e


func _run(n: GroupCharge, secs: float) -> void:
	var t := 0.0
	while t < secs:
		n._physics_process(1.0 / 60.0)
		t += 1.0 / 60.0


func test_veteran_has_cry() -> void:
	var g := VETERAN.group_charge
	assert_object(g).is_not_null()
	assert_int(g.charge.kind).is_equal(EnemyAttackData.Kind.CHARGE)
	assert_float(g.charge.windup).is_greater_equal(0.6)  # 돌진 띠는 읽히게


func test_shout_then_four_charge_together() -> void:
	player.global_position = Vector2.ZERO
	var v := _spawn(VETERAN, Vector2(0, -300))
	var mates: Array[Enemy] = []
	for i in 4:
		mates.append(_spawn(SOLDIER, Vector2(-120 + 80 * i, -320)))
	var n := v.get_node(String(GroupCharge.NODE)) as GroupCharge
	n._wait = 0.0
	_run(n, 0.1)
	assert_int(n.charges).is_equal(0)  # 아직 외치는 중
	_run(n, VETERAN.group_charge.shout_time + 0.05)
	assert_int(n.charges).is_equal(VETERAN.group_charge.count)
	var winding := 0
	for e: Enemy in [v] + mates:
		if e.attack.state == EnemyAttack.State.WINDUP:
			winding += 1
			assert_int(e.attack.data.kind).is_equal(EnemyAttackData.Kind.CHARGE)
			assert_int(e.attack.data.damage).is_equal(SOLDIER.attack.damage)
	assert_int(winding).is_equal(VETERAN.group_charge.count)
	var lane := (player.global_position - v.global_position).normalized()
	for e: Enemy in [v] + mates:
		if e.attack.state == EnemyAttack.State.WINDUP:
			assert_float(e.attack.aim_dir.dot(lane)).is_greater(0.99)  # 나란한 띠


func test_restores_original_attack() -> void:
	player.global_position = Vector2.ZERO
	var v := _spawn(VETERAN, Vector2(0, -300))
	var m := _spawn(SOLDIER, Vector2(60, -300))
	var orig := m.attack.data
	var n := v.get_node(String(GroupCharge.NODE)) as GroupCharge
	n._wait = 0.0
	_run(n, VETERAN.group_charge.shout_time + 0.2)
	assert_int(m.attack.data.kind).is_equal(EnemyAttackData.Kind.CHARGE)
	m.attack.state = EnemyAttack.State.READY  # 돌진 끝
	var back := m.get_node(String(GroupCharge.Back.NODE))
	back._physics_process(0.016)
	assert_object(m.attack.data).is_same(orig)


func test_veteran_gone_soldier_still_restores() -> void:  # 고참이 먼저 사라져도 (독립 검토)
	player.global_position = Vector2.ZERO
	var v := _spawn(VETERAN, Vector2(0, -300))
	var m := _spawn(SOLDIER, Vector2(60, -300))
	var orig := m.attack.data
	var n := v.get_node(String(GroupCharge.NODE)) as GroupCharge
	n._wait = 0.0
	_run(n, VETERAN.group_charge.shout_time + 0.2)
	v.free()
	assert_int(m.attack.data.kind).is_equal(EnemyAttackData.Kind.CHARGE)  # 돌진은 끝까지
	m.attack.state = EnemyAttack.State.READY
	m.get_node(String(GroupCharge.Back.NODE))._physics_process(0.016)
	assert_object(m.attack.data).is_same(orig)


func test_far_hero_no_shout() -> void:
	player.global_position = Vector2.ZERO
	var v := _spawn(VETERAN, Vector2(0, -900))
	var n := v.get_node(String(GroupCharge.NODE)) as GroupCharge
	n._wait = 0.0
	_run(n, 2.0)
	assert_int(n.charges).is_equal(0)


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0


## 외치는 동작 칸이 없는 적 (대마도 왜구)은 자세를 걸지 않는다: 없는 동작을 부르며 그림이 멈추던 것 (12-24, 봇 판 기록).
func test_no_shout_pose_without_the_frames() -> void:
	player.global_position = Vector2.ZERO
	for path: String in ["res://data/enemies/tsushima_wako.tres", "res://data/enemies/silla_wae_veteran.tres"]:
		var e := _spawn(load(path) as EnemyData, Vector2(0, -200))
		var n := e.get_node(String(GroupCharge.NODE)) as GroupCharge
		n._wait = 0.0
		_run(n, 0.1)
		assert_float(n._shout).is_greater(0.0)  # 외치기는 한다
		assert_bool(e.has_meta(&"pose")).override_failure_message(path).is_equal(e.data.sprite_sheet.has_anim("shout"))
		e.free()
