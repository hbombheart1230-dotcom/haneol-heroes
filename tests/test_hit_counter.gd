extends GdUnitTestSuite
## 받아치기 자세 (HitCounter · EnemyAttackData.on_hit_counter, 12-13 공용 — 죽림공): 자세 예고 중 맞으면 곧장 반격(자기 예고로),
## 안 맞으면 아무 일 없음, 기본 끔(다른 적 그대로), 한 자세에 한 번, 무력화 중엔 안 함.

const Rig := preload("res://tests/boss_check_windows_rig.gd")

var rig: Rig


func before_test() -> void:
	rig = Rig.new()
	rig.setup(self)


func after_test() -> void:
	Rig.teardown()


## 자세(예고 길게)와 반격(같은 종류, 예고 짧게).
static func _stance() -> EnemyAttackData:
	var s := EnemyAttackData.new()
	s.kind = EnemyAttackData.Kind.CONE
	s.windup = 1.2
	s.trigger_range = 9999.0
	s.damage = 5
	var c := EnemyAttackData.new()
	c.kind = EnemyAttackData.Kind.CONE
	c.windup = 0.35
	c.trigger_range = 9999.0
	c.radius = 200.0
	c.damage = 8
	s.on_hit_counter = c
	return s


func _boss_in_stance() -> Enemy:
	var b := rig.boss()
	b.attack.set_patterns([_stance()])
	b.attack.last_kind = -1
	assert_bool(b.attack.begin_windup(b.global_position, rig.player)).is_true()
	return b


func test_hit_during_stance_switches_to_counter_with_its_own_windup() -> void:
	var b := _boss_in_stance()
	var stance := b.attack.data
	var serial := b.attack.windup_serial
	b.health.damage(10)
	assert_object(b.attack.data).is_same(stance.on_hit_counter)
	assert_int(int(b.attack.state)).is_equal(int(EnemyAttack.State.WINDUP))
	assert_int(b.attack.windup_serial).is_equal(serial + 1)  # 새 예고 (보이는 짧은 예고)
	assert_float(b.attack._timer).is_less_equal(stance.on_hit_counter.windup + 0.01)
	b.health.damage(10)  # 반격 예고 중 또 맞아도 그대로 (반격엔 자세가 없다)
	assert_object(b.attack.data).is_same(stance.on_hit_counter)


func test_no_hit_means_nothing_happens() -> void:
	var b := _boss_in_stance()
	var stance := b.attack.data
	b.attack.tick(0.5, b.global_position, rig.player)
	assert_object(b.attack.data).is_same(stance)
	assert_int(int(b.attack.state)).is_equal(int(EnemyAttack.State.WINDUP))


func test_default_off_leaves_other_attacks_alone() -> void:
	var b := rig.boss()
	var plain := _stance()
	plain.on_hit_counter = null
	b.attack.set_patterns([plain])
	b.attack.last_kind = -1
	b.attack.begin_windup(b.global_position, rig.player)
	b.health.damage(10)
	assert_object(b.attack.data).is_same(plain)
	assert_bool(HitCounter.on_hit(b)).is_false()


func test_not_while_broken() -> void:
	var b := _boss_in_stance()
	BossBreak.open(b)
	if not BossBreak.broken(b):  # 예고 중이면 무력화가 친 뒤로 밀림 — 그때는 자세가 이미 거둬진 것과 같게 본다
		b.attack.cancel()
	assert_bool(HitCounter.on_hit(b)).is_false()
