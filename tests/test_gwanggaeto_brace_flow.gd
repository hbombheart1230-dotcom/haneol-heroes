extends GdUnitTestSuite
## 광개토 벽력돌파 끌기·단단해짐의 실제 흐름 (Codex 83385407 지적): 내닫아 치기(DashAutoSkill·SkillCaster)로 나간 기술이
## 진짜 내닫은 길로 끈다, 휘두를 때 버팀(swing_guard)과 단단해짐이 곱해진다, Player 프레임으로 1.5초 뒤 풀린다,
## 치는 내닫기 중에도 단단해짐 테두리가 보이고 색은 데이터 (알파 0이면 회피 금테 색).

const GW := preload("res://data/heroes/gwanggaeto.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const CHASER := preload("res://data/enemies/chaser.tres")
const DT := 1.0 / 60.0

var player: Player
var enemies: Array = []


func before_test() -> void:
	Engine.max_fps = 1000  # probe
	for i in 10:
		await get_tree().process_frame
	print('[probe] process delta ', get_process_delta_time(), ' physics ', Engine.is_in_physics_frame())
	BossSim.reset_globals()
	DashStyleRunner.clock = func() -> float: return 100.0
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = GW
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO


func after_test() -> void:
	Engine.max_fps = 0  # probe
	for c in get_children():
		if c is Projectile or c is DamageZone or c is WaveRake:
			remove_child(c)
			c.free()
	EnemyAttack.active_windups = 0
	BossSim.reset_globals()


func _enemy_at(pos: Vector2) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = CHASER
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


func _caster() -> SkillCaster:
	var c: SkillCaster = auto_free(SkillCaster.new())
	c.player = player
	c.kit = GW.kit
	c.projectile_scene = PROJECTILE_SCENE
	c.world = self
	c.hit_stop_enabled = false
	c.enemy_source = func() -> Array: return enemies
	add_child(c)
	c.set_physics_process(false)
	return c


func _rim() -> EvadeRim:
	var s := AnimatedSprite2D.new()
	s.sprite_frames = GW.sprite_sheet.build_sprite_frames()
	s.play(&"idle_2")
	player.add_child(s)
	var r := EvadeRim.new(player, s)
	player.add_child(r)
	return r


func test_real_auto_cast_pulls_toward_the_dash_path_and_braces() -> void:
	var caster := _caster()
	var casts: Array = []
	caster.skill_started.connect(func(s: SkillCaster.Slot, _d: SkillDef) -> void: casts.append(s))
	_enemy_at(Vector2(120, 0))  # 내닫는 길 위: 닿으면 벽력돌파가 저절로
	var side := _enemy_at(Vector2(60, 150))  # 길 옆 (끌기 반경 안, 판정 폭 밖)
	await _in_physics_frame()
	player.request_dash(Vector2.RIGHT)
	for i in 30:
		player._physics_process(DT)
		caster.tick(DT, DT * (i + 1))
		if not casts.is_empty():
			break
	assert_array(casts).is_equal([SkillCaster.Slot.DASH])
	assert_bool(player.brace.active()).is_true()
	assert_bool(side.launch.active()).is_true()  # 길 쪽으로 끌리는 중
	assert_float(side.launch.dir().y).is_less(-0.9)  # 길(y=0, 내닫기 시작 자리부터)은 위쪽


func test_brace_and_swing_guard_multiply() -> void:
	var a := AutoAttack.new()
	a.name = "AutoAttack"
	a.player = player
	a.data = GW.attack
	a.projectile_scene = PROJECTILE_SCENE
	a.projectile_parent = self
	player.add_child(a)
	a.set_physics_process(false)
	a.busy_for(0.3)  # 4타 동작 중: 버팀 × 0.7
	assert_bool(player.swing_guarded()).is_true()
	var s := GW.kit.dash as ThunderTrailSkill
	player.brace.start(s.brace_time, s.brace_mult)
	var before := player.health.current
	player.apply_hit(20)
	var guarded := maxi(roundi(20 * GW.swing_guard.damage_taken_mult), 1)
	assert_int(before - player.health.current).is_equal(maxi(roundi(guarded * s.brace_mult), 1))


func test_brace_wears_off_through_player_frames() -> void:
	var s := GW.kit.dash as ThunderTrailSkill
	player.brace.start(s.brace_time, s.brace_mult)
	for i in int((s.brace_time - 0.1) / DT):
		player.compute_velocity(DT)
	assert_bool(player.brace.active()).is_true()
	for i in int(0.2 / DT):
		player.compute_velocity(DT)
	assert_bool(player.brace.active()).is_false()


func test_rim_shows_brace_during_strike_dash_and_color_is_data() -> void:
	var r := _rim()
	player.brace.start(1.5, 0.5)  # 색 알파 0: 회피 금테 색
	player.request_dash(Vector2.RIGHT)
	player.dash_strikes = true  # 치는 내닫기 (벽력돌파가 나가는 내닫기)
	assert_bool(DashLook.is_strike(player)).is_true()
	assert_float(r.strength()).is_equal_approx(player.brace.strength(), 0.001)
	assert_bool(r.rim_color(r.strength()).is_equal_approx(r.data.color)).is_true()
	var blue := Color(0.84, 0.93, 1.0, 0.9)
	player.brace.start(1.5, 0.5, blue)
	assert_bool(r.rim_color(r.strength()).is_equal_approx(blue)).is_true()
	player.brace.left = 0.0
	assert_float(r.strength()).is_equal(0.0)  # 치는 내닫기, 단단해짐 끝: 테두리 없음
