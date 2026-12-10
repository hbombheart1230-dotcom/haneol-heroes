extends GdUnitTestSuite
## 대마도 무리 뛰어내리기 (사용자 12-08 "뛰어 들어오는 애들은 몇 물결이니? 안 보이네"): 누더기 왜구는 평소 찌르기,
## 전장 하나에 박자 하나로 넷이 함께 뛰어 영웅 둘레 고리에 떨어짐 (몸이 높이 떠 보임), 무리는 동시 상한에 한 사건으로 셈.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const WAKO := preload("res://data/enemies/tsushima_wako.tres")

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	EnemyLeap.live = 0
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


func _wakos(n: int) -> Array[Enemy]:
	var out: Array[Enemy] = []
	for i in n:
		var e := sp.spawn_at(WAKO, Vector2(-150 + 100 * i, -300))
		e.set_physics_process(false)
		(e.get_node(String(GroupCharge.NODE)) as GroupCharge).set_physics_process(false)
		out.append(e)
	return out


func _gc(e: Enemy) -> GroupCharge:
	return e.get_node(String(GroupCharge.NODE)) as GroupCharge


func _run(n: GroupCharge, secs: float) -> void:
	var t := 0.0
	while t < secs:
		n._physics_process(1.0 / 60.0)
		t += 1.0 / 60.0


func test_plain_thrust_group_jump() -> void:
	assert_bool(WAKO.attack.leap).is_false()  # 평소엔 찌르기
	var g := WAKO.group_charge
	assert_bool(g.shared).is_true()
	assert_bool(g.charge.leap).is_true()
	assert_int(g.count).is_between(3, 5)


func test_one_beat_per_field_and_ring_landing() -> void:
	player.global_position = Vector2.ZERO
	var ws := _wakos(4)
	for i in ws.size():  # 졸병마다 씨앗이 달라도 고리 칸은 겹치지 않는다 (통합 18.8 전체 실행에서 인스턴스 id로 겹쳤음)
		ws[i].ai_seed = 1000 + 157 * i
	ws[0].ai_seed = 314  # 졸병마다 돌리던 옛 셈이면 둘째(224)가 첫째 칸(3.14 rad)에 그대로 겹치는 씨앗 짝
	ws[1].ai_seed = 224
	for e in ws:
		_gc(e)._wait = 0.0
	_run(_gc(ws[0]), 0.05)
	_run(_gc(ws[1]), 0.05)  # 둘째는 공유 박자에 막힘
	assert_float(_gc(ws[1])._shout).is_less(0.0)
	_run(_gc(ws[0]), WAKO.group_charge.shout_time + 0.05)
	assert_int(_gc(ws[0]).charges).is_equal(4)
	var goals: Array[Vector2] = []
	for e in ws:
		assert_bool(EnemyLeap.is_hidden(e)).is_true()
		var g: Vector2 = e.get_meta(EnemyLeap.LEAP_GOAL)
		assert_float(g.distance_to(player.global_position)).is_equal_approx(WAKO.group_charge.spread_px, 1.0)  # 영웅 둘레 고리
		for o in goals:
			assert_float(o.distance_to(g)).is_greater(40.0)  # 겹치지 않음
		goals.append(g)


func test_group_ignores_leap_cap() -> void:
	player.global_position = Vector2.ZERO
	var ws := _wakos(4)
	EnemyLeap.live = 2  # 다른 뛰기 둘이 이미 예고 중
	_gc(ws[0])._wait = 0.0
	_run(_gc(ws[0]), WAKO.group_charge.shout_time + 0.1)
	assert_int(_gc(ws[0]).charges).is_equal(4)  # 무리는 한 사건


func test_body_lifts_then_drops() -> void:
	player.global_position = Vector2.ZERO
	var ws := _wakos(1)
	_gc(ws[0])._wait = 0.0
	_run(_gc(ws[0]), WAKO.group_charge.shout_time + 0.05)
	var e := ws[0]
	var d := e.attack.data
	assert_float(EnemyLeap.lift(e)).is_less(20.0)  # 막 뜀
	e.attack._timer = d.leap_lock + 0.05
	assert_float(EnemyLeap.lift(e)).is_greater(LeapFeelData.default().jump_height * 0.8)  # 떠 있음
	e.attack._timer = d.leap_lock * 0.3
	assert_float(EnemyLeap.lift(e)).is_less(LeapFeelData.default().jump_height * 0.2)  # 떨어지는 중
	assert_bool(e.sprite == null or e.sprite.visible).is_true()  # 몸이 보임


func test_ring_goal_inside_walk_area() -> void:  # 벽 곁 영웅: 떨어질 자리가 걸을 곳 안 (독립 검토)
	player.walk_area = PackedVector2Array([Vector2(-50, -600), Vector2(400, -600), Vector2(400, 400), Vector2(-50, 400)])
	player.global_position = Vector2(-20, 0)
	var ws := _wakos(4)
	_gc(ws[0])._wait = 0.0
	_run(_gc(ws[0]), WAKO.group_charge.shout_time + 0.05)
	for e in ws:
		if e.has_meta(EnemyLeap.LEAP_GOAL):
			assert_float((e.get_meta(EnemyLeap.LEAP_GOAL) as Vector2).x).is_greater_equal(-51.0)


func test_no_one_jumps_releases_beat() -> void:
	player.global_position = Vector2.ZERO
	var ws := _wakos(1)
	ws[0].attack.state = EnemyAttack.State.WINDUP  # 바빠서 못 뜀
	_gc(ws[0])._wait = 0.0
	_run(_gc(ws[0]), WAKO.group_charge.shout_time + 0.05)
	assert_int(_gc(ws[0]).charges).is_equal(0)
	assert_float(float(sp.get_meta(GroupCharge.NEXT))).is_less(EnemyAttack.now_sec() + 2.0)  # 곧 다시 열림
	ws[0].attack.state = EnemyAttack.State.READY


func after_test() -> void:
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0
