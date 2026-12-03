extends GdUnitTestSuite
## 시뮬 봇 고르기 (SimTarget)와 눈 (SimDodge.noticed, 화면 밖 예고) — build/plan/sim_parity_12-03.md 3절.

const SOLDIER := "res://data/enemies/waegun_soldier.tres"
const BOW := "res://data/enemies/jurchen_bow_captain.tres"


func before_test() -> void:
	BossSim.reset_globals()


func after_test() -> void:
	BossSim.reset_globals()
	SimDodge._seen_at.clear()
	SimDodge._shown_at.clear()


func _sim() -> BossSim:
	var sim := BossSim.new(self)
	sim.use_hero("res://data/heroes/yi_sun_sin.tres", 90.0, 170.0)
	return sim


func _spawn(sim: BossSim, path: String, at: Vector2) -> Enemy:
	var e: Enemy = sim.spawner.spawn_at(load(path) as EnemyData, at)
	e.global_position = at
	e.set_physics_process(false)
	return e


## ① 우두머리가 멀면 닿는 부하를 친다 (예전: 우두머리만). 우두머리도 닿으면 우두머리.
func test_reach_first_then_boss() -> void:
	var sim := _sim()
	await sim.setup(load("res://data/enemies/boss_general.tres") as EnemyData, 11, Vector2(0, -600))
	var m := _spawn(sim, SOLDIER, Vector2(100, 0))
	var list := sim.enemies()
	assert_object(SimTarget.pick(sim, list, null, sim.boss)).is_same(m)
	sim.boss.global_position = Vector2(-120, 0)
	assert_object(SimTarget.pick(sim, list, null, sim.boss)).is_same(sim.boss)
	assert_object(SimTarget.pick(sim, list, m, sim.boss)).override_failure_message("지금 상대가 닿으면 그대로").is_same(m)
	sim.free_all()


## ② 닿는 적이 없으면 겨누는 원거리 적 (320px 안)부터, ③ 없으면 우두머리.
func test_shooter_before_far_boss() -> void:
	var sim := _sim()
	await sim.setup(load("res://data/enemies/boss_general.tres") as EnemyData, 11, Vector2(0, -600))
	var b := _spawn(sim, BOW, Vector2(280, 0))
	var list := sim.enemies()
	assert_object(SimTarget.pick(sim, list, null, sim.boss)).override_failure_message("안 겨누면 우두머리").is_same(sim.boss)
	b.attack.state = EnemyAttack.State.WINDUP
	assert_bool(b.attack.is_shoot()).is_true()
	assert_object(SimTarget.pick(sim, list, null, sim.boss)).is_same(b)
	b.attack.state = EnemyAttack.State.READY
	sim.free_all()


## ③ 우선 상대가 없으면 (물결 판) 가장 가까운 것, 지금 상대보다 0.75배 넘게 가까울 때만 바꿈.
func test_nearest_with_hold() -> void:
	var sim := _sim()
	await sim.setup(load("res://data/enemies/boss_general.tres") as EnemyData, 11, Vector2(0, -2000))
	var a := _spawn(sim, SOLDIER, Vector2(400, 0))
	var c := _spawn(sim, SOLDIER, Vector2(-350, 0))
	var list := [a, c]
	assert_object(SimTarget.pick(sim, list, null)).is_same(c)
	assert_object(SimTarget.pick(sim, list, a)).override_failure_message("350 ≥ 400×0.75 → 그대로").is_same(a)
	c.global_position = Vector2(-250, 0)
	assert_object(SimTarget.pick(sim, list, a)).is_same(c)
	sim.free_all()


## 눈: 화면 밖에서 시작한 예고는 바닥이 안 보여 몸짓·소리 굴림으로만 알아챈다 (B1). 화면 안이면 예고 시작 + 반응 뒤.
func test_offscreen_tell_needs_body_roll() -> void:
	var eyes := SimEyesData.get_default()
	var keep := [eyes.on, eyes.body_notice]
	eyes.on = true
	eyes.body_notice = 0.0  # 몸짓으로는 못 알아챔
	var sim := _sim()
	await sim.setup(load("res://data/enemies/boss_general.tres") as EnemyData, 11, Vector2(0, -300))
	var far := _spawn(sim, SOLDIER, Vector2(3000, 0))
	var near := _spawn(sim, SOLDIER, Vector2(150, 0))
	SimWorld.flush(sim)  # 카메라 자리 (화면 안 판단)
	for e: Enemy in [far, near]:  # 예고 시작 틱: 화면에 보이는지 적음 (SimDodge.dodge가 틱마다 하는 것)
		e.attack.state = EnemyAttack.State.WINDUP
		e.attack._windup_total = 1.0
		e.attack._timer = 1.0
		SimDodge._track_shown(sim, e.attack, e)
	sim._t += 0.8
	for e: Enemy in [far, near]:
		e.attack._timer = 0.2  # 0.8초 지남
	assert_bool(SimDodge.noticed(sim, far.attack, far)).override_failure_message("화면 밖 + 몸짓 굴림 실패 → 못 봄").is_false()
	assert_bool(SimDodge.noticed(sim, near.attack, near)).override_failure_message("화면 안 → 시작 + 0.25초 지남").is_true()
	for e: Enemy in [far, near]:
		e.attack.state = EnemyAttack.State.READY
	eyes.on = keep[0]
	eyes.body_notice = keep[1]
	sim.free_all()


## 지난 틱에 쓰러져 풀린 적이 지금 상대로 들어와도 멈추지 않는다 (검토: 형 있는 인자가 풀린 것을 거절해 판이 멈췄다).
func test_freed_current_target_is_dropped() -> void:
	var sim := _sim()
	await sim.setup(load("res://data/enemies/boss_general.tres") as EnemyData, 11, Vector2(0, -600))
	var m := _spawn(sim, SOLDIER, Vector2(100, 0))
	var gone := _spawn(sim, SOLDIER, Vector2(50, 0))
	gone.free()
	assert_object(SimTarget.pick(sim, [m], gone, sim.boss)).is_same(m)
	sim.free_all()


## 서 있는 것(깃발·목책)은 다른 적이 있으면 고르지 않는다.
func test_skips_stationary_when_others() -> void:
	var sim := _sim()
	await sim.setup(load("res://data/enemies/boss_general.tres") as EnemyData, 11, Vector2(0, -2000))
	var flag := _spawn(sim, "res://data/enemies/waegun_flag.tres", Vector2(60, 0))
	var m := _spawn(sim, SOLDIER, Vector2(150, 0))
	assert_float(flag.data.move_speed).is_equal(0.0)
	assert_object(SimTarget.pick(sim, [flag, m], null)).is_same(m)
	assert_object(SimTarget.pick(sim, [flag], null)).override_failure_message("그것만 남으면 그것").is_same(flag)
	sim.free_all()
