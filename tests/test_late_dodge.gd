extends GdUnitTestSuite
## 늦은 회피 봐주기 (LateDodge, 12-29): 근접에 맞은 뒤 0.06초 안에 내닫으면 그 한 대를 되돌리고 제때 피한 것과 같게.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const CHASER := preload("res://data/enemies/chaser.tres")

var player: Player
var caster: SkillCaster
var evades := 0
var undone := 0
var deaths := 0
var infos: Array[Dictionary] = []
var _t := 100.0
var _dt := 1.0 / 60.0


func before_test() -> void:
	GameTime.reset_all()
	SkillCutin.reset()
	EnemyAttack.active_windups = 0
	evades = 0
	undone = 0
	deaths = 0
	infos = []
	_t = 100.0
	_dt = 1.0 / 60.0
	LateDodge.clock = func() -> Array: return [_t, _dt]
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = HERO.kit
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return []
	add_child(caster)
	caster.set_physics_process(false)
	player.evaded.connect(func() -> void: evades += 1)
	player.hurt_undone.connect(func() -> void: undone += 1)
	player.health.died.connect(func(_e: Node) -> void: deaths += 1)
	player.late.forgiven.connect(func(i: Dictionary) -> void: infos.append(i))


func after_test() -> void:
	LateDodge.clock = Callable()
	GameTime.film_ms = -1
	HitLog.cur = null
	GameTime.reset_all()
	SkillCutin.reset()
	EnemyAttack.active_windups = 0


func _enemy() -> Enemy:
	var e: Enemy = auto_free(ENEMY_SCENE.instantiate())
	e.data = CHASER
	add_child(e)
	e.set_physics_process(false)
	return e


## 예고를 끝까지 보낸 근접 한 대.
func _strike(d: EnemyAttackData = null, e: Enemy = null) -> EnemyAttack:
	var a := EnemyAttack.new(d if d else CHASER.attack, 0.0)
	if e:
		e.attack = a
	a.begin_windup(player.global_position + Vector2(-30, 0), player)
	HitLog.cur = e
	var r := EnemyAttackPhase.land(a, player)
	HitLog.cur = null
	assert_int(r).is_equal(EnemyAttack.Result.HIT)
	return a


## 맞은 뒤 seconds초에 누른다: 그 칸의 처음에 눌림이 오고, 그 뒤에 물리 틱.
func _press_after(seconds: float, fps: float = 60.0) -> bool:
	_dt = 1.0 / fps
	var n := ceili(seconds * fps - 0.001)
	for k in n:
		_t += _dt
		if k == n - 1:
			return player.request_dash(Vector2.UP)
		player.apply_contact_damage(_dt, 0)
	return player.request_dash(Vector2.UP)


func _wait(seconds: float) -> void:
	for k in ceili(seconds / _dt):
		_t += _dt
		player.apply_contact_damage(_dt, 0)


func test_data_file() -> void:
	assert_bool(ResourceLoader.exists(LateDodgeData.PATH)).is_true()
	assert_float(LateDodgeData.get_default().window).is_equal_approx(0.06, 0.0001)


func test_in_time_and_too_late_at_every_frame_rate() -> void:
	for fps: float in [30.0, 60.0, 120.0]:
		for case: Array in [[0.02, true], [0.05, true], [0.08, false], [0.1, false]]:
			before_test()
			var hp := player.health.current
			_strike()
			assert_int(player.health.current).is_less(hp)
			var charges := player.dash.charges
			assert_bool(_press_after(case[0], fps)).is_true()
			var why := "%dfps %.2f초" % [fps, case[0]]
			assert_bool(player.health.current == hp).override_failure_message(why).is_equal(case[1])
			assert_int(evades).override_failure_message(why).is_equal(1 if case[1] else 0)
			assert_int(player.dash.charges).override_failure_message(why).is_equal(charges - 1)


func test_forgiven_hit_leaves_nothing_behind() -> void:
	_strike()
	assert_int(player.hit_log.total).is_equal(1)
	_press_after(0.03)
	assert_int(player.hit_log.total).is_equal(0)
	assert_float(player.hurt_time_left()).is_equal(0.0)
	assert_float(player._recoil_left).is_equal(0.0)
	assert_bool(GameTime.is_stopped()).is_false()
	assert_int(undone).is_equal(1)
	assert_int(infos.size()).is_equal(1)
	assert_bool(infos[0]["lived"]).is_false()
	assert_int(infos[0]["dmg"]).is_greater(0)


func test_no_charge_means_hit() -> void:
	player.dash.charges = 0
	var hp := player.health.current
	_strike()
	assert_bool(_press_after(0.03)).is_false()
	assert_int(player.health.current).is_less(hp)
	assert_int(evades).is_equal(0)


func test_no_charge_dies_at_once() -> void:
	player.dash.charges = 0
	player.health.current = 1
	_strike()
	assert_bool(player.is_dead()).is_true()
	assert_int(deaths).is_equal(1)


func test_shots_and_floor_marks_are_hits() -> void:
	for cause: StringName in [&"arrow", &"mark", &"contact", &"lane"]:
		before_test()
		var hp := player.health.current
		assert_bool(player.apply_hit(5, cause)).is_true()
		_press_after(0.03)
		assert_int(player.health.current).override_failure_message(cause).is_equal(hp - 5)
		assert_int(evades).is_equal(0)


func test_pull_bind_and_debuff_do_not_fit() -> void:
	for set_up: Callable in [
			func(d: EnemyAttackData) -> void: d.kind = EnemyAttackData.Kind.PULL,
			func(d: EnemyAttackData) -> void: d.root_time = 0.5,
			func(d: EnemyAttackData) -> void: d.wall_slam_root = 0.5,
			func(d: EnemyAttackData) -> void: d.debuff = BossDebuffData.new()]:
		var d := CHASER.attack.duplicate() as EnemyAttackData
		assert_bool(LateDodge.fits(EnemyAttack.new(d, 0.0), null)).is_true()
		set_up.call(d)
		assert_bool(LateDodge.fits(EnemyAttack.new(d, 0.0), null)).is_false()


func test_big_beat_chain_does_not_fit() -> void:
	var e := _enemy()
	var d := CHASER.attack.duplicate() as EnemyAttackData
	var b := BossBigBeat.new()
	b.data = BigBeatData.new()
	b.data.attack = d
	e.set_meta(BossBigBeat.META, b)
	assert_bool(LateDodge.fits(EnemyAttack.new(d, 0.0), e)).is_false()
	assert_bool(LateDodge.fits(EnemyAttack.new(CHASER.attack, 0.0), e)).is_true()


func test_killing_blow_can_be_dodged() -> void:
	player.health.current = 1
	_strike()
	assert_bool(player.is_dead()).is_false()
	assert_bool(player.late.fatal()).is_true()
	assert_bool(_press_after(0.05)).is_true()
	_wait(0.3)
	assert_int(player.health.current).is_equal(1)
	assert_int(deaths).is_equal(0)
	assert_int(evades).is_equal(1)
	assert_bool(infos[0]["lived"]).is_true()


func test_killing_blow_kills_once_when_not_dodged() -> void:
	player.health.current = 1
	_strike()
	_wait(0.05)
	assert_int(deaths).is_equal(0)
	_wait(0.05)
	assert_int(deaths).is_equal(1)
	assert_bool(player.is_dead()).is_true()
	assert_bool(player.late.can(player)).is_false()
	_wait(0.3)
	assert_int(deaths).is_equal(1)
	assert_int(player.hit_log.total).is_equal(1)


func test_heal_in_the_window_does_not_save_or_overfill() -> void:
	var full := player.health.current
	_strike()
	player.health.heal(3)
	_press_after(0.03)
	assert_int(player.health.current).is_equal(full)
	before_test()
	player.health.current = 1
	_strike()
	player.health.heal(30)
	_wait(0.2)
	assert_bool(player.is_dead()).is_true()


func test_two_hits_are_both_forgiven() -> void:
	var hp := player.health.current
	_strike()
	player._hurt_cd = 0.0
	_strike()
	assert_int(player.hit_log.total).is_equal(2)
	_press_after(0.03)
	assert_int(player.health.current).is_equal(hp)
	assert_int(player.hit_log.total).is_equal(0)
	assert_int(evades).is_equal(1)
	assert_int(infos[0]["hits"]).is_equal(2)


func test_an_earlier_hit_stays() -> void:
	_strike()
	_wait(0.2)
	var hp := player.health.current
	player._hurt_cd = 0.0
	_strike()
	_press_after(0.03)
	assert_int(player.health.current).is_equal(hp)
	assert_int(player.hit_log.total).is_equal(1)


func test_counter_window_opens_once_and_no_longer() -> void:
	_strike()
	_press_after(0.03)
	assert_float(caster.counter_time_left()).is_equal_approx(HERO.kit.counter_window, 0.0001)
	assert_int(evades).is_equal(1)
	_wait(0.2)
	assert_int(evades).is_equal(1)


func test_thrown_hero_can_still_dash() -> void:
	_strike()
	player.knock.start(HeroKnockData.Knock.FLY, Vector2.RIGHT, HeroKnockData.get_default())
	player.cc_guard.push(Vector2.RIGHT * 80.0, 0.2)
	assert_bool(_press_after(0.03)).is_true()
	assert_bool(player.knock.active()).is_false()
	assert_bool(player.cc_guard.pulling()).is_false()


func test_enemies_are_pushed_only_after_the_window() -> void:
	var e := _enemy()
	e.global_position = player.global_position + Vector2(40, 0)
	_strike()
	var still := e.knockback
	assert_vector(still).is_equal(Vector2.ZERO)
	_wait(0.1)
	assert_float(e.knockback.x).is_greater(0.0)
	before_test()
	var f := _enemy()
	f.global_position = player.global_position + Vector2(40, 0)
	_strike()
	_press_after(0.03)
	_wait(0.1)
	assert_vector(f.knockback).is_equal(Vector2.ZERO)


func test_the_attacker_takes_it_as_a_miss() -> void:
	var d := CHASER.attack.duplicate() as EnemyAttackData
	d.follow_up = CHASER.attack
	d.follow_if_evaded = true
	d.follow_gap = 0.4
	d.cooldown = 3.0
	d.miss_recovery = 1.5
	var a := _strike(d, _enemy())
	assert_bool(a.last_hit).is_true()
	assert_bool(a._skip_follow).is_true()
	_press_after(0.03)
	assert_bool(a.last_hit).is_false()
	assert_bool(a._skip_follow).is_false()
	assert_float(a._cooldown).is_equal_approx(0.4, 0.001)
	assert_float(a._timer).is_equal_approx(1.5, 0.001)


func test_record_line() -> void:
	player.health.current = 1
	_strike(null, _enemy())
	_press_after(0.03)
	var row := HitRecordEvent.late_row(player, 1.0, "w1", 1, infos[0])
	assert_str(row["row"]).is_equal("late")
	assert_str(row["real"]).is_equal("%.3f" % _t)
	assert_str(row["tag"]).is_equal("lived")
	assert_str(row["enemy"]).is_equal(String(CHASER.id))
	assert_int(HitRecord.line(row).split(",").size()).is_equal(HitRecord.COLUMNS.size())


## 진짜 시계(FightClock)와 진짜 맞는 순간 멈춤으로: 가짜 시계는 멈춤이 걸리는 칸에 시각이 뛰던 것을 못 잡았다.
func test_real_clock_with_the_real_hit_stop() -> void:
	var was := Engine.max_fps
	for fps: int in [60, 30]:
		Engine.max_fps = fps
		for lethal: bool in [false, true]:
			for case: Array in [[0.05, true], [0.1, false]]:
				before_test()
				LateDodge.clock = Callable()
				var fc := FightClock.new()
				add_child(fc)
				caster.hit_stop_enabled = true
				GameTime.film_ms = 1000
				await _film(4, fps)
				await get_tree().physics_frame
				if lethal:
					player.health.current = 1
				var hp := player.health.current
				_strike()
				assert_bool(GameTime.is_stopped()).is_true()
				await _film(1 + ceili(float(case[0]) * fps - 0.001), fps)
				player.apply_contact_damage(0.0, 0)
				player.request_dash(Vector2.UP)
				var why := "%dfps %.2f초 죽는 타 %s" % [fps, case[0], lethal]
				assert_int(evades).override_failure_message(why).is_equal(1 if case[1] else 0)
				assert_int(deaths).override_failure_message(why).is_equal(1 if lethal and not case[1] else 0)
				assert_bool(player.health.current == hp).override_failure_message(why).is_equal(case[1])
				GameTime.film_ms = -1
				fc.free()
	Engine.max_fps = was


## 그린 칸 n개: 게임 시각을 칸 길이만큼 민다.
func _film(n: int, fps: int) -> void:
	for i in n:
		await get_tree().process_frame
		GameTime.film_ms += roundi(1000.0 / fps)  # 이 칸의 FightClock이 돌기 전


func test_pause_does_not_eat_or_stretch_the_hand_clock() -> void:
	add_child(auto_free(FightClock.new()))
	await _frames(3)
	var t: float = FightClock.hand()[0]
	get_tree().paused = true
	await get_tree().create_timer(0.2).timeout
	get_tree().paused = false
	await _frames(1)
	assert_float(FightClock.hand()[0] - t).is_less(0.12)


func test_other_stops_are_not_cut() -> void:
	var m := GameTime.mark()
	GameTime.stop_world(get_tree(), 0.06, 0.05, 0.0, false, 0.0, &"hero_hurt")
	GameTime.stop_world(get_tree(), 0.5, 0.2, 0.0, true, 0.0, &"boss_finale")
	GameTime.unstop(m)
	assert_bool(GameTime.is_stopped()).is_true()
	GameTime.reset_all()
	m = GameTime.mark()
	GameTime.stop_world(get_tree(), 0.06, 0.05, 0.0, false, 0.0, &"hero_hurt")
	GameTime.unstop(m)
	assert_bool(GameTime.is_stopped()).is_false()
	assert_float(Engine.time_scale).is_equal(1.0)


func test_dark_veil_lets_go_without_a_jump() -> void:
	GameTime.film_ms = 5000
	var cue := HurtCue.attach(self, player)
	_strike()
	assert_float(cue.veil_now()).is_equal(1.0)
	GameTime.film_ms += 33
	_press_after(0.03)
	GameTime.film_ms += 17
	assert_float(cue.veil_now()).is_between(0.6, 0.99)
	GameTime.film_ms += int(cue.data.fade * 1000.0)
	assert_float(cue.veil_now()).is_equal(0.0)
	cue.free()


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame
