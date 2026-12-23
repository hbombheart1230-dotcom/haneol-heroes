extends GdUnitTestSuite
## 적장이 맞을 때 몸이 칼 가는 쪽으로 (사용자 12-23 "왼쪽을 맞으면 오른쪽으로 흔들, 휘청·기꺾, 스킬·평타에 따라, 무작위 말고 방향·강도에 맞게").
## 그림만: 자리·공격 박자·체력은 그대로. 잡몹은 쓰러진 그림이 가는 쪽만.

const DT := 1.0 / 60.0
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const SHIMAZU := preload("res://data/enemies/noryang_shimazu.tres")
const TRASH := preload("res://data/enemies/chaser.tres")
const BLADES := ["yi_sun_sin", "gwanggaeto", "shin_saimdang"]

var player: Player
var sp: EnemySpawner


func before_test() -> void:
	BossSim.reset_globals()  # 앞 스위트가 남긴 시계·예고 수가 있으면 예고를 못 걸거나 기울기 시간이 어긋남 (12-24, 같은 목록에서만 빨강)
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
	GameTime.reset_all()
	Engine.time_scale = 1.0  # 앞 스위트(test_boss_debuff)가 남긴 느려짐을 풀고
	await get_tree().physics_frame  # 물리 delta는 지난 물리 틱 값이라 한 틱 돌려야 1/60이 된다 (빨강 때 0.00083)
	await get_tree().physics_frame
	for i in 8:
		EnemyHitLean.apply(e)
	assert_float(e.reaction.lean.value().length()).override_failure_message("기울기 %.4f → %.4f · delta %.5f · 배율 %.2f · 예고 %d" % [before, e.reaction.lean.value().length(), e.get_physics_process_delta_time(), Engine.time_scale, e.attack.state]).is_less(before * 0.4)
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


func test_down_blow_dips_and_giants_move_less() -> void:
	var l := HitLean.new()
	l.hit(Vector2.UP, _d().stagger, false, 1.0, true, _d())
	l.tick(DT * 4)
	assert_float(l.dip()).is_greater(0.05)
	assert_float(_d().giant_deg).is_less(1.0)
	assert_float(_d().giant_time).is_greater(1.0)


## 졸병 여럿을 몇 초 치고 날리는 동안 산 적의 자리: 칼 쪽을 알든 모르든 똑같다 (그림만, 메인 12-23).
func _trash_positions(blades: bool) -> PackedVector2Array:
	var es: Array[Enemy] = []
	for i in 6:
		var e: Enemy = sp.spawn_at(TRASH, Vector2(-150 + i * 60, -40 * (i % 2)))
		e.set_physics_process(false)
		e.ai_seed = i
		e.health.max = 5000
		e.health.current = 5000
		es.append(e)
	var out := PackedVector2Array()
	for t in 180:
		if t % 15 == 0:
			for k in es.size():
				var side: int = [1, -1, 2][(t / 15 + k) % 3] if blades else 0
				HitBlow.set_side(side, player.global_position)
				es[k].hit_power = HitReaction.Power.BIG if t % 45 == 0 else HitReaction.Power.LIGHT
				es[k].heavy_pending = t % 30 == 0
				es[k].health.damage(20)
				ComboSteps.push(es[k], player.global_position, 240.0, false, BasicAttackData.new())
				if t % 45 == 0:
					ComboSteps.launch(es[k], (es[k].global_position - player.global_position).normalized(), 120.0)
				es[k].heavy_pending = false
				es[k].hit_power = HitReaction.Power.LIGHT
				HitBlow.clear()
		for e in es:
			e.reaction.tick(DT)
			EnemyHalt.drift(e, DT)
			out.append(e.global_position)
	for e in es:
		e.free()
	return out


func test_living_trash_moves_exactly_as_without_blade_sides() -> void:
	var plain := _trash_positions(false)
	var blade := _trash_positions(true)
	assert_int(plain.size()).is_equal(180 * 6)
	assert_float(plain[-1].distance_to(plain[5])).is_greater(20.0)  # 정말 밀렸다
	assert_bool(plain == blade).is_true()


## 쓰러진 잡몹 그림만 칼 쪽으로. 산 적·적장은 영웅 반대쪽.
func test_only_the_corpse_picture_follows_the_blade() -> void:
	var e := _spawn(TRASH)
	_hit(e, 1)
	assert_float(e.last_hit_dir().x).is_equal_approx(0.0, 0.001)
	HitBlow.set_side(1, player.global_position)
	assert_float(HitBlow.corpse_dir(e).x).is_greater(0.3)
	HitBlow.set_flight(Vector2.DOWN)
	assert_float(HitBlow.body_dir(Vector2.UP, 0.5).y).is_less(0.0)  # 영웅 쪽으로 되던지지 않는다
	HitBlow.clear()
	assert_vector(HitBlow.corpse_dir(e)).is_equal(e.last_hit_dir())


## 이어진 피해: 옆 적에게 번진 것(번짐·옮겨붙음)과 나중 피해(메아리·터짐·바닥)는 칼 쪽을 물려받지 않고 영웅 반대쪽 (통합 검토 12-23).
func test_follow_up_damage_falls_back_to_away() -> void:
	var a := _spawn(TRASH)
	var b := _spawn(TRASH)
	HitBlow.set_side(1, player.global_position, a)
	a.health.damage(1)
	b.health.damage(1)
	assert_float(HitBlow.corpse_dir(a).x).is_greater(0.3)
	assert_vector(HitBlow.corpse_dir(b)).is_equal(b.last_hit_dir())
	var e := _spawn(SHIMAZU)
	e.health.damage(20)  # a를 친 타 안에서 대장에게 번짐
	assert_float(absf(_peak(e).x)).is_less(0.001)
	HitBlow.clear()
	assert_vector(HitBlow.corpse_dir(a)).is_equal(a.last_hit_dir())


## 칼바람: 같은 쪽으로 거듭 맞으면 타마다 조금 되돌아왔다 다시 넘어간다.
func test_repeated_same_side_blows_still_read() -> void:
	var l := HitLean.new()
	var d := _d()
	var dips := 0
	var was := 0.0
	for i in 40:
		if i % 5 == 0:
			l.hit(Vector2.LEFT, d.stagger, false, 1.0, false, d)
		var now := l.value().length()
		dips += int(now < was - 0.02)
		was = now
		assert_float(l.value().x).is_less_equal(0.0)
		l.tick(DT)
	assert_int(dips).is_greater_equal(5)


func test_trash_has_no_lean_object_and_bosses_do() -> void:
	var t := _spawn(TRASH)
	_hit(t, 1)
	assert_object(t.reaction.lean).is_null()
	var e := _spawn(SHIMAZU)
	_hit(e, 1)
	assert_object(e.reaction.lean).is_not_null()
