extends GdUnitTestSuite
## 광개토 2번 벽력돌파: 끌린 적이 내려앉은 뒤 천둥 (사용자 시험판 8 "당기는 순간 다 죽어서 잘 안 보임", ThunderTrailSkill.wait_landing).
## 꺼져 있으면 예전대로 delay초에 친다. 켜면 끌기(big_push_hold + big_push_time)가 끝난 뒤, 내려앉는 순간 land_hold초 묶고 land_gap초 뒤.

const GW := preload("res://data/heroes/gwanggaeto.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const CHASER := preload("res://data/enemies/chaser.tres")
const DT := 1.0 / 60.0

var player: Player
var enemies: Array = []
var ctx: SkillContext


func before_test() -> void:
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = GW
	add_child(player)
	player.global_position = Vector2(300, 0)
	ctx = SkillContext.new()
	ctx.player = player
	ctx.world = self
	ctx.hit_stop_enabled = false
	ctx.enemy_source = func() -> Array: return enemies


func after_test() -> void:
	for c in get_children():
		if c is WaveRake or c is DamageZone:
			remove_child(c)
			c.free()
	EnemyAttack.active_windups = 0


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = CHASER
	add_child(auto_free(e))
	e.health.max = 9999
	e.health.current = 9999
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


func _skill(wait: bool, hold: float, gap: float) -> ThunderTrailSkill:
	var s := (GW.kit.dash as ThunderTrailSkill).duplicate() as ThunderTrailSkill
	s.wait_landing = wait
	s.land_hold = hold
	s.land_gap = gap
	s.beats = 1
	return s


## 시전 뒤 천둥이 처음 맞힐 때까지 (초).
func _first_hit(run: SkillRun) -> float:
	var t := 0.0
	while t < 2.0 and run.hits == 0:
		t += DT
		run.tick(DT)
	return t


func test_off_hits_at_delay_as_before() -> void:
	_enemy_at(Vector2(150, 50))  # 끌리지만 (길에서 1px 넘게) 손으로 안 굴려도 천둥 폭 안
	var s := _skill(false, 0.0, 0.0)
	player.global_position = Vector2(300, 0)
	var run := s.cast(ctx, 0.0)
	assert_float(_first_hit(run)).is_equal_approx(s.delay, DT * 1.5)


func test_wait_landing_hits_after_the_pull_ends_plus_gap() -> void:
	_enemy_at(Vector2(150, 50))  # 끌리지만 (길에서 1px 넘게) 손으로 안 굴려도 천둥 폭 안
	var s := _skill(true, 0.0, 0.12)
	var run := s.cast(ctx, 0.0)
	var f := Feedback.feel_data()
	assert_float(_first_hit(run)).is_equal_approx(f.big_push_hold + f.big_push_time + 0.12, DT * 1.5)


func test_hold_freezes_the_landed_enemies_before_the_thunder() -> void:
	var e := _enemy_at(Vector2(150, 50))  # 끌리지만 (길에서 1px 넘게) 손으로 안 굴려도 천둥 폭 안
	var s := _skill(true, 0.22, 0.0)
	var run := s.cast(ctx, 0.0)
	var f := Feedback.feel_data()
	var land := f.big_push_hold + f.big_push_time
	var t := 0.0
	while t < land + DT * 0.5:
		t += DT
		run.tick(DT)
	assert_bool(e.is_frozen()).override_failure_message("내려앉은 적이 묶이지 않음").is_true()
	assert_int(run.hits).is_equal(0)  # 아직 천둥 전
	assert_float(t + _first_hit(run)).is_equal_approx(land + 0.22, DT * 2.5)


func test_nothing_pulled_keeps_the_old_delay() -> void:
	_enemy_at(Vector2(150, 0))  # 이미 길 위 (끌 것이 없음)
	var s := _skill(true, 0.22, 0.12)
	var run := s.cast(ctx, 0.0)
	assert_float(_first_hit(run)).is_equal_approx(s.delay, DT * 1.5)


## 사용자 결정 (시험판 9): 안 나 — 내려앉는 순간 0.22초 묶음 + 먹 고리 110 + 0.06초 멈춤 → 천둥.
func test_hero_data_uses_option_b() -> void:
	var s := GW.kit.dash as ThunderTrailSkill
	assert_bool(s.wait_landing).is_true()
	assert_float(s.land_hold).is_equal_approx(0.22, 0.001)
	assert_float(s.land_gap).is_equal_approx(0.0, 0.001)
	assert_float(s.land_ring).is_equal(0.0)  # 둥근 먹 고리 뺌: 2번은 줄 (12-09, test_gw_line_stamp)
	assert_float(s.land_stop).is_equal_approx(0.06, 0.001)


## 적 물리를 실제로 굴린다 (끌림 EnemyLaunch·묶임 풀림 EnemyHalt.tick_freeze까지): 실제로 내려앉은 뒤 묶고, 천둥 뒤 묶임이 풀린다.
func test_real_landing_then_hold_then_release() -> void:
	await get_tree().physics_frame
	var e := _enemy_at(Vector2(150, 120))
	var s := _skill(true, 0.22, 0.0)
	var run := s.cast(ctx, 0.0)
	assert_bool(e.launch.active()).is_true()  # 끌리는 중
	var landed_at := -1.0
	var hit_at := -1.0
	var t := 0.0
	while t < 1.5:
		t += DT
		e._physics_process(DT)
		run.tick(DT)
		if landed_at < 0.0 and not e.launch.active():
			landed_at = t
		if hit_at < 0.0 and run.hits > 0:
			hit_at = t
			assert_bool(e.is_frozen()).override_failure_message("천둥 순간엔 묶여 있어야").is_true()
		if hit_at >= 0.0 and t > hit_at + 0.3:
			break
	assert_float(landed_at).is_greater(0.0)
	assert_float(hit_at).is_greater_equal(landed_at)  # 내려앉은 뒤에 친다
	assert_float(absf(e.global_position.y)).is_less(s.width * 0.5)  # 길 위로 모였다
	assert_bool(e.is_frozen()).override_failure_message("묶임이 풀리지 않음").is_false()


## 구역 넘기(SkillCaster.cancel_runs → run.cancel): 아직 안 친 천둥·묶기를 버린다 (넘은 뒤 묶거나 치지 않게).
func test_cancel_before_the_thunder_drops_hold_and_thunder() -> void:
	await get_tree().physics_frame
	var e := _enemy_at(Vector2(150, 120))
	var s := _skill(true, 0.22, 0.0)
	var run := s.cast(ctx, 0.0)
	for i in 12:
		e._physics_process(DT)
		run.tick(DT)
	assert_bool(run.cancel()).is_true()
	assert_bool(run.cancelled).is_true()
	for i in 60:
		e._physics_process(DT)
		run.tick(DT)
		assert_bool(e.is_frozen()).is_false()
	assert_int(run.hits).is_equal(0)
	assert_int(e.health.current).is_equal(e.health.max)


## 영웅이 쓰러지면 남은 천둥·묶기를 버린다.
func test_hero_death_drops_hold_and_thunder() -> void:
	await get_tree().physics_frame
	var e := _enemy_at(Vector2(150, 120))
	var s := _skill(true, 0.22, 0.0)
	var run := s.cast(ctx, 0.0)
	for i in 6:
		e._physics_process(DT)
		run.tick(DT)
	player.health.kill()
	for i in 60:
		e._physics_process(DT)
		run.tick(DT)
		assert_bool(e.is_frozen()).is_false()
	assert_bool(run.cancelled).is_true()
	assert_int(run.hits).is_equal(0)
	assert_int(e.health.current).is_equal(e.health.max)  # 피해 0


## 내려앉아 묶인 뒤(천둥 전) 구역 넘기로 그만둬도: 천둥은 없고, 이미 걸린 묶임은 정상대로 풀린다.
func test_cancel_after_landing_hold_still_releases() -> void:
	await get_tree().physics_frame
	var e := _enemy_at(Vector2(150, 120))
	var s := _skill(true, 0.22, 0.0)
	var run := s.cast(ctx, 0.0)
	var t := 0.0
	while t < 1.0 and not e.is_frozen():
		t += DT
		e._physics_process(DT)
		run.tick(DT)
	assert_bool(e.is_frozen()).override_failure_message("내려앉아 묶이지 않음").is_true()
	assert_int(run.hits).is_equal(0)
	assert_bool(run.cancel()).is_true()
	for i in int((s.land_hold + 0.15) / DT):
		e._physics_process(DT)
		run.tick(DT)
	assert_bool(e.is_frozen()).override_failure_message("묶임이 풀리지 않음").is_false()
	assert_int(run.hits).is_equal(0)
	assert_int(e.health.current).is_equal(e.health.max)
