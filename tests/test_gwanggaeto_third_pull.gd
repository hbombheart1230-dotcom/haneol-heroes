extends GdUnitTestSuite
## 광개토 3타 끌어당기기 (사용자 12-08 '오케이', 스위치 없음): 1·2타는 그대로, 3타 내려치기 직전에 둘레 적을 약 50px 당긴 뒤 쾅.
## 12-09 약하게 (반지름 150·거리 25·졸병만) → 12-14 '18.9 손맛' 되돌림 (사용자 '쓰는 맛이 확 떨어졌다', 메인): 210·50, 대장급만 빠짐 (정예·중장병은 끌림).
## 시험 스위치 '광개토 1번·3타' 끔이면 12-09 값 (data/feel/test_toggles.tres).
## 값은 MeleePullData (data/heroes/pull/gwanggaeto_third.tres), 움직임은 EnemyLaunch, 적 배율을 따른다 (우두머리 0.1 = 거의 안 끌림).

const GW := preload("res://data/heroes/gwanggaeto.tres")
const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const PROJECTILE_SCENE := preload("res://scenes/projectile.tscn")
const CHASER := preload("res://data/enemies/chaser.tres")
const BOSS := preload("res://data/enemies/boss_general.tres")
const ELITE := preload("res://data/enemies/cc2_frog_elite.tres")
const MID := preload("res://data/enemies/elite_warrior.tres")  # boss_feel = 중간 우두머리
const HEAVY := preload("res://data/enemies/heavy.tres")  # 중장병 (슈퍼아머, 배율 0.3)
const DT := 1.0 / 60.0

var player: Player
var atk: AutoAttack
var enemies: Array = []


func before_test() -> void:
	enemies = []
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = GW
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2.ZERO
	atk = AutoAttack.new()
	atk.name = "AutoAttack"
	atk.player = player
	atk.data = GW.attack
	atk.projectile_scene = PROJECTILE_SCENE
	atk.projectile_parent = self
	player.add_child(atk)
	atk.set_physics_process(false)


func _enemy_at(pos: Vector2, data: EnemyData = CHASER) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = data
	add_child(auto_free(e))
	e.health.max = 9999
	e.health.current = 9999
	e.set_physics_process(false)
	e.global_position = pos
	enemies.append(e)
	return e


## 당길 점에서 반지름 0.6만큼 바깥 (끌릴 자리).
func _pull_x() -> float:
	var p := GW.attack.melee_pull
	return GW.attack.melee_range * ComboSteps.at(GW.attack.step_range_mults, 3, 1.0) * p.reach_share + p.radius * 0.6


func _pull_at(step: int, delay: float = 0.4) -> int:
	atk.chain_step = step
	return MeleePull.on_windup(atk, player.global_position, Vector2.RIGHT, enemies, delay)


func _settle(seconds: float) -> void:
	await get_tree().physics_frame
	for i in int(seconds / DT) + 2:
		for e: Enemy in enemies:
			e._physics_process(DT)


func test_data_only_gwanggaeto_third() -> void:
	var p := GW.attack.melee_pull
	assert_object(p).is_not_null()
	assert_int(p.step).is_equal(3)
	assert_float(p.px).is_equal(50.0)  # 18.9 값 (12-14 되돌림)
	assert_float(p.radius).is_equal(210.0)
	assert_bool(p.grunts_only).is_false()
	assert_bool(p.skip_bosses).is_true()
	for id in ["yi_sun_sin", "sejong", "shin_saimdang"]:
		assert_object((load("res://data/heroes/%s.tres" % id) as HeroData).attack.melee_pull).override_failure_message(id).is_null()


## 1·2타는 끌지 않는다, 3타만.
func test_only_third_hit_pulls() -> void:
	var e := _enemy_at(Vector2(_pull_x(), 0))
	assert_int(_pull_at(1)).is_equal(0)
	assert_int(_pull_at(2)).is_equal(0)
	assert_bool(e.launch.active()).is_false()
	assert_int(_pull_at(3)).is_equal(1)
	assert_bool(e.launch.active()).is_true()


## 끌린 적은 당길 점 쪽으로 약 px만큼 (넘지 않음), 칼이 닿기 전에 선다.
func test_pulls_about_px_toward_the_swing() -> void:
	var p := GW.attack.melee_pull
	var e := _enemy_at(Vector2(_pull_x(), 0))
	var before := e.global_position
	_pull_at(3)
	await _settle(p.time + 0.1)
	var moved := before.x - e.global_position.x
	assert_float(moved).is_between(p.px * 0.8, p.px + 1.0)


## 이미 당길 점에 붙은 적·반지름 밖 적·우두머리는 안 끌린다 (우두머리는 12-09부터 졸병만 규칙으로 빠짐, 그 전엔 배율 0.1).
func test_skips_close_far_and_heavy_scaled() -> void:
	var p := GW.attack.melee_pull
	var reach := GW.attack.melee_range * ComboSteps.at(GW.attack.step_range_mults, 3, 1.0) * p.reach_share
	var near := _enemy_at(Vector2(reach, 0))
	var far := _enemy_at(Vector2(reach + p.radius + 40.0, 0))
	var boss := _enemy_at(Vector2(reach + 120.0, 0), BOSS)
	var b0 := boss.global_position
	_pull_at(3)
	assert_bool(near.launch.active()).is_false()
	assert_bool(far.launch.active()).is_false()
	await _settle(p.time + 0.1)
	assert_float(b0.distance_to(boss.global_position)).is_less_equal(p.px * BOSS.knockback_scale + 1.0)


## 칼이 너무 빨리 닿으면 (end_before 안) 끌지 않는다.
func test_no_pull_when_strike_is_too_soon() -> void:
	var e := _enemy_at(Vector2(_pull_x(), 0))
	assert_int(_pull_at(3, GW.attack.melee_pull.end_before + 0.01)).is_equal(0)
	assert_bool(e.launch.active()).is_false()


## 진짜 연타 길: 3타 예고(_melee)에서 끌린다.
func test_real_chain_third_windup_pulls() -> void:
	var e := _enemy_at(Vector2(_pull_x(), 0))
	atk._melee(player.global_position, Vector2.RIGHT, enemies, 2)
	assert_bool(e.launch.active()).is_false()
	atk._melee(player.global_position, Vector2.RIGHT, enemies, 3)
	assert_bool(e.launch.active()).is_true()


## 이미 크게 날아가는 적은 다시 끌지 않는다 (마무리·큰 기술 날리기를 끊지 않게), 영웅 뒤 적은 안 끌린다.
func test_skips_flying_and_behind() -> void:
	var flying := _enemy_at(Vector2(_pull_x(), 0))
	flying.launch.start(Vector2.RIGHT, 120.0, 0.05, 0.3)
	var behind := _enemy_at(Vector2(-60, 0))
	assert_int(_pull_at(3)).is_equal(0)
	assert_float(flying.launch.dir().x).is_greater(0.9)  # 바깥으로 날아가던 그대로
	assert_bool(behind.launch.active()).is_false()


## 대장급만 빠짐 (12-14): 정예(갑옷이 깨지면 — 갑옷 있는 동안은 예전처럼 안 밀림)·중장병은 배율대로 끌리고, 대장·중간 우두머리는 안 끌린다.
func test_elite_pulled_bosses_not() -> void:
	var elite := _enemy_at(Vector2(_pull_x(), 0), ELITE)
	var armored := _enemy_at(Vector2(_pull_x(), -80), ELITE)
	var heavy := _enemy_at(Vector2(_pull_x(), 40), HEAVY)
	var boss := _enemy_at(Vector2(_pull_x(), -40), BOSS)
	var mid := _enemy_at(Vector2(_pull_x(), 80), MID)
	for e in [elite, heavy]:
		if e.poise:
			e.poise.armor = 0.0  # 갑옷 깨진 정예·중장병
	assert_bool(CritterSwat.is_boss_tier(mid)).is_true()
	var armor_on := armored.poise != null and armored.poise.is_armored()
	assert_int(_pull_at(3)).is_equal(2 if armor_on else 3)
	assert_bool(elite.launch.active()).is_true()
	assert_bool(heavy.launch.active()).is_true()
	assert_bool(armored.launch.active()).is_equal(not armor_on)
	assert_bool(boss.launch.active()).is_false()
	assert_bool(mid.launch.active()).is_false()


## 12-09 값 (졸병만)도 장치는 그대로: grunts_only면 정예도 안 끌린다 (스위치 '끔' 차례).
func test_grunts_only_switch_still_works() -> void:
	var a := GW.attack.duplicate() as BasicAttackData  # 공유 자원은 건드리지 않는다 (검토 12-14)
	a.melee_pull = GW.attack.melee_pull.duplicate() as MeleePullData
	a.melee_pull.grunts_only = true
	atk.data = a
	var elite := _enemy_at(Vector2(_pull_x(), 0), ELITE)
	if elite.poise:
		elite.poise.armor = 0.0  # 갑옷이 깨져도 졸병만이면 안 끌림
	var n := _pull_at(3)
	atk.data = GW.attack
	assert_int(n).is_equal(0)
	assert_bool(elite.launch.active()).is_false()
