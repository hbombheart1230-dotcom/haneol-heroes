extends GdUnitTestSuite
## 쏘는 졸병은 몸이 화면 안에 들어선 뒤에만 준비를 시작한다 (12-29, PocketGuard.shot_ok). 밖이면 걸어 들어오고,
## 시작한 준비는 화면 밖이 되어도 쏜다. 대형은 절반 넘게 화면 안이어야 시작한다. 정예는 예전 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const ARCHER := preload("res://data/enemies/archer.tres")
const GUNNER := preload("res://data/enemies/waegun_gunner.tres")
const HOPPER := preload("res://data/enemies/cc2_hopper_a.tres")

var cam: Camera2D
var sp: EnemySpawner
var hero: Player


func before_test() -> void:
	OffscreenCatchup.reset()
	cam = Camera2D.new()
	cam.position_smoothing_enabled = false
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	hero = Player.new()
	var h := Health.new()
	h.name = "Health"
	hero.add_child(h)
	hero.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(hero)
	hero.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.active = false
	add_child(sp)
	sp.set_physics_process(false)
	sp.target = hero
	await get_tree().process_frame
	hero.global_position = _view().get_center()


func after_test() -> void:
	OffscreenCatchup.reset()
	BossSim.reset_globals()
	if is_instance_valid(cam):
		cam.queue_free()
	if is_instance_valid(hero):
		hero.queue_free()


func _view() -> Rect2:
	return CameraView.rect(get_viewport())


func _foe(data: EnemyData, at: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	e.target = hero
	sp.add_child(e)
	e.set_physics_process(false)
	e.global_position = at
	return e


## 네 쪽 가장자리 모두: 몸 가운데가 몸 반지름 안쪽이면 시작, 걸치면 시작 안 함.
func test_starts_only_with_body_inside() -> void:
	var v := _view()
	var c := v.get_center()
	var e := _foe(ARCHER, c)
	var half := e.body_radius * e.size_mult
	var mid := ARCHER.sprite_offset * EnemySprite.look(e)
	var cases := [[Vector2(v.position.x + half, c.y), Vector2(-1, 0)], [Vector2(v.end.x - half, c.y), Vector2(1, 0)],
		[Vector2(c.x, v.position.y + half - mid.y), Vector2(0, -1)], [Vector2(c.x, v.end.y), Vector2(0, 1)]]
	for k: Array in cases:
		assert_bool(PocketGuard.shot_ok(k[0] - k[1] * 2.0, e)).override_failure_message("안 %s" % k[1]).is_true()
		assert_bool(PocketGuard.shot_ok(k[0] + k[1] * 2.0, e)).override_failure_message("걸침 %s" % k[1]).is_false()
	assert_bool(e.attack.begin_windup(Vector2(v.end.x + 10.0, c.y), hero)).is_false()
	assert_int(e.attack.state).is_equal(EnemyAttack.State.READY)


## 준비를 시작한 뒤 화면 밖이 되어도 그대로 쏜다.
func test_started_shot_still_fires_off_screen() -> void:
	var e := _foe(ARCHER, _view().get_center() + Vector2(100, 0))
	assert_bool(e.attack.begin_windup(e.global_position, hero)).is_true()
	e.global_position = Vector2(_view().end.x + 300.0, 0)
	var got := EnemyAttack.Result.NONE
	for i in 200:
		got = e.attack.tick(1.0 / 60.0, e.global_position, hero)
		if got != EnemyAttack.Result.NONE:
			break
	assert_int(got).is_not_equal(EnemyAttack.Result.NONE)


## 화면 밖 궁수·뛰는 벌레는 거리가 맞아도 서지 않고 들어와, 들어온 자리에서 시작할 수 있다. 문턱에서 떨지 않는다.
func test_walks_in_from_every_side() -> void:
	var v := _view()
	var c := v.get_center()
	for data: EnemyData in [ARCHER, HOPPER]:
		for at: Vector2 in [Vector2(v.position.x - 20, c.y), Vector2(v.end.x + 20, c.y), Vector2(c.x, v.position.y - 10), Vector2(c.x, v.end.y + 30), v.end + Vector2(30, 30)]:
			var e := _foe(data, at)
			assert_bool(PocketGuard.must_come(e)).is_true()
			var ticks := 0
			while PocketGuard.must_come(e) and ticks < 300:
				var step := EnemySteer.chase(e, [])
				assert_float(step.length()).override_failure_message("%s %s 서 있음" % [data.id, at]).is_greater(10.0)
				e.global_position += step / 60.0
				ticks += 1
			assert_int(ticks).override_failure_message("%s %s 못 들어옴" % [data.id, at]).is_less(300)
			assert_bool(PocketGuard.shot_ok(e.global_position, e)).is_true()
			var out := 0
			for i in 120:
				e.global_position += EnemySteer.chase(e, []) / 60.0
				out += int(PocketGuard.must_come(e))
			assert_int(out).override_failure_message("%s %s 문턱에서 다시 나감" % [data.id, at]).is_equal(0)
			e.free()


## 지도 끝에 닿은 쪽: 벽 안쪽 여백(18px)에 붙은 궁수도 쏠 수 있다.
func test_wall_side_keeps_shooting() -> void:
	var v := _view()
	cam.limit_right = int(v.end.x)
	cam.limit_left = int(v.position.x)
	var e := _foe(ARCHER, v.get_center())
	e.size_mult = 1.6
	assert_bool(PocketGuard.shot_ok(Vector2(v.end.x - 18.0, v.get_center().y), e)).is_true()
	assert_bool(PocketGuard.shot_ok(Vector2(v.position.x + 18.0, v.get_center().y), e)).is_true()


## 정예·끔(음수)은 예전 여유 그대로.
func test_elite_and_switch_off_keep_old_margin() -> void:
	var d := ARCHER.duplicate() as EnemyData
	d.is_elite = true
	var edge := Vector2(_view().end.x + 20.0, _view().get_center().y)
	assert_bool(PocketGuard.shot_ok(edge, _foe(d, edge))).is_true()
	var e := _foe(ARCHER, edge)
	assert_bool(PocketGuard.shot_ok(edge, e)).is_false()
	var ai := Enemy.ai_data()
	var was := ai.shot_body_inset
	ai.shot_body_inset = -1.0
	var ok := PocketGuard.shot_ok(edge, e)
	ai.shot_body_inset = was
	assert_bool(ok).is_true()


## 대형: 겨누기 바로 앞에 절반이 화면 밖이면 아무도 시작하지 않고 멈춤으로 돌아가 걷는다. 절반 넘게 안이면 화면 안 사람이 함께 시작한다.
func test_formation_starts_when_most_are_in_view() -> void:
	var v := _view()
	var d := FormationData.new()
	d.shape = FormationData.Shape.LINE
	d.count = 4
	d.member = GUNNER
	d.stop_range = 40.0
	var b := FormationBrain.new(d, sp, Vector2(v.get_center().x, v.position.y + 160.0), Vector2.DOWN)
	var all: Array[Enemy] = []
	for i in 4:
		var e := _foe(GUNNER, Vector2(v.get_center().x + i * 40.0, v.position.y + (100.0 if i < 2 else -10.0)))
		b.join(e, i)
		all.append(e)
	b.cycle._go(FormationCycle.Phase.AIM, 0.0)
	FormationAim.all(b, hero)
	assert_int(b.cycle.phase).is_equal(FormationCycle.Phase.HALT)
	assert_bool(b.walk.active(b, hero)).is_true()
	assert_bool(all.any(func(e: Enemy) -> bool: return e.attack.state == EnemyAttack.State.WINDUP)).is_false()
	all[2].global_position.y = v.position.y + 100.0
	b.cycle._go(FormationCycle.Phase.AIM, 0.0)
	FormationAim.all(b, hero)
	assert_int(b.cycle.phase).is_equal(FormationCycle.Phase.AIM)
	for i in 4:  # 화면 밖에 걸친 넷째만 이번 일제에서 빠진다
		assert_int(all[i].attack.state).is_equal(EnemyAttack.State.WINDUP if i < 3 else EnemyAttack.State.READY)
		all[i].attack.cancel()


## 영웅 곁(stop_range 안)이라 더 걸어오지 않는 줄: 절반이 화면 밖이면 갇히지 않고, 화면 안에 든 사람만 시작한다.
func test_formation_beside_hero_only_seen_members_start() -> void:
	var v := _view()
	var d := FormationData.new()
	d.shape = FormationData.Shape.LINE
	d.count = 4
	d.member = GUNNER
	d.stop_range = 5000.0
	var b := FormationBrain.new(d, sp, Vector2(v.end.x - 60.0, v.get_center().y), Vector2.LEFT)
	var all: Array[Enemy] = []
	for i in 4:
		all.append(_foe(GUNNER, Vector2(v.end.x + (-80.0 if i < 2 else 10.0), v.get_center().y + i * 40.0)))
		b.join(all[i], i)
	b.cycle._go(FormationCycle.Phase.AIM, 0.0)
	FormationAim.all(b, hero)
	for i in 4:
		assert_int(all[i].attack.state).is_equal(EnemyAttack.State.WINDUP if i < 2 else EnemyAttack.State.READY)
		all[i].attack.cancel()


## 화면 밖 졸병은 쏘기 차례에 줄을 서지 않는다 (어려움): 안에 있는 적이 기다리지 않게.
func test_off_screen_archer_does_not_queue() -> void:
	TellTurn.reset()
	var e := _foe(ARCHER, Vector2(_view().end.x + 5.0, _view().get_center().y))
	e.difficulty_mode = 1
	assert_bool(TellTurn.holds(e)).is_true()
	assert_dict(ShotTurns._waits).is_empty()
	assert_dict(TellTurn._asks).is_empty()
	TellTurn.reset()


## 옆·위에서 걸어 들어와 제자리(slot_tolerance)에 선 줄이 정말 쏜다: 영웅이 가만히 있어도 갇히지 않고, 시작한 사람은 모두 몸 가운데가 화면 안 (재검토).
func test_line_that_walked_in_really_shoots() -> void:
	var v := _view()
	for side: Array in [[Vector2(v.end.x + 200.0, v.get_center().y), Vector2.LEFT], [Vector2(v.get_center().x, v.position.y - 200.0), Vector2.DOWN]]:
		var d := FormationData.new()
		d.shape = FormationData.Shape.LINE
		d.count = 4
		d.member = GUNNER
		d.stop_range = 360.0
		var b := FormationBrain.new(d, sp, side[0], side[1])
		var all: Array[Enemy] = []
		var began := {}
		for i in 4:
			var e := _foe(GUNNER, b.slot_point(i))
			b.join(e, i)
			all.append(e)
		for tick in 900:
			b.tick(1.0 / 60.0)
			for e in all:
				if e.attack.state == EnemyAttack.State.WINDUP and not began.has(e):
					began[e] = true
					assert_bool(v.has_point(e.global_position + GUNNER.sprite_offset * EnemySprite.look(e))).is_true()
				if e.attack.state == EnemyAttack.State.READY:
					e.global_position += b.steer(e) / 60.0
				e.attack.tick(1.0 / 60.0, e.global_position, hero)
		assert_int(began.size()).override_failure_message("%s에서 온 줄: 쏜 사람 %d/4" % [side[1], began.size()]).is_greater(2)
		for e in all:
			e.free()


## 보통 (37): 화면 안에 든 궁수는 사거리 바로 안에서 서고 (예전엔 360px까지 다가왔다), 거기서 쏠 수 있다. 어려움은 그대로, 화면 밖이면 보통도 걸어 들어온다.
func test_normal_archer_stands_far_but_in_range() -> void:
	var v := _view()
	var far: float = ARCHER.attack.trigger_range - Enemy.ai_data().shot_far_stand[0]
	hero.global_position = Vector2(v.position.x + 60.0, v.get_center().y)
	var e := _foe(ARCHER, hero.global_position + Vector2(far - 2.0, 0))
	assert_bool(PocketGuard.must_come(e)).is_false()
	e.difficulty_mode = 0
	assert_vector(EnemySteer.chase(e, [])).is_equal(Vector2.ZERO)
	assert_bool(e.attack.begin_windup(e.global_position, hero)).is_true()
	e.attack.cancel()
	e.difficulty_mode = 1
	assert_float(EnemySteer.chase(e, []).x).is_less(-10.0)
	e.difficulty_mode = 0
	e.global_position = Vector2(v.end.x + 5.0, hero.global_position.y)
	hero.global_position.x = v.end.x - far + 20.0
	assert_float(EnemySteer.chase(e, []).x).is_less(-10.0)
