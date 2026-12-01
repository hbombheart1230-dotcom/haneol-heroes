extends GdUnitTestSuite
## 긴 내닫기 멈춤 (사용자 2026-12-01 가안): 적에 닿으면 그 자리에서 멈추고, 빈 곳으로 낼 때만 끝까지 (1.7배).
## (멈춤을 넣어도 판 길이는 거의 그대로였다 — 늘어난 몫은 옆 비키기 피하기, StageSim.LIMIT 주석.)

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const HEAVY := preload("res://data/enemies/heavy.tres")
const HERO := preload("res://data/heroes/yi_sun_sin.tres")
const DT := 1.0 / 60.0

var player: Player
var caster: SkillCaster
var enemies: Array = []


func before_test() -> void:
	BossSim.reset_globals()
	DashStyleRunner.clock = func() -> float: return 100.0
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = HERO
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


func _fill() -> void:
	caster.dash_auto.attach(player)
	for i in 50:
		caster.dash_auto.walk.tick(DT, Vector2(380, 0), 380.0, false, player.dash.charges)
	assert_bool(caster.dash_auto.walk.full()).is_true()


## 내닫기를 끝까지 (영웅 걸음 → 내닫아 치기 틱, 실제 순서). 반환: 간 거리.
func _run_dash() -> float:
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	for i in 90:
		if not player.is_dashing():
			break
		player.velocity = player.compute_velocity(DT)  # 실제처럼 속도도 (touched가 다음 걸음을 미리 본다)
		player.global_position += player.velocity * DT
		caster.dash_auto.tick(caster, DT)
	for i in 30:  # 끝 미끄러짐
		player.global_position += player.compute_velocity(DT) * DT
	return player.global_position.x


func test_long_dash_into_empty_space_goes_full_length() -> void:
	_fill()
	var plain := PlayerDash.reach(player)
	var got := _run_dash()
	assert_float(got / plain).is_equal_approx(1.7, 0.08)


func test_long_dash_stops_where_it_hits_an_enemy() -> void:
	_fill()
	var plain := PlayerDash.reach(player)
	var e := _enemy_at(Vector2(plain * 0.6, 0))
	var ended := [Vector2.INF]
	caster.dash_auto.walk.long_ended.connect(func(_f: Vector2, t: Vector2) -> void: ended[0] = t)
	var got := _run_dash()
	assert_float(got).is_less(plain)  # 보통 내닫기보다도 짧게 (적 앞에서 멈춤)
	assert_float(got).is_greater(e.global_position.x - 120.0)
	assert_bool(ended[0].is_finite()).is_true()  # 멈춰도 자국은 남는다
	assert_bool(caster.dash_auto.walk.long_dash).is_false()
	assert_float(player._dash_dk).is_equal_approx(1.0, 0.0001)


## 보통 내닫기는 멈추지 않는다 (예전처럼 적을 지나친다).
func test_plain_dash_does_not_stop_at_an_enemy() -> void:
	caster.dash_auto.attach(player)
	var plain := PlayerDash.reach(player)
	_enemy_at(Vector2(plain * 0.4, 0))
	var got := _run_dash()
	assert_float(got).is_equal_approx(plain, 4.0)


## 끔(stop_on_hit false)이면 적이 있어도 끝까지.
func test_stop_on_hit_off_goes_through() -> void:
	_fill()
	var d := caster.dash_auto.walk.data.duplicate() as WalkChargeData
	d.stop_on_hit = false
	caster.dash_auto.walk.data = d
	var plain := PlayerDash.reach(player)
	_enemy_at(Vector2(plain * 0.6, 0))
	assert_float(_run_dash() / plain).is_equal_approx(1.7, 0.08)


## 붙은 적에게서 빠져나가는 긴 내닫기(뒤·옆에 적)는 멈추지 않는다 (피하기가 끊기지 않게).
func test_long_dash_away_from_an_adjacent_enemy_goes_full_length() -> void:
	_fill()
	var plain := PlayerDash.reach(player)
	_enemy_at(Vector2(-30, 0))
	_enemy_at(Vector2(10, 40))
	assert_float(_run_dash() / plain).is_equal_approx(1.7, 0.08)


## 적에 닿아 멈춰도 무적은 긴 내닫기 시간만큼 남는다.
func test_stop_keeps_the_dash_invulnerability() -> void:
	_fill()
	var plain := PlayerDash.reach(player)
	_enemy_at(Vector2(plain * 0.3, 0))
	assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
	var t := 0.0
	while player.is_dashing() and t < 1.0:
		player.velocity = player.compute_velocity(DT)
		player.global_position += player.velocity * DT
		caster.dash_auto.tick(caster, DT)
		t += DT
	assert_float(t).is_less(player.dash_duration * 0.8)  # 일찍 멈췄다
	assert_bool(player.is_invulnerable()).is_true()
	assert_float(player.skill_invuln_left() + t).is_greater_equal(player.dash_duration - DT * 2.0)
