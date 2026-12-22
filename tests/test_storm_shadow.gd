extends GdUnitTestSuite
## 칼바람 그림자 (사용자 12-23 '칼바람 시전 중에 이동하면 순신 그림자는 그냥 계속 남아서 썰게 해줘'):
## 시전한 뒤 새로 움직이거나 내닫으면 영웅은 바로 풀려나고, 그림자가 시전 자리에서 남은 칼·막타를 그대로 친다.
## 떠나면 시전 무적은 끝난다. 모으던 손가락·누르고 있던 스틱·탭은 떠남이 아니다. 아무것도 안 하면 예전 그대로 (test_blade_storm).

const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const SHADOW_GROUP := &"yi_storm_shadow"
const DT := 1.0 / 60.0
const AT := Vector2(400, 900)

var player: Player
var caster: SkillCaster
var ctrl: TouchController
var view: PlayerView
var enemies: Array = []
var now := 0.0


func before_test() -> void:
	enemies = []
	now = 0.0
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = HERO.duplicate()
	player.hero.kit = HERO.kit.duplicate()
	player.hero.kit.charge = HERO.kit.charge.duplicate()
	add_child(player)
	player.global_position = Vector2.ZERO
	player.facing = Vector2.UP
	caster = SkillCaster.new()
	caster.name = "SkillCaster"
	caster.player = player
	caster.kit = player.hero.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return enemies
	player.add_child(caster)
	caster.set_physics_process(false)
	view = PlayerView.new()
	view.name = "PlayerView"
	view.player = player
	player.add_child(view)
	view.set_physics_process(false)
	ctrl = auto_free(TouchController.new())
	ctrl.player = player
	ctrl.skill_caster = caster


func after_test() -> void:
	for c in get_children():
		if c is YiWaterPath or c is Projectile or c.is_in_group(SHADOW_GROUP):
			c.free()


func _storm() -> BladeStormSkill:
	return caster.kit.charge as BladeStormSkill


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 99999
	e.health.current = 99999
	enemies.append(e)
	return e


func _taken(e: Enemy) -> int:
	return e.health.max - e.health.current


func _full() -> int:
	return _storm().charge_scaling.damage_at(_storm().min_damage, _storm().max_damage, 1.0)


## 게임처럼 한 틱: 터치 → 영웅 → 늦은 칼(TickDelay) → 기술. stick이 있으면 터치 대신 그 스틱.
func _tick(stick: Variant = null) -> void:
	now += DT
	if stick is Vector2:
		player.set_move_input(stick)
	else:
		ctrl._physics_process(DT)
	player.global_position += player.compute_velocity(DT) * DT
	for n in player.get_children():
		if n is TickDelay:
			(n as TickDelay).tick(DT)
	caster.tick(DT, now)


func _ticks(n: int, stick: Variant = null) -> void:
	for i in n:
		_tick(stick)


func _seconds(s: float, stick: Variant = null) -> void:
	_ticks(ceili(s / DT), stick)


func _cast() -> SkillRun:
	return caster.cast(SkillCaster.Slot.CHARGE, 1.0)


## 시전하고 손을 뗀 채 조금 있다가 오른쪽으로 걸어 나감.
func _cast_and_walk() -> SkillRun:
	var run := _cast()
	_ticks(6, Vector2.ZERO)
	_ticks(3, Vector2.RIGHT)
	return run


func _touch(i: int, p: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = i
	e.position = p
	e.pressed = pressed
	ctrl.handle_event(e, now)


func _drag(i: int, p: Vector2) -> void:
	var e := InputEventScreenDrag.new()
	e.index = i
	e.position = p
	ctrl.handle_event(e, now)


func _planted() -> bool:
	return player.stand_left > 0.0 and player.is_invulnerable()


func _shadows() -> Array:
	return get_tree().get_nodes_in_group(SHADOW_GROUP).filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())


## 아직 베는 그림자 (흩어지는 중인 것 빼고).
func _slashing() -> Array:
	return _shadows().filter(func(n: Node) -> bool: return not n.call("is_fading"))


# --- 1. 아무것도 안 하면 그대로 ---

func test_doing_nothing_keeps_the_hero_planted_to_the_end() -> void:
	var e := _enemy_at(Vector2(0, -150))
	_cast()
	_seconds(_storm().cut_total(1.0) - 0.05, Vector2.ZERO)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)
	assert_vector(player.global_position).is_equal(Vector2.ZERO)
	_seconds(0.3, Vector2.ZERO)
	assert_int(_taken(e)).is_equal(_full())


# --- 2. 걷거나 내닫으면 풀려나고 칼질은 그대로 ---

func test_walking_after_the_cast_frees_the_hero_at_once() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	assert_bool(_planted()).is_true()
	_ticks(3, Vector2.RIGHT)
	assert_float(player.stand_left).is_equal(0.0)
	assert_bool(player.walk_locked).is_false()
	assert_float(player.walk_velocity().x).is_greater(0.0)
	_ticks(20, Vector2.RIGHT)
	assert_float(player.global_position.x).is_greater(80.0)
	assert_int(_slashing().size()).is_equal(1)
	assert_vector((_slashing()[0] as Node2D).global_position).is_equal_approx(Vector2.ZERO, Vector2.ONE)


func test_dash_after_the_cast_frees_the_hero_at_once() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	assert_float(player.stand_left).is_equal(0.0)
	assert_int(_slashing().size()).is_equal(1)
	_ticks(12, Vector2.ZERO)
	assert_float(player.global_position.x).is_greater(150.0)


## 피해·칼 시각·묶기가 서 있을 때와 똑같다 (틱마다 누적 피해와 기절을 견줌), 막타는 시전 자리에서 바깥으로 날린다.
func test_shadow_cuts_match_the_planted_cuts() -> void:
	var logs: Array = []
	for leave: bool in [false, true]:
		before_test()
		var e := _enemy_at(Vector2(60, -150))
		var line: Array = []
		_cast()
		for i in ceili((_storm().cut_total(1.0) + 0.2) / DT):
			_tick(Vector2.RIGHT if leave and i >= 6 else Vector2.ZERO)
			line.append([_taken(e), e.is_stunned()])
		assert_int(_taken(e)).is_equal(_full())
		assert_float(e.knockback.normalized().dot(Vector2(60, -150).normalized())).is_greater(0.99)
		logs.append(line)
	assert_float(player.global_position.x).is_greater(200.0)
	assert_array(logs[1]).is_equal(logs[0])


## 떠난 영웅 몸 그림은 번쩍 자리(순간이동 벰)에서 풀려나 제자리로.
func test_hero_body_stops_slashing_when_he_leaves() -> void:
	_cast()
	_ticks(9, Vector2.ZERO)
	assert_float(BodyMotion.offset(view).length()).is_greater(1.0)
	player.request_dash(Vector2.RIGHT)
	assert_vector(BodyMotion.offset(view)).is_equal(Vector2.ZERO)
	_ticks(30, Vector2.ZERO)
	assert_vector(BodyMotion.offset(view)).is_equal(Vector2.ZERO)


# --- 3. 모으던 손가락은 떠남이 아니다 ---

## 손짓으로 모으고 조준을 끌어 돌린 채 뗌 → 발동. 반환: 발동했는지.
func _gesture_cast() -> bool:
	_touch(0, AT, true)
	_ticks(100)
	assert_bool(caster.is_charging()).is_true()
	for i in 10:
		_drag(0, AT + Vector2(12 * i, 0))
		_tick()
	assert_float(player.move_input.length()).is_greater(0.5)  # 조준 끌기가 이동 입력에 남아 있다
	_touch(0, AT + Vector2(108, 0), false)
	return player.stand_left > 0.5


func test_charging_finger_does_not_free_the_hero() -> void:
	assert_bool(_gesture_cast()).is_true()
	_seconds(_storm().cut_total(1.0) - 0.05)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)


## 시전 순간 낡은 이동 입력이 몇 틱 더 남아도 (기술 틱이 터치 틱보다 먼저) 떠남이 아니다.
func test_stick_held_through_the_cast_does_not_count_until_let_go() -> void:
	player.set_move_input(Vector2.RIGHT)
	_cast()
	_ticks(20, Vector2.RIGHT)
	assert_bool(_planted()).is_true()
	_ticks(2, Vector2.ZERO)
	assert_bool(_planted()).is_true()
	_ticks(3, Vector2.RIGHT)
	assert_float(player.stand_left).is_equal(0.0)


func test_taps_and_small_wobble_do_not_free_the_hero() -> void:
	assert_bool(_gesture_cast()).is_true()
	_ticks(4)
	for k in 3:
		_touch(0, AT, true)
		_tick()
		_drag(0, AT + Vector2(6, 4))
		_ticks(3)
		_touch(0, AT + Vector2(6, 4), false)
		_ticks(3)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)


func test_new_finger_drag_frees_the_hero() -> void:
	assert_bool(_gesture_cast()).is_true()
	_ticks(4)
	_touch(0, AT, true)
	for i in 8:
		_tick()
		_drag(0, AT + Vector2(-9 * (i + 1), 0))
	_ticks(2)
	assert_float(player.stand_left).is_equal(0.0)
	assert_float(player.walk_velocity().x).is_less(0.0)
	assert_int(_slashing().size()).is_equal(1)


func test_new_flick_dashes_out() -> void:
	assert_bool(_gesture_cast()).is_true()
	_ticks(4)
	_touch(0, AT, true)
	_tick()
	_drag(0, AT + Vector2(50, 0))
	_tick()
	_drag(0, AT + Vector2(130, 0))
	assert_bool(player.is_dashing()).is_true()
	assert_float(player.stand_left).is_equal(0.0)
	assert_int(_slashing().size()).is_equal(1)


## 칼질 중 다시 꾹 눌러 모으는 끌기는 조준이지 걷기가 아니다.
func test_aiming_the_next_charge_does_not_free_the_hero() -> void:
	_cast()
	_ticks(2, Vector2.ZERO)
	assert_bool(caster.on_press(5, now)).is_true()
	_ticks(20, Vector2.ZERO)
	assert_bool(caster.is_charging()).is_true()
	_ticks(10, Vector2.LEFT)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)


# --- 4. 무적은 서 있는 값 ---

func test_leaving_on_foot_ends_the_cast_invulnerability() -> void:
	_cast_and_walk()
	assert_bool(player.is_invulnerable()).is_false()
	var hp := player.health.current
	assert_bool(player.apply_hit(5)).is_true()
	assert_int(player.health.current).is_less(hp)


func test_dash_out_keeps_only_the_dash_invulnerability() -> void:
	_cast()
	_ticks(6, Vector2.ZERO)
	player.request_dash(Vector2.RIGHT)
	assert_bool(player.is_invulnerable()).is_true()
	while player.is_dashing():
		_tick(Vector2.ZERO)
	assert_bool(player.is_invulnerable()).is_false()


## 다른 데서 얻은 무적(칼질 중에 얻은 것도)은 떠나도 제 시간만큼 남는다.
func test_leaving_keeps_invulnerability_from_elsewhere() -> void:
	_cast()
	_ticks(3, Vector2.ZERO)
	player.grant_invulnerability(0.5)
	_ticks(3, Vector2.ZERO)
	_ticks(3, Vector2.RIGHT)
	assert_float(player.stand_left).is_equal(0.0)
	assert_float(player.skill_invuln_left()).is_equal_approx(0.5 - 6.0 * DT, 0.02)


# --- 5. 떠난 뒤 다른 기술, 그림자는 하나 ---

func test_other_skills_work_while_the_shadow_slashes() -> void:
	var e := _enemy_at(Vector2(0, -150))
	_cast_and_walk()
	assert_object(caster.cast(SkillCaster.Slot.DASH, 0.0)).is_not_null()
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	assert_int(_slashing().size()).is_equal(1)
	_seconds(_storm().cut_total(1.0) + 0.2, Vector2.ZERO)
	assert_int(_taken(e)).is_greater_equal(_full())


func test_recast_ends_the_old_shadow_without_refund() -> void:
	var e := _enemy_at(Vector2(0, -150))
	var old := _cast_and_walk()
	_ticks(12, Vector2.RIGHT)
	player.global_position = Vector2(2000, 0)  # 새 칼바람은 옛 적에 닿지 않는다
	var before := _taken(e)
	assert_int(before).is_greater(0)
	assert_float(caster.cooldown_left(SkillCaster.Slot.CHARGE)).is_greater(3.0)
	var run := _cast()
	assert_bool(old.finished).is_true()
	assert_bool(run.finished).is_false()
	assert_float(caster.cooldown_left(SkillCaster.Slot.CHARGE)).is_equal_approx(_storm().cooldown, 0.001)
	assert_int(_slashing().size()).is_equal(0)
	_ticks(6, Vector2.ZERO)
	_ticks(3, Vector2.RIGHT)
	assert_int(_slashing().size()).is_equal(1)
	assert_float((_slashing()[0] as Node2D).global_position.x).is_equal_approx(2000.0, 1.0)
	_seconds(_storm().cut_total(1.0) + 0.2, Vector2.ZERO)
	assert_int(_taken(e)).is_equal(before)


# --- 6. 쓰러짐·구역 넘기 ---

func test_death_stops_the_shadow() -> void:
	var e := _enemy_at(Vector2(0, -150))
	var run := _cast_and_walk()
	player.health.current = 0
	var before := _taken(e)
	_seconds(_storm().cut_total(1.0) + 0.2, Vector2.ZERO)
	assert_bool(run.finished).is_true()
	assert_int(_taken(e)).is_equal(before)
	assert_int(_slashing().size()).is_equal(0)


func test_zone_change_stops_the_shadow() -> void:
	var e := _enemy_at(Vector2(0, -150))
	var run := _cast_and_walk()
	var before := _taken(e)
	caster.cancel_runs()
	assert_bool(run.finished).is_true()
	assert_int(_slashing().size()).is_equal(0)
	_seconds(_storm().cut_total(1.0) + 0.2, Vector2.ZERO)
	assert_int(_taken(e)).is_equal(before)
	assert_int(get_children().filter(func(n: Node) -> bool: return n is Projectile).size()).is_equal(0)


# --- 7. 갈래 패 ---

func test_extra_cuts_are_finished_by_the_shadow() -> void:
	_storm().extra_cuts = 9
	var e := _enemy_at(Vector2(0, -150))
	_cast()
	var hits := 1
	var last := _taken(e)
	for i in ceili((_storm().cut_total(1.0) + 0.2) / DT):
		_tick(Vector2.RIGHT if i >= 6 else Vector2.ZERO)
		hits += int(_taken(e) != last)
		last = _taken(e)
	assert_float(player.global_position.x).is_greater(200.0)
	assert_int(hits).is_equal(27)
	assert_int(_taken(e)).is_equal(_full())


## 세 갈래·물길: 끝 해일과 물길이 떠난 영웅이 아니라 시전 자리에서 나간다.
func test_waves_and_path_start_at_the_shadow() -> void:
	_storm().extra_waves = 2
	_storm().path_time = 4.0
	_cast_and_walk()
	_seconds(_storm().cut_total(1.0) + 0.05, Vector2.RIGHT)
	assert_float(player.global_position.x).is_greater(200.0)
	var waves := get_children().filter(func(n: Node) -> bool: return n is Projectile)
	assert_int(waves.size()).is_equal(3)
	assert_int(waves.filter(func(p: Projectile) -> bool: return p.damage > 0).size()).is_equal(2)
	for w: Projectile in waves:
		assert_float(w.global_position.length()).is_less(1.0)
	var paths := get_children().filter(func(n: Node) -> bool: return n is YiWaterPath)
	assert_int(paths.size()).is_equal(1)
	assert_float((paths[0] as YiWaterPath).a.length()).is_less(1.0)


# --- 8. 그림자 ---

## 막타 뒤 붓결로 흩어져 사라진다 (남지 않음).
func test_shadow_dissolves_after_the_final_cut() -> void:
	_cast_and_walk()
	var s: Node = _slashing()[0]
	for i in ceili((_storm().cut_total(1.0) + 0.1) / DT):
		s.call("_process", DT)
	assert_bool(s.call("is_fading")).is_true()
	for i in 60:
		if not s.is_queued_for_deletion():
			s.call("_process", DT)
	assert_bool(s.is_queued_for_deletion()).is_true()


## 같이 싸우는 순신(부르기)은 AI가 늘 걷게 하므로 떠나지 않는다 — 예전 그대로.
func test_summoned_ally_stays_planted() -> void:
	player.set_meta(&"ally_hero", true)
	_cast()
	_ticks(6, Vector2.ZERO)
	_ticks(10, Vector2.RIGHT)
	assert_bool(_planted()).is_true()
	assert_int(_shadows().size()).is_equal(0)
