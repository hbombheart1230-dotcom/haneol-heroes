extends GdUnitTestSuite
## 세종·사임당 2·3장 중간 우두머리 열둘 '한 수' (sejong_saimdang_2_3_mid_moves.md). 시계는 시험 시계(EnemyAttack.clock)로 돌린다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var sp: EnemySpawner
var player: Player
var t_now := 100.0


func before_test() -> void:
	t_now = 100.0
	EnemyAttack.clock = func() -> float: return t_now
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/sejong.tres")
	add_child(player)
	player.set_physics_process(false)
	player.health.max = 100
	player.health.current = 100
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	sp.difficulty_mode = 2  # 지옥: 영웅 읽기·아군과 합 모두 켜짐 (보통 압박 판은 test_move_tier)
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


func _spawn(id: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	return e


func _step(e: Enemy, seconds: float) -> bool:
	var t := 0.0
	while t < seconds:
		t_now += DT
		e._physics_process(DT)
		if e.attack.state == EnemyAttack.State.WINDUP:
			return true
		t += DT
	return false


func test_tags() -> void:
	assert_bool("attach" in (load("res://data/heroes/sejong.tres") as HeroData).kit.tap.counter_tags).is_true()
	var sa := (load("res://data/heroes/shin_saimdang.tres") as HeroData).kit.tap
	assert_bool("attach" in sa.counter_tags and "summon" in sa.counter_tags).is_true()
	assert_bool("big" in (load("res://data/heroes/yi_sun_sin.tres") as HeroData).kit.charge.counter_tags).is_true()  # 칼바람 (제자리, 탄 아님)
	assert_bool("shot" in (load("res://data/heroes/yi_sun_sin_haeil_wave.tres") as SkillDef).counter_tags).is_true()  # 원정 도움 물결


## 대마도 녹슨 낭인: 붙는 기술이 0.5초 넘게 붙어 있으면 돌진.
func test_ronin_rushes_when_attached() -> void:
	var e := _spawn("tsushima_ronin", Vector2(0, -350))
	player.global_position = Vector2(0, 0)
	e.attack.set("_cooldown", 2.0)
	var tap := player.hero.kit.tap
	var t := 0.0
	var started := false
	while t < 1.2 and not started:
		HeroCues.note_attach(e, tap)
		started = _step(e, DT)
		t += DT
	assert_bool(started).is_true()
	assert_float(t).is_greater(0.45)
	assert_int(e.attack.data.kind).is_equal(EnemyAttackData.Kind.CHARGE)
	e.attack.cancel()


## 대마도 신호 쇠뇌: 영웅이 2.5초 넘게 한 자리 → 그 자리 둘레 원.
func test_crossbow_flares_camping_hero() -> void:
	var e := _spawn("tsushima_crossbow", Vector2(0, -400))
	player.global_position = Vector2(0, 0)
	e.attack.set("_cooldown", 9.0)
	assert_bool(_step(e, 2.0)).is_false()
	assert_bool(_step(e, 1.5)).is_true()
	assert_int(e.attack.data.marks.count).is_equal(3)
	e.attack.cancel()


## 대마도 모래바람: 둘레 안 아군은 300 밖에서 겨눔 안 됨, 다가가면 됨, 둘레를 나오면 곧 풀림.
func test_sand_veil() -> void:
	var sand := _spawn("tsushima_sand", Vector2(0, -500))
	var s := _spawn("waegun_soldier", Vector2(80, -500))
	AuraTricks.tick(sand, sand.data.aura)
	assert_bool(AuraTricks.hides(s, Vector2(0, 0))).is_true()  # 500 떨어짐
	assert_bool(AuraTricks.hides(s, Vector2(0, -300))).is_false()  # 200
	assert_object(RangedAim.pick([s], Vector2(0, 0), 800.0, Vector2.UP, 0.0)).is_null()
	s.global_position = Vector2(600, -500)  # 둘레 밖
	t_now += 0.3
	assert_bool(AuraTricks.hides(s, Vector2(0, 0))).is_false()


## 4군 6진 기마: 빗나간 돌진 → 되돌아 돌진 (12-08부터 데이터 이어치기 follow_up + follow_if_evaded — test_move_tier가 데이터를 봄).
func test_rider_returns_after_miss() -> void:
	var e := _spawn("fg_rider", Vector2(0, -300))
	var charge: EnemyAttackData = null
	for a: EnemyAttackData in e.data.patterns:
		if a.kind == EnemyAttackData.Kind.CHARGE:
			charge = a
	assert_object(charge.follow_up).is_not_null()
	assert_bool(charge.follow_if_evaded).is_true()


## 4군 6진 털가죽 궁수: 느려짐이 풀리는 순간 바로 겨눔.
func test_archer_pays_back_after_slow() -> void:
	var e := _spawn("fg_archer", Vector2(0, -350))
	player.global_position = Vector2(0, 0)
	e.attack.set("_cooldown", 5.0)
	e.slow(0.5, 0.3)
	assert_bool(_step(e, 0.2)).is_false()
	assert_bool(_step(e, 0.7)).is_true()
	assert_object(e.attack.data).is_same(e.data.behaviour.unslow_answer)
	e.attack.cancel()


## 4군 6진 몰이꾼: 둘레 안·영웅 300 안 졸병은 서로 70 떨어짐, 벗어나면 되돌림.
func test_driver_spreads() -> void:
	var d := _spawn("fg_driver", Vector2(0, -150))
	var s := _spawn("waegun_soldier", Vector2(50, -100))
	var base := s.separation_radius
	player.global_position = Vector2(0, 0)
	AuraTricks.tick(d, d.data.aura)
	assert_float(s.separation_radius).is_equal(70.0)
	s.global_position = Vector2(0, -900)
	AuraTricks.tick(d, d.data.aura)
	assert_float(s.separation_radius).is_equal(base)


## 초충도2 창 개구리: 벽 120 안에 1.5초 → 영웅 뒤 벽 쪽으로 뛰어듦.
func test_frog_leaps_behind_wall_hugger() -> void:
	player.walk_area = PackedVector2Array([Vector2(-500, -800), Vector2(500, -800), Vector2(500, 100), Vector2(-500, 100)])
	player.global_position = Vector2(0, 30)  # 아래 가장자리 70
	var e := _spawn("cc2_frog", Vector2(0, -400))
	e.attack.set("_cooldown", 9.0)
	assert_bool(_step(e, 1.0)).is_false()
	assert_bool(_step(e, 1.5)).is_true()
	assert_bool(e.attack.data.land_behind).is_true()
	assert_float(e.attack.target_point.y).is_greater(60.0)  # 영웅(30)보다 벽 쪽
	assert_float(e.attack.target_point.y).is_less_equal(100.0)  # 걸을 수 있는 곳 안
	for i in 40:  # 그림자가 그 자리로 미끄러지고, 예고 자리도 따라간다 (되돌아가지 않음)
		t_now += DT
		e._physics_process(DT)
	assert_float(e.global_position.y).is_greater(30.0)
	assert_float(e.attack.target_point.distance_to(e.global_position)).is_less(1.0)
	e.attack.cancel()


## 초충도2 두꺼비: 둘레 안 벌레 둘이면 혀 → 0.8초 뒤 하나 사라짐.
func test_toad_eats_bug() -> void:
	var toad := _spawn("cc2_toad", Vector2.ZERO)
	var bugs: Array = []
	for i in 2:
		var b: Node2D = auto_free(Node2D.new())
		b.add_to_group(CritterSkill.GROUP)
		add_child(b)
		b.global_position = Vector2(60 + 30 * i, 0)
		bugs.append(b)
	AuraTricks.tick(toad, toad.data.aura)
	assert_bool(toad.has_meta(AuraTricks.TONGUE)).is_true()
	t_now += 0.9
	AuraTricks.tick(toad, toad.data.aura)
	assert_int(bugs.filter(func(b: Node2D) -> bool: return b.is_queued_for_deletion()).size()).is_equal(1)


## 묵포도도 괴물: 쉬는 동안 영웅과 지킬 아군 사이로.
func test_beast_guards_ally() -> void:
	var frog := _spawn("mk_frog", Vector2(0, -500))
	var b := _spawn("mk_beast", Vector2(300, -100))
	player.global_position = Vector2(0, 0)
	b.brain.ready_in = 2.0
	var g := EnemySteer.guard_goal(b)
	assert_vector(g).is_equal_approx(Vector2(0, -225), Vector2(1, 1))
	b.brain.ready_in = 0.1
	assert_vector(EnemySteer.guard_goal(b)).is_equal(Vector2.INF)
	frog.queue_free()


## 묵포도도 비 개구리: 장막 안에 든 영웅 투사체는 지워진다, 밖은 그대로, 4초 뒤 걷힘.
func test_rain_curtain_erases_shots() -> void:
	var c := RainCurtain.spawn(self, Vector2.ZERO, 140.0, 4.0)
	var inside: Projectile = Projectile.new()
	var outside: Projectile = Projectile.new()
	inside.set_physics_process(false)
	outside.set_physics_process(false)
	add_child(inside)
	add_child(outside)
	inside.global_position = Vector2(300, 0)  # 밖에서 날아와
	outside.global_position = Vector2(400, 0)
	c._physics_process(DT)
	inside.global_position = Vector2(50, 0)  # 장막에 든다
	c._physics_process(DT)
	assert_bool(inside.is_queued_for_deletion()).is_true()
	assert_bool(outside.is_queued_for_deletion()).is_false()
	var born: Projectile = Projectile.new()  # 장막 안에서 쏜 것은 지우지 않는다
	born.set_physics_process(false)
	add_child(born)
	born.global_position = Vector2(20, 0)
	c._physics_process(DT)
	c._physics_process(DT)
	assert_bool(born.is_queued_for_deletion()).is_false()
	born.free()
	c._physics_process(4.1)
	assert_bool(c.is_queued_for_deletion()).is_true()
	outside.free()


## 데이터: 넷 전장 무리·정예, 묶음 (보통 0, 제어 전장마다 1, 예고 0.8 이상).
func test_data_and_pools() -> void:
	for st in ["tsushima_1419", "four_garrisons_1443", "chochungdo2_garden", "mukpodo_garden"]:
		var theme := load("res://data/stages/%s.tres" % st) as StageTheme
		var controls := 0
		var n := 0
		for w: WaveData in theme.waves.waves:
			for d: EnemyData in w.elite_group:
				n += 1
				var pool := d.boss_feel.draw_pool
				assert_int(BossDraw.draws_for(pool, 1)).is_equal(0)
				for s: EnemyAttackData in pool.skills:
					assert_float(s.windup).is_greater_equal(0.8)
					if "control" in s.draw_tags:
						controls += 1
		assert_int(n).override_failure_message(st).is_equal(3)
		assert_int(controls).override_failure_message(st).is_equal(1)
	assert_bool((load("res://data/enemies/mk_squirrel.tres") as EnemyData).aura.dodge_counter).is_true()
	assert_object((load("res://data/enemies/cc2_mantis.tres") as EnemyData).behaviour.finisher_answer).is_not_null()
	assert_int((load("res://data/enemies/cc2_mantis.tres") as EnemyData).behaviour.style).is_equal(EnemyBehaviourData.Style.AMBUSH)
