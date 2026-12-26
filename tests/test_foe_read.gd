extends GdUnitTestSuite
## 사람이 알아보게 (메인 12-26, 낱장 foe_moment_32): 움찔은 거의 한꺼번에 멀리 물러나 오래 서 있고 흩어져 돌아온다,
## 호위는 화면 끝에 잘린 채로 안 치고, 북은 화면 안에서만 무리를 부른다.

const SOLDIER := preload("res://data/enemies/waegun_soldier.tres")
const ELITE := preload("res://data/enemies/waegun_elite.tres")
const DRUMMER := preload("res://data/enemies/waegun_drummer.tres")

var player: Player
var sp: EnemySpawner
var now := 100.0
var d: TroopMoraleData


func before_test() -> void:
	BossSim.reset_globals()
	AttackTokens.clear()
	now = 100.0
	EnemyAttack.clock = func() -> float: return now
	d = TroopFlinch.data()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	await get_tree().process_frame
	for c in sp.get_children():
		c.free()
	AttackTokens.clear()
	BossSim.reset_globals()
	GruntSquadData.get_default().mode = 0


func _spawn(data: EnemyData, at: Vector2) -> Enemy:
	var e := sp.spawn_at(data, at)
	e.set_physics_process(false)
	return e


## 영웅을 가운데 둔 카메라. 보이는 반폭·반높이를 돌려준다.
func _camera() -> Vector2:
	var cam: Camera2D = auto_free(Camera2D.new())
	add_child(cam)
	cam.make_current()
	cam.force_update_scroll()
	return sp.view_half()


## 졸병마다 서 있는 시간이 다르고 (흩어져 돌아온다), 늘 못 치는 시간 안이다.
func test_they_stand_apart_but_never_past_the_lock() -> void:
	var lo := INF
	var hi := 0.0
	for i in 13:
		var e := _spawn(SOLDIER, Vector2(100 + 10 * i, -200))
		e.ai_seed = i + 1
		var s := TroopFlinch.stand_of(e, d)
		assert_float(s).is_less_equal(TroopFlinch.lock_of(e, d) + 0.001)
		lo = minf(lo, s)
		hi = maxf(hi, s)
	assert_float((lo + hi) * 0.5).is_equal_approx(d.flinch_anim, 0.01)
	assert_float(hi - lo).is_greater_equal(0.4)


## 방금 경직이 풀린 졸병도, 이미 오래 경직된 졸병도 제 시간만큼 선다. 끝나면 예전처럼 쉰다.
func test_the_stand_is_not_cut_by_the_stagger_cap() -> void:
	for held in [0.0, 0.8]:
		var r := HitReaction.new()
		r.add_stagger(1.0)
		var t := 0.0
		while t < held:
			r.tick(0.05)
			t += 0.05
		r.stand(1.04)
		t = 0.0
		while r.is_staggered() and t < 3.0:
			r.tick(0.05)
			t += 0.05
		assert_float(t).is_equal_approx(1.05, 0.06)
		assert_bool(r.add_stagger(0.3)).is_false()
	var g := HitReaction.new()
	g._stagger_guard = 0.5
	g.stand(0.8)
	assert_bool(g.is_staggered()).is_true()


## 늦은 몸짓은 판 틱으로 센다 (손으로 굴리는 시뮬에서도 돌고), 먼저 사라진 졸병에게는 안 간다.
func test_the_late_gesture_runs_on_fight_ticks() -> void:
	var el := _spawn(ELITE, Vector2(0, -200))
	var near := _spawn(SOLDIER, Vector2(40, -200))
	var far := _spawn(SOLDIER, Vector2(120, -200))
	var gone := _spawn(SOLDIER, Vector2(160, -200))
	el.health.kill()
	assert_float(near.knockback.length()).is_greater(0.0)
	assert_float(far.knockback.length()).is_equal(0.0)
	gone.free()
	for i in 12:
		get_tree().call_group(TickDelay.GROUP, &"tick", 1.0 / 60.0)
	assert_float(far.knockback.length()).is_greater(0.0)
	assert_int(far.find_children("*", "TickDelay", false, false).size()).is_less_equal(1)


## 서 있는 동안 계속 맞아도 상한보다 길게 붙잡히지 않는다.
func test_hits_during_the_stand_do_not_lock_them() -> void:
	var r := HitReaction.new()
	r.stand(1.04)
	var t := 0.0
	while r.is_staggered() and t < 3.0:
		r.add_stagger(0.3)
		r.tick(0.05)
		t += 0.05
	assert_float(t).is_less_equal(1.2)


## 대형 줄의 졸병은 몸짓만 짧게: 예고도 안 풀리고 서지도 않는다.
func test_a_line_keeps_its_beat() -> void:
	var el := _spawn(ELITE, Vector2(0, -200))
	var s := _spawn(SOLDIER, Vector2(60, -200))
	s.formation = FormationBrain.new(FormationData.new(), sp, Vector2.ZERO, Vector2.RIGHT)
	el.health.kill()
	assert_bool(s.reaction.is_staggered()).is_false()
	assert_float(s.reaction.anim_left).is_equal_approx(d.line_anim, 0.01)
	assert_float(s.attack.hold_left).is_equal(0.0)
	s.formation = null


## 둘레 졸병 열둘이 거의 한꺼번에 (0.15초 안, 틀 몇 개 여유) 물러나기 시작한다. 느린 시간에는 함께 느려진다 (처치 멈춤 동안은 안 끝난다).
func test_they_step_back_together() -> void:
	var el := _spawn(ELITE, Vector2(0, -200))
	var all: Array[Enemy] = []
	for i in 12:
		all.append(_spawn(SOLDIER, Vector2(25 * i - 140, -300)))
	el.health.kill()
	Engine.time_scale = 0.05
	await get_tree().create_timer(0.3, true, false, true).timeout
	var still := all.filter(func(e: Enemy) -> bool: return e.knockback == Vector2.ZERO).size()
	Engine.time_scale = 1.0
	assert_int(still).is_greater(0)
	await get_tree().create_timer(d.wave_cap + 0.05).timeout
	for e in all:
		assert_float(e.knockback.length()).is_greater(d.flinch_push * 0.9)
		assert_float(e.knockback.y).is_less(0.0)


func test_the_escort_waits_until_it_is_well_on_screen() -> void:
	var half := _camera()
	var esc := BossEscortData.new()
	var e := _spawn(ELITE, Vector2(half.x - esc.edge + 10.0, 0))
	e.attack._cooldown = 0.0
	e.attack.hold_left = 0.0
	assert_int(FightSense.on_screen(sp, e.global_position)).is_equal(1)
	assert_bool(BossEscort._free(e, sp, esc)).is_false()
	e.global_position.x = half.x - esc.edge - 10.0
	assert_bool(BossEscort._free(e, sp, esc)).is_true()


## 화면 끝의 북은 아무도 안 부르고 (기다리지도 않고) 울린다. 안쪽이면 부른다.
func test_only_a_drummer_you_can_see_calls() -> void:
	var half := _camera()
	var sd := GruntSquadData.get_default()
	for inside in [false, true]:
		var drum := _spawn(DRUMMER, Vector2(half.x - d.call_edge + (-10.0 if inside else 10.0), 0))
		var aura: EnemyAuraData = drum.data.aura.duplicate()
		aura.radius = 2000.0
		drum.set_meta(BeatBuff.META, [BeatBuff.Phase.REST, now, [], 0, false, []])
		var men: Array[Enemy] = []
		for i in 4:
			var e := _spawn(SOLDIER, Vector2(0, -260).rotated((i - 1.5) * 0.25))
			e.attack._cooldown = 0.0
			men.append(e)
		for e in men:
			e._melee_context()
			var to := player.global_position - e.global_position
			e.brain.steer(to.normalized(), to.length())
		GruntTurns.enter(GruntSquads.squad_of(men[0].brain.id), false, sd, now - 5.0)
		BeatBuff.tick(drum, aura)
		var s: Array = drum.get_meta(BeatBuff.META)
		assert_int(int(s[0])).is_equal(BeatBuff.Phase.CUE)
		assert_int((s[5] as Array).size()).override_failure_message("안쪽 %s" % inside).is_equal(int(inside))
		# 안 보이는 북은 어려움에서 다음 무리를 앞당기지도 않는다
		GruntSquads._relay_until = -INF
		now += d.cue_time + 0.01
		BeatBuff.tick(drum, aura)
		assert_float(GruntSquads._relay_until).override_failure_message("안쪽 %s" % inside).is_equal((now + d.rush_time) if inside else -INF)
		for c in sp.get_children():
			c.free()
		BossSim.reset_globals()
		EnemyAttack.clock = func() -> float: return now
