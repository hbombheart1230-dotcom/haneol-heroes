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


## 자세를 다시 예고 중으로 (막는 상태를 먼저 건 뒤 — 무력화·잠금이 예고 시작을 막을 수 있어 직접 놓는다).
func _force_stance(b: Enemy) -> EnemyAttackData:
	var s := _stance()
	b.attack.data = s
	b.attack.state = EnemyAttack.State.WINDUP
	return s


func test_counter_goes_even_when_last_attack_was_same_kind() -> void:
	var b := rig.boss()
	var s := _stance()
	var other := EnemyAttackData.new()
	other.kind = EnemyAttackData.Kind.PULL
	b.attack.set_patterns([s, other])  # 고르는 보스 (공격 둘 이상: 같은 종류 문이 켜짐)
	b.attack.data = s
	b.attack.last_kind = int(EnemyAttackData.Kind.CONE)  # 바로 전에 친 것도 부채꼴
	assert_bool(b.attack.begin_windup(b.global_position, rig.player)).is_true()
	assert_bool(HitCounter.on_hit(b)).is_true()
	assert_object(b.attack.data).is_same(s.on_hit_counter)


func test_not_while_broken() -> void:
	var b := rig.boss()
	BossBreak.open(b)  # 준비 중이라 곧장 무력화
	assert_bool(BossBreak.broken(b)).is_true()
	var s := _force_stance(b)
	assert_bool(HitCounter.on_hit(b)).is_false()
	assert_object(b.attack.data).is_same(s)


func test_not_while_stunned() -> void:
	var b := rig.boss(load("res://data/enemies/waegun_soldier.tres") as EnemyData)  # 우두머리는 기절 면역 — 기절하는 졸병으로
	b.stun(2.0)
	assert_bool(b.is_stunned()).is_true()
	var s := _force_stance(b)
	assert_bool(HitCounter.on_hit(b)).is_false()
	assert_object(b.attack.data).is_same(s)


func test_not_while_big_beat_locked() -> void:
	var b := rig.boss()
	var s := _force_stance(b)
	b.attack.set_meta(BossBigBeat.LOCK, s)
	assert_bool(HitCounter.on_hit(b)).is_false()
	assert_object(b.attack.data).is_same(s)


func test_no_hero_leaves_stance_alone() -> void:
	var b := rig.boss()
	var s := _force_stance(b)
	b.target = null  # 영웅이 없으면 반격 없음 — 자세 그대로
	assert_bool(HitCounter.on_hit(b)).is_false()
	assert_object(b.attack.data).is_same(s)
