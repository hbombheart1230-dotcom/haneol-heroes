extends GdUnitTestSuite
## 큰 한 방 (BigHit, 사용자 "맞으면 죽는다" 2026-12-01): 우두머리·중간 우두머리·정예의 피해 20 이상 예고 공격은
## 영웅 최대 체력 대비 보통 30~40%·어려움 45~55%·지옥 65~80% (피해가 클수록 꼭대기 쪽). 작은 공격·사격·졸병은 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := "res://data/enemies/waegun_commander.tres"
const SOLDIER := "res://data/enemies/waegun_soldier.tres"

var sp: EnemySpawner
var player: Player


func before_test() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	player.hero = load("res://data/heroes/yi_sun_sin.tres")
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


func _boss(mode: int) -> Enemy:
	sp.difficulty_mode = mode
	sp.boss_data = UnframedBoss.of(load(BOSS))  # 큰 한 방 공용 규칙 (와키자카는 보스 틀: 필살 사슬만)
	var e := sp.spawn_boss()
	e.set_physics_process(false)
	return e


func _attack(kind: EnemyAttackData.Kind, dmg: int) -> EnemyAttackData:
	var a := EnemyAttackData.new()
	a.kind = kind
	a.damage = dmg
	return a


func test_data_bands() -> void:
	var d := load("res://data/combat/big_hit.tres") as BigHitData
	assert_int(d.min_damage).is_equal(20)
	var lo := [0.25, 0.45, 0.65]  # 보통 30~40% → 25~33% (12-03 시험판 13 보통 맞추기, 세로·씨앗 24 miss50)
	var hi := [0.33, 0.55, 0.8]
	assert_int(d.frac_low_by_level.size()).is_equal(3)
	for i in 3:
		assert_float(d.frac_low_by_level[i]).is_equal_approx(lo[i], 0.001)
		assert_float(d.frac_high_by_level[i]).is_equal_approx(hi[i], 0.001)


func test_big_boss_attack_by_difficulty() -> void:
	var low := _attack(EnemyAttackData.Kind.CHARGE, 20)
	var top := _attack(EnemyAttackData.Kind.SLAM, 32)
	var e := _boss(0)
	for row in [[0, 25, 33], [1, 45, 55], [2, 65, 80]]:  # 체력 100 영웅 (보통 25~33%, 12-03)
		sp.difficulty_mode = row[0]  # 맞는 순간 생성기 난이도를 읽는다
		assert_int(BigHit.damage(e, low, player)).override_failure_message("mode %d low" % row[0]).is_equal(row[1])
		assert_int(BigHit.damage(e, top, player)).override_failure_message("mode %d top" % row[0]).is_equal(row[2])
		var mid := BigHit.damage(e, _attack(EnemyAttackData.Kind.CONE, 26), player)
		assert_int(mid).is_between(row[1], row[2])


## 능력치 배율 공격력 (StatBands meta band_damage)이 큰 한 방에도 먹는다.
func test_band_damage_scales_big_hit() -> void:
	var top := _attack(EnemyAttackData.Kind.SLAM, 32)
	var e := _boss(0)
	var plain := BigHit.damage(e, top, player)
	top.set_meta(&"band_damage", 1.5)
	assert_int(BigHit.damage(e, top, player)).is_between(roundi(plain * 1.5) - 1, roundi(plain * 1.5) + 1)  # 반올림 차 ±1
	assert_int(BigHit.damage(e, top, player)).is_greater(plain + plain / 3)


func test_small_attacks_shots_and_soldiers_stay() -> void:
	var e := _boss(2)
	assert_int(BigHit.damage(e, _attack(EnemyAttackData.Kind.PULL, 12), player)).is_equal(12)  # 작은 공격
	assert_int(BigHit.damage(e, _attack(EnemyAttackData.Kind.SHOOT, 25), player)).is_equal(25)  # 사격
	var s := sp.spawn_at(load(SOLDIER) as EnemyData, Vector2(0, 200))
	s.set_physics_process(false)
	assert_bool(BigHit.applies_to(s)).is_false()  # 졸병
	assert_bool(s.attack == null or not s.attack.hit_damage.is_valid()).is_true()


func test_scales_with_the_hero_max_hp() -> void:
	var e := _boss(0)
	player.health.max = 161  # 큰 체력 예시
	assert_int(BigHit.damage(e, _attack(EnemyAttackData.Kind.CHARGE, 20), player)).is_equal(roundi(161 * BigHit.DATA.frac_low_by_level[0]))


func test_strike_and_marks_use_the_big_hit() -> void:
	var e := _boss(1)
	assert_bool(e.attack.hit_damage.is_valid()).is_true()  # EnemySetup이 건다
	e.attack.data = _attack(EnemyAttackData.Kind.SLAM, 32)
	assert_int(e.attack.damage_for(player)).is_equal(55)
	e.attack.data = _attack(EnemyAttackData.Kind.SLAM, 10)
	assert_int(e.attack.damage_for(player)).is_equal(10)


## 난이도 단계 배율이 작은 공격을 문턱 위로 올리지 않는다 (독립 검토 2075b127: 단계 3에서 15 × 1.3 = 20이 큰 한 방으로 튀던 것).
## 문턱·띠 자리는 배율 전 피해(damage_base)로, 단계 3의 데이터 피해가 더 크면 그대로.
func test_tier_scaling_does_not_cross_the_threshold() -> void:
	var e := _boss(0)
	var curve := load("res://data/difficulty/curve.tres") as DifficultyCurve
	var small := curve._scaled_attack(_attack(EnemyAttackData.Kind.CONE, 16), 3)  # 16 × 1.3 = 21
	assert_int(small.damage).is_greater_equal(20)  # 배율 뒤엔 문턱 위
	assert_int(BigHit.damage(e, small, player)).is_equal(small.damage)  # 그래도 작은 공격
	var big := curve._scaled_attack(_attack(EnemyAttackData.Kind.CHARGE, 20), 3)
	assert_int(BigHit.damage(e, big, player)).is_equal(maxi(big.damage, roundi(player.health.max * BigHit.DATA.frac_low_by_level[0])))  # 띠 바닥 (배율 전 20) — 데이터 피해보다 약해지지는 않음
