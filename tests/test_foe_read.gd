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


## 둘레 졸병 열둘이 0.2초 안에 모두 물러나기 시작한다.
func test_they_step_back_together() -> void:
	var el := _spawn(ELITE, Vector2(0, -200))
	var all: Array[Enemy] = []
	for i in 12:
		all.append(_spawn(SOLDIER, Vector2(25 * i - 140, -300)))
	el.health.kill()
	await await_millis(260)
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
		for c in sp.get_children():
			c.free()
		BossSim.reset_globals()
		EnemyAttack.clock = func() -> float: return now
