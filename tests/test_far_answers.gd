extends GdUnitTestSuite
## 세종 나안 (12-16): 세종 전장 셋에서 먼 데서 맞은 졸병·방패·궁수가 답한다 (FarAnswers). 가까이서 맞으면 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
var sp: EnemySpawner
var player: Player


func before_test() -> void:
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
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	BossSim.reset_globals()


func _spawn(id: String, at: Vector2, trait_name: String) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.set_physics_process(false)
	e.stage_traits = [load("res://data/enemies/traits/%s.tres" % trait_name) as EnemyTraitData] as Array[EnemyTraitData]
	e.wave_number = 1
	e.difficulty_mode = 0
	return e


func _trait(e: Enemy) -> EnemyTraitData:
	return e.stage_traits[0]


func test_stages_carry_the_three_answers_on_normal() -> void:
	for st in ["gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443"]:
		var theme := load("res://data/stages/%s.tres" % st) as StageTheme
		var ids := theme.grunt_traits.map(func(t: EnemyTraitData) -> StringName: return t.id)
		for n in [&"sejong_far_rush", &"sejong_far_shield", &"sejong_far_duck"]:
			assert_bool(ids.has(n)).override_failure_message("%s lacks %s" % [st, n]).is_true()
	for st in ["hansan_1592", "manchuria_395"]:  # 다른 전장엔 없음
		var theme := load("res://data/stages/%s.tres" % st) as StageTheme
		assert_bool(theme.grunt_traits.any(func(t: EnemyTraitData) -> bool: return String(t.id).begins_with("sejong_far"))).is_false()


func test_rush_only_when_hit_from_far() -> void:
	var near := _spawn("jurchen_soldier", Vector2(0, -200), "sejong_far_rush")
	near.health.damage(1)
	assert_bool(FarAnswers.active(near, _trait(near))).is_false()
	var far := _spawn("jurchen_soldier", Vector2(0, -500), "sejong_far_rush")
	far.health.damage(1)
	assert_bool(FarAnswers.active(far, _trait(far))).is_true()
	assert_float(far.speed_scale()).is_greater(1.5)
	var v := FarAnswers.steer(far, Vector2.ZERO, _trait(far))
	assert_float(v.normalized().dot(Vector2.DOWN)).is_greater(0.99)  # 영웅 쪽으로 곧장


## 졸병 무리의 줄 (GruntSquads): 먼 데서 맞고 내닫는 졸병은 차례를 기다리지 않고, 치고 나면 줄로 돌아간다 (12-25 4군).
func test_a_rushing_one_leaves_the_line_until_it_has_struck() -> void:
	var e := _spawn("fg_soldier", Vector2(0, -500), "sejong_far_rush")
	e.brain.ready_in = 0.0
	EnemySteer.sense(e)
	assert_object(GruntSquads.squad_of(e.brain.id)).is_not_null()
	e.health.damage(1)
	EnemySteer.sense(e)
	assert_object(GruntSquads.squad_of(e.brain.id)).is_null()
	assert_bool(e.brain.on_ring).is_false()
	e.brain.ready_in = 1.8  # 쳤다
	EnemySteer.sense(e)
	assert_object(GruntSquads.squad_of(e.brain.id)).is_not_null()


## 무리 밖에서 내달아 온 졸병이 치면 조용한 것으로 세지 않는다 (GruntTurns.wake).
func test_the_quiet_clock_hears_rushers() -> void:
	var e := _spawn("fg_soldier", Vector2(0, -500), "sejong_far_rush")
	var now := EnemyAttack.now_sec()
	e.brain.ready_in = 0.0
	e.health.damage(1)
	GruntSquads.hush(now - 5.0)
	EnemySteer.sense(e)
	assert_float(GruntSquads.quiet_for(now)).is_greater(4.0)
	e.attack.state = EnemyAttack.State.WINDUP
	EnemySteer.sense(e)
	assert_float(GruntSquads.quiet_for(now)).is_less(0.5)


## 멈춤은 지금 멈춰야 하는지로만 본다: 대장 큰 기술이 남긴 옛 표시(HUSHED)로는 안전장치의 시계가 서지 않는다 (독립 검토 12-26).
func test_the_quiet_clock_ignores_a_stale_hush_mark() -> void:
	var sd: GruntSquadData = GruntSquadData.get_default().duplicate()
	sd.quiet = 99.0  # 시계만 본다 (들이지는 않게)
	var men: Array[Enemy] = []
	for i in 3:  # 셋이 곁에 있어야 시계가 간다
		var e := _spawn("fg_soldier", Vector2(60.0 * i, -250), "sejong_far_rush")
		e.brain.squads = sd
		e.brain.ready_in = 1.8
		men.append(e)
		EnemySteer.sense(e)
	men[0].set_meta(BossHush.HUSHED, true)
	GruntSquads.hush(EnemyAttack.now_sec() - 5.0)
	for e in men:
		EnemySteer.sense(e)
	assert_float(GruntSquads.quiet_for(EnemyAttack.now_sec())).is_greater(4.0)
	SetPieceHush.until_sec = EnemyAttack.now_sec() + 5.0
	EnemySteer.sense(men[1])
	SetPieceHush.reset()
	assert_float(GruntSquads.quiet_for(EnemyAttack.now_sec())).is_less(0.5)


## 줄에서 쏘이는 졸병도 칠 준비가 된 것으로 센다. 들어와 맞고 있는 졸병은 아니다 (차례가 그 졸병을 기다리지 않게).
func test_one_shot_at_in_the_line_still_counts_as_ready() -> void:
	var e := _spawn("fg_soldier", Vector2(0, -300), "sejong_far_rush")
	e.brain.ready_in = 0.0
	e.health.damage(1)
	e.brain.on_ring = true
	EnemySteer.sense(e)
	assert_float((GruntSquads._men[e.brain.id] as GruntSquads.Man).ready_in).is_equal(0.0)
	e.brain.on_ring = false
	EnemySteer.sense(e)
	assert_float((GruntSquads._men[e.brain.id] as GruntSquads.Man).ready_in).is_greater(1.0)


func test_shield_blocks_letters_from_the_front_only() -> void:
	var s := _spawn("fg_shieldman", Vector2(0, -500), "sejong_far_shield")
	assert_bool(FarAnswers.shield_blocks(s, Vector2.UP)).is_false()  # 답 전엔 안 막음
	s.health.damage(1)
	assert_bool(FarAnswers.shield_blocks(s, Vector2.UP)).is_true()  # 영웅(아래)에서 위로 오는 글자 = 앞
	assert_bool(FarAnswers.shield_blocks(s, Vector2.DOWN)).is_false()  # 뒤에서 오면 안 막음
	assert_bool(FarAnswers.shield_blocks(s, Vector2.RIGHT)).is_false()  # 옆도


func test_duck_spreads_neighbours_sideways() -> void:
	var a := _spawn("jurchen_archer", Vector2(0, -500), "sejong_far_duck")
	var b := _spawn("jurchen_archer", Vector2(100, -500), "sejong_far_duck")
	a.health.damage(1)
	assert_bool(FarAnswers.active(a, _trait(a))).is_true()
	assert_bool(FarAnswers.active(b, _trait(b))).is_true()  # 곁도 함께
	var v := FarAnswers.steer(a, Vector2.DOWN * 100.0, _trait(a))
	assert_float(absf(v.normalized().dot(Vector2.DOWN))).is_less(0.5)  # 옆으로


func test_answer_rests_after_it_ends() -> void:
	var e := _spawn("jurchen_soldier", Vector2(0, -500), "sejong_far_rush")
	var t := _trait(e)
	e.set_meta(FarAnswers.AT, EnemyAttack.now_sec() - t.answer_time - 0.1)  # 막 끝남
	assert_bool(FarAnswers.ready(e, t)).is_false()
	e.set_meta(FarAnswers.AT, EnemyAttack.now_sec() - t.answer_time - t.answer_cooldown - 0.1)
	assert_bool(FarAnswers.ready(e, t)).is_true()


func test_answer_does_not_restart_while_active() -> void:
	var e := _spawn("jurchen_soldier", Vector2(0, -500), "sejong_far_rush")
	e.health.damage(1)
	var t0 := float(e.get_meta(FarAnswers.AT))
	e.health.damage(1)
	assert_float(float(e.get_meta(FarAnswers.AT))).is_equal(t0)
