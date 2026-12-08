extends GdUnitTestSuite
## 사임당 발묵 (사용자 12-08 "발묵 개선해 줘, 추천대로"): 대기 3.5 → 3.0초, 피하는 내닫기(앞쪽 적에 안 닿음) 뒤에도
## 300px 안 가장 가까운 적 쪽으로 펼친다 (어느 쪽이든, 아무도 없으면 안 나감). 다른 영웅은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const HERO := preload("res://data/heroes/shin_saimdang.tres")
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster
var ctrl: TouchController
var enemies: Array = []
var casts: Array = []


func before_test() -> void:
	BossSim.reset_globals()
	# 도착 효과 간격은 DashStyleRunner.clock (비면 실제 시간)으로 잰다: 실제 시간이면 판마다 갈리니 고정 시계
	DashStyleRunner.clock = func() -> float: return 100.0
	enemies = []
	casts = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO
	caster = auto_free(SkillCaster.new())
	caster.player = player
	caster.kit = HERO.kit
	caster.projectile_scene = PROJECTILE_SCENE
	caster.world = self
	caster.hit_stop_enabled = false
	caster.enemy_source = func() -> Array: return enemies
	add_child(caster)
	caster.set_physics_process(false)
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void: casts.append(s))
	ctrl = auto_free(TouchController.new())
	ctrl.player = player
	ctrl.skill_caster = caster


func after_test() -> void:
	for c in get_children():
		if c is Projectile or c is DamageZone or c is WaveRake:
			remove_child(c)
			c.free()
	BossSim.reset_globals()


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.global_position = pos
	e.health.max = 9999
	e.health.current = 9999
	enemies.append(e)
	return e


## 손으로 _physics_process를 돌리기 전에 await: move_and_slide는 물리 프레임 밖에서는 화면 프레임 간격을 쓴다.
## 그러면 영웅이 간 거리가 앞 스위트·러너 빠르기에 따라 달라져 적에게 못 닿는다 (전체 묶음에서만 실패하던 까닭).
func _in_physics_frame() -> void:
	await get_tree().physics_frame
	assert_bool(Engine.is_in_physics_frame()).is_true()


func _touch(p: Vector2, t: float, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = p
	e.pressed = pressed
	ctrl.handle_event(e, t)


## 오른쪽으로 튕기며 손 떼기 → 내닫기를 frames틱 돌린다.
func _flick_right(frames: int = 30) -> void:
	await _in_physics_frame()
	_touch(Vector2(300, 900), 0.0, true)
	_touch(Vector2(420, 900), 0.06, false)
	assert_bool(player.is_dashing()).is_true()
	for i in frames:
		player._physics_process(DT)
		caster.tick(DT, 0.06 + DT * (i + 1))



func _zones() -> Array:
	return get_children().filter(func(c: Node) -> bool: return c is DamageZone and not c.is_queued_for_deletion())


func test_values_live_in_data_and_only_saimdang() -> void:
	assert_float(HERO.kit.dash.cooldown).is_equal_approx(3.0, 0.001)
	assert_float(HERO.kit.dash_auto_fallback_range).is_equal_approx(300.0, 0.001)
	for id in ["yi_sun_sin", "gwanggaeto", "sejong"]:
		assert_float((load("res://data/heroes/%s.tres" % id) as HeroData).kit.dash_auto_fallback_range).is_equal(0.0)


func test_evade_dash_spreads_ink_toward_enemy_behind() -> void:
	var e := _enemy_at(Vector2(120, -160))  # 내닫는 길(오른쪽) 위로 비켜 있어 닿지 않음
	await _flick_right()
	assert_array(casts).is_equal([SkillCaster.Slot.DASH])
	var zs := _zones()
	assert_int(zs.size()).is_greater(1)
	var at := (zs[0] as DamageZone).global_position  # 첫 웅덩이 = 펼친 순간 영웅 자리 (그 뒤 끝 미끄러짐과 상관없이)
	var want := (e.global_position - at).normalized()
	for z: DamageZone in zs:  # 발묵 웅덩이는 영웅에서 그 적 쪽으로 (내닫은 길이 아니라)
		var off := z.global_position - at
		if off.length() > 1.0:
			assert_float(absf(want.angle_to(off))).is_less(0.05)
	assert_object(caster.dash_auto.last_target).is_same(e)
	assert_vector(player.look_dir).is_equal_approx(want, Vector2(0.01, 0.01))  # 몸을 그쪽으로


func test_nobody_in_range_casts_nothing() -> void:
	_enemy_at(Vector2(-700, 0))
	await _flick_right()
	assert_array(casts).is_empty()
	assert_bool(caster.is_ready(SkillCaster.Slot.DASH)).is_true()


func test_touch_ahead_still_fires_once() -> void:
	_enemy_at(Vector2(120, 0))
	_enemy_at(Vector2(-100, 0))
	await _flick_right()
	assert_array(casts).is_equal([SkillCaster.Slot.DASH])


func test_on_cooldown_fallback_does_not_fire() -> void:
	_enemy_at(Vector2(120, -160))
	caster.cast(SkillCaster.Slot.DASH)
	casts.clear()
	for c in _zones():
		remove_child(c)
		c.free()
	await _flick_right()
	assert_array(casts).is_empty()



## 검토 12-08: 피한 내닫기 끝에 바로 펼치지 않고 잠깐 기다린다 — 그 사이 이어 내닫아 적에 닿으면 그 내닫기로 한 번만.
func test_chained_dash_into_enemy_uses_the_touch() -> void:
	var near := _enemy_at(Vector2(120, -160))
	await _in_physics_frame()
	player.request_dash(Vector2.RIGHT)
	var t := 0.0
	while player.is_dashing():
		t += DT
		player._physics_process(DT)
		caster.tick(DT, t)
	assert_array(casts).is_empty()  # 끝난 바로 그 틱엔 아직
	player.request_dash((near.global_position - player.global_position).normalized())  # 이어 내닫아 그 적에게
	for i in 30:
		t += DT
		player._physics_process(DT)
		caster.tick(DT, t)
	assert_array(casts).is_equal([SkillCaster.Slot.DASH])
	assert_object(caster.dash_auto.last_target).is_same(near)
