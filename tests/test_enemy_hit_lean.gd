extends GdUnitTestSuite
## 적장이 맞을 때 몸이 칼 가는 쪽으로 (사용자 12-23 "왼쪽을 맞으면 오른쪽으로 흔들, 휘청·기꺾, 스킬·평타에 따라, 무작위 말고 방향·강도에 맞게").
## 그림만: 자리·공격 박자·체력은 그대로. 잡몹은 날아가는 쪽만 (거리·시간 그대로).

const DT := 1.0 / 60.0
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SHIMAZU := preload("res://data/enemies/noryang_shimazu.tres")
const TRASH := preload("res://data/enemies/chaser.tres")
const BLADES := ["yi_sun_sin", "gwanggaeto", "shin_saimdang"]

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	GameTime.reset_all()
	HitBlow.clear()
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 100)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	sp.target = player
	sp.horde_enabled = false
	add_child(sp)
	sp.set_physics_process(false)


func after_test() -> void:
	HitBlow.clear()
	GameTime.reset_all()


func _d() -> HitLeanData:
	return HitLeanData.get_default()


func _spawn(d: EnemyData) -> Enemy:
	var e: Enemy = sp.spawn_at(d, Vector2.ZERO)
	e.set_physics_process(false)
	e.phase_invuln = 0.0
	return e


## 한 대: 영웅은 아래(0,100)에, 적은 위(0,0)에. side = 치는 쪽에서 본 칼 (1 = 왼쪽 → 오른쪽).
func _hit(e: Enemy, side: int, power: int = HitReaction.Power.LIGHT, dmg: int = 20) -> void:
	HitBlow.set_side(side)
	e.hit_power = power
	e.health.damage(dmg)
	e.hit_power = HitReaction.Power.LIGHT
	HitBlow.clear()


func _peak(e: Enemy, seconds: float = 0.4) -> Vector2:
	var best := e.reaction.lean.value()
	var t := 0.0
	while t < seconds:
		t += DT
		e.reaction.tick(DT)
		if e.reaction.lean.value().length() > best.length():
			best = e.reaction.lean.value()
	return best


## 네 영웅의 연타: 1타와 2타가 서로 반대쪽이면 대장 몸도 반대로. 세종은 글자가 날아가는 쪽.
func test_combo_steps_lean_the_way_the_blade_goes() -> void:
	for id: String in BLADES:
		var a: BasicAttackData = (load("res://data/heroes/%s.tres" % id) as HeroData).attack
		assert_int(a.step_blows.size()).override_failure_message(id).is_greater_equal(3)
		var sides := []
		for s in [1, 2, 3]:
			sides.append(HitBlow.of_step(a, s))
		assert_bool(sides.has(1) and sides.has(-1) or sides.has(HitBlow.DOWN)).override_failure_message("%s %s" % [id, sides]).is_true()
	var e := _spawn(SHIMAZU)
	_hit(e, 1)
	var right := _peak(e)
	_hit(e, -1)
	var left := _peak(e)
	# 영웅이 위를 보고 침: 왼쪽 → 오른쪽 칼 = 화면 오른쪽으로
	assert_float(right.x).is_greater(0.02)
	assert_float(left.x).is_less(-0.02)
	HitBlow.set_flight(Vector2.RIGHT)
	e.health.damage(20)
	HitBlow.clear()
	assert_float(_peak(e).x).is_greater(0.02)


func test_strength_climbs_with_state_and_power() -> void:
	var e := _spawn(SHIMAZU)
	_hit(e, 1)
	var armor := _peak(e, 1.0).length()
	_hit(e, 1, HitReaction.Power.BIG)
	var armor_big := _peak(e, 1.0).length()
	BossBreak.open(e)
	_hit(e, 1)
	var stagger := _peak(e, 1.0).length()
	assert_float(armor).is_greater(0.0)
	assert_float(armor_big).is_greater(armor * 1.3)
	assert_float(stagger).is_greater(armor_big)
	assert_float(rad_to_deg(armor)).is_less_equal(4.5)
	BigBeatCueView.dismiss(e)


func test_invulnerable_does_not_lean() -> void:
	var e := _spawn(SHIMAZU)
	e.phase_invuln = 2.0
	EnemyDamage.update_mult(e)
	_hit(e, 1, HitReaction.Power.BIG)
	assert_bool(e.reaction.lean == null or not e.reaction.lean.active()).is_true()


## 그림만: 자리·속도·공격 상태·남은 예고가 그대로.
func test_boss_body_and_timing_do_not_change() -> void:
	var e := _spawn(SHIMAZU)
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	e.attack.begin_windup(e.global_position, player)
	var left := e.attack.windup_left()
	var at := e.global_position
	for i in 6:
		_hit(e, 1 if i % 2 == 0 else -1, HitReaction.Power.BIG)
		e.reaction.tick(DT)
	assert_vector(e.global_position).is_equal(at)
	assert_vector(e.knockback).is_equal(Vector2.ZERO)
	assert_int(e.attack.state).is_equal(EnemyAttack.State.WINDUP)
	assert_float(e.attack.windup_left()).is_equal(left)
	assert_vector(e.reaction.lean.step()).is_equal(Vector2.ZERO)  # 예고 중엔 발(그림)도 제자리
	assert_float(rad_to_deg(_peak(e).length())).is_less_equal(_d().armor.big_deg * _d().busy_mult + 0.01)


## 빠른 연타: 지금 자세에서 이어지고 (한 걸음에 확 튀지 않음) 상한을 안 넘는다.
func test_fast_hits_blend_and_stay_under_the_cap() -> void:
	var l := HitLean.new()
	var d := _d()
	var row := d.groggy
	var last := Vector2.ZERO
	var cap := deg_to_rad(d.cap_deg)
	var seen := {}
	for i in 60:
		if i % 4 == 0:
			l.hit(Vector2.RIGHT if (i / 4) % 2 == 0 else Vector2.LEFT, row, true, 1.0, false, d)
			assert_float(l.value().distance_to(last)).is_less_equal(deg_to_rad(row.big_deg) * 2.0 * d.snap + 0.001)
		l.tick(DT)
		last = l.value()
		seen[signf(last.x)] = true
		assert_float(last.length()).is_less_equal(cap + 0.0001)
	assert_int(seen.size()).is_greater_equal(2)  # 왼쪽–오른쪽이 읽힌다
	for i in 120:
		l.tick(DT)
	assert_bool(l.active()).is_false()
	assert_vector(l.value()).is_equal(Vector2.ZERO)


## 넘어가 있는 동안 예고가 시작되면 곧 줄고 발(그림)은 제자리 (독립 검토 12-23).
func test_a_lean_already_playing_hushes_when_a_windup_starts() -> void:
	var e := _spawn(SHIMAZU)
	_hit(e, 1, HitReaction.Power.BIG)
	e.reaction.tick(DT * 3)
	var before := e.reaction.lean.value().length()
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	e.attack.begin_windup(e.global_position, player)
	for i in 8:
		EnemyHitLean.apply(e)
	assert_float(e.reaction.lean.value().length()).is_less(before * 0.4)
	assert_vector(e.reaction.lean.step()).is_equal(Vector2.ZERO)


## 피하기 성공 움찔도 무적이면 없다. 광폭 멈춤·물러남에 바로 선다.
func test_parry_on_invulnerable_and_clear() -> void:
	var e := _spawn(SHIMAZU)
	e.phase_invuln = 1.0
	EnemyHits.parry_stagger(e, 0.3, 0.0, player.global_position)
	assert_bool(e.reaction.lean == null).is_true()
	e.phase_invuln = 0.0
	EnemyDamage.update_mult(e)
	_hit(e, 1)
	EnemyHitLean.clear(e)
	assert_bool(e.reaction.lean == null).is_true()


## 잡몹을 치는 쪽으로 되던지지 않고, 내려치는 기술은 날리는 쪽을 안 바꾼다.
func test_flight_never_throws_trash_back_and_down_keeps_the_burst() -> void:
	HitBlow.set_flight(Vector2.DOWN)
	assert_float(HitBlow.body_dir(Vector2.UP, 0.5).y).is_less(0.0)
	HitBlow.clear()
	var e := _spawn(TRASH)
	HitBlow.set_side(HitBlow.DOWN)
	e.launch.start(Vector2(0.5, -1.0), 100.0)
	HitBlow.bend_launch(e, player.global_position)
	assert_vector(e.launch.dir()).is_equal_approx(Vector2(0.5, -1.0).normalized(), Vector2.ONE * 0.001)


func test_down_blow_dips_and_giants_move_less() -> void:
	var l := HitLean.new()
	l.hit(Vector2.UP, _d().stagger, false, 1.0, true, _d())
	l.tick(DT * 4)
	assert_float(l.dip()).is_greater(0.05)
	assert_float(_d().giant_deg).is_less(1.0)
	assert_float(_d().giant_time).is_greater(1.0)


## 잡몹: 날아가는 쪽만 칼 쪽으로 섞이고, 거리·시간은 같다.
func test_trash_flies_toward_the_blade_same_distance() -> void:
	var got := []
	for side: int in [0, 1, -1]:
		var e := _spawn(TRASH)
		HitBlow.set_side(side)
		ComboSteps.launch(e, (e.global_position - player.global_position).normalized(), 200.0)
		HitBlow.bend_launch(e, player.global_position)
		HitBlow.clear()
		var pos := Vector2.ZERO
		var t := 0.0
		while e.launch.active() and t < 3.0:
			t += DT
			pos += e.launch.tick(DT) * DT
		got.append([pos, t])
	assert_float((got[0][0] as Vector2).x).is_equal_approx(0.0, 0.5)
	assert_float((got[1][0] as Vector2).x).is_greater(30.0)
	assert_float((got[2][0] as Vector2).x).is_less(-30.0)
	for g in got:
		assert_float((g[0] as Vector2).length()).is_equal_approx((got[0][0] as Vector2).length(), 1.0)
		assert_float(g[1]).is_equal(got[0][1])


func test_trash_has_no_lean_object_and_bosses_do() -> void:
	var t := _spawn(TRASH)
	_hit(t, 1)
	assert_object(t.reaction.lean).is_null()
	var e := _spawn(SHIMAZU)
	_hit(e, 1)
	assert_object(e.reaction.lean).is_not_null()
