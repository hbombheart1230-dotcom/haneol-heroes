extends GdUnitTestSuite
## 세로 화면(반폭 330px)의 기마 (37 독립 검토): 선 자리가 화면 밖이라 못 치는 일, 대장전에서 서지 못해 안 들어가는 일, 끝에서 도로 빨라지는 돌진이 없다.

const DT := 1.0 / 60.0
const HALF_X := 330.0  # 폰 720폭 ÷ 무대 확대 1.09 ÷ 2
const GRUNTS := ["manchuria_ring_rider", "yodong_ring_rider", "fg_ring_rider"]

var hero: Player


func before_test() -> void:
	BossSim.reset_globals()
	GameTime.reset_all()


func after_test() -> void:
	EnemyAttack.active_windups = 0
	GameTime.reset_all()


## 화면 한가운데의 영웅과 at에 나온 적 하나.
func _foe(id: String, at: Vector2) -> Enemy:
	hero = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	add_child(hero)
	hero.set_physics_process(false)
	hero.health.max = 99999
	hero.health.current = 99999
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.zoom = Vector2.ONE * cam.get_viewport().get_visible_rect().size.x / (HALF_X * 2.0)
	cam.make_current()
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.target = hero
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)
	var e: Enemy = sp.spawn_at(load("res://data/enemies/%s.tres" % id), at)
	e.global_position = at
	e.attack._cooldown = 0.0
	return e


## 옆에서 온 혼자인 중장: 화면 끝에 걸쳐 선 채 돌진 문턱(PocketGuard.shot_ok)을 못 넘고 굳지 않는다.
func test_a_lone_rider_from_the_side_comes_into_view_and_attacks() -> void:
	for id: String in ["yodong_rider", "gu_yan_rider"]:
		var e := _foe(id, Vector2(520, 0))
		var t := 0.0
		while t < 7.0 and e.attack.windup_serial == 0:
			await get_tree().physics_frame
			t += DT
		print("[rider_view] %s %.2f s, x=%.0f, %d" % [id, t, e.global_position.x, e.attack.windup_serial])
		assert_int(e.attack.windup_serial).override_failure_message("%s x=%.0f" % [id, e.global_position.x]).is_greater(0)
		e.free()


## 옆에서 온 졸병 기마: 안팎으로 맴돌지 않고 달려와 선다.
func test_a_grunt_rider_from_the_side_stands_without_circling() -> void:
	var e := _foe("yodong_ring_rider", Vector2(520, 0))
	var t := 0.0
	var out := 0.0
	while t < 6.0 and not RiderStance.of(e).standing:
		await get_tree().physics_frame
		out += maxf(e.velocity.x, 0.0) * DT
		t += DT
	print("[rider_view] grunt %.2f s, at %s, out %.0f" % [t, e.global_position, out])
	assert_float(t).is_less(1.6)
	assert_float(out).is_less(5.0)


## 대장전에서 영웅이 계속 움직여 한 번도 서지 못해도, wait_max초를 미뤘으면 들어간다.
func test_a_rider_that_never_gets_to_stand_goes_in_after_the_cap() -> void:
	var e := _foe("yodong_rider", Vector2(0, -330))
	e.set_physics_process(false)
	for x: EnemyAttackData in e.attack.patterns:
		if x.kind != EnemyAttackData.Kind.CHARGE:
			e.attack.data = x
	var s := RiderStance.of(e)
	var d := e.data.stance
	assert_bool(RiderStance.holds_back(e)).is_true()
	for i in ceili(d.wait_max / DT) + 2:
		s.in_ranks(Vector2(140, 0), Vector2.DOWN, DT, d, 150.0, 1)
		s.gate(e.attack, Vector2.DOWN, DT, d)
	assert_bool(s.ripe).is_false()
	assert_bool(RiderStance.holds_back(e)).is_false()


## 졸병 기마의 돌진: 끝의 미끄러짐이 달리던 빠르기보다 빨라지지 않는다 (멎는 것이지 한 번 더 튀는 것이 아니다).
func test_the_skid_of_a_grunt_rider_is_not_faster_than_its_run() -> void:
	for id: String in GRUNTS:
		var e := load("res://data/enemies/%s.tres" % id) as EnemyData
		var a := e.attack
		var d := e.behaviour.gallop
		var run := a.charge_time * d.burst_mult
		var slip := 2.0 * (a.slide_px + d.skid_px) / minf(d.skid_sec, a.recovery - run)
		assert_float(slip).override_failure_message("%s %.0f > %.0f" % [id, slip, a.length / run]).is_less_equal(a.length / run)


## 부른 기마 졸병이 선·예고·돌진·회복 내내 등을 보이는 구운 공격 줄(fg_rider, yaw 180)을 한 번도 안 보인다: 달리는 그림으로만 친다 (39).
func test_a_called_rider_never_shows_the_baked_attack_row() -> void:
	var e := _foe("fg_ring_rider", Vector2(520, 0))
	var seen := {}  # 공격 상태 → 그동안 보인 동작들
	var t := 0.0
	while t < 7.0 and is_instance_valid(e) and not e.health.is_dead():
		await get_tree().physics_frame
		t += DT
		if is_instance_valid(e):
			(seen.get_or_add(e.attack.state, {}) as Dictionary)[String(e.sprite_anim)] = true
	print("[rider_view] fg_ring_rider ", seen)
	assert_bool(seen.has(EnemyAttack.State.WINDUP) and seen.has(EnemyAttack.State.RECOVER)).override_failure_message("한 번도 안 쳤다 %s" % seen).is_true()
	for s: int in seen:
		assert_bool((seen[s] as Dictionary).has("attack")).override_failure_message("구운 공격 줄이 보인다 %s" % seen).is_false()
