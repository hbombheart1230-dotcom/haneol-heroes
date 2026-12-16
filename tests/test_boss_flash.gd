extends GdUnitTestSuite
## 대장급 맞음 번쩍 (사용자 12-15 A+B, BossFlashData): 대장급은 flash_time(0.06초)을 실제 시각으로,
## 끝난 뒤 relock_time(0.3초) 동안 다시 번쩍하지 않는다. 잡몹·정예는 예전대로 게임 시간 e._flash.

var _now := 0


## 대장급 판정만 보는 가벼운 적 (장면 없이: data·_flash만 있으면 된다).
class FakeEnemy:
	extends Node
	var data: EnemyData
	var _flash: float = 0.0


func before_test() -> void:
	_now = 100000
	GameTime.clock = func() -> int: return _now


func after_test() -> void:
	GameTime.clock = Callable()


func _enemy(boss: bool, elite: bool = false) -> FakeEnemy:
	var e: FakeEnemy = auto_free(FakeEnemy.new())
	e.data = EnemyData.new()
	e.data.is_boss = boss
	e.data.is_elite = elite
	return e


func test_data_values() -> void:
	var bf := BossFlashData.get_default()
	assert_int(bf.min_tier).is_equal(0)  # 12-16 시험 스위치 '맞음 번쩍·막힘 표시' 새로(기본): 모든 적이 실제 시각 짧은 번쩍 (지금 = 3)
	assert_float(bf.flash_time).is_equal_approx(0.06, 0.0001)
	assert_float(bf.relock_time).is_equal_approx(0.3, 0.0001)


func test_grunt_and_elite_unchanged() -> void:
	var bf := BossFlashData.get_default()
	var was := bf.min_tier
	bf.min_tier = 3  # 스위치 '지금': 대장급만
	for e in [_enemy(false), _enemy(false, true)]:
		BossFlash.hit(e, 0.15)
		assert_float(e._flash).is_equal(0.15)
		assert_bool(e.has_meta(BossFlash.END_MS)).is_false()
		assert_float(BossFlash.left(e, e._flash)).is_equal(0.15)  # 게임 시간 값 그대로
		assert_float(BossFlash.total(e, 0.15)).is_equal(0.15)
	bf.min_tier = was


## 12-16 '회색 X' (스위치 새로): 잡몹도 실제 시각 0.06초 — 멈춤(×0.05)이 한지 실루엣을 늘리지 않는다.
func test_grunt_real_time_flash_when_switch_new() -> void:
	var e := _enemy(false)
	BossFlash.hit(e, 0.15)
	assert_float(BossFlash.left(e, e._flash)).is_equal_approx(0.06, 0.001)
	_now += 70
	assert_float(BossFlash.left(e, 99.0)).is_equal(0.0)


func test_boss_flash_counts_real_time() -> void:
	var e := _enemy(true)
	BossFlash.hit(e, 0.15)
	assert_float(BossFlash.left(e, e._flash)).is_equal_approx(0.06, 0.001)
	assert_float(BossFlash.total(e, 0.15)).is_equal_approx(0.06, 0.0001)
	_now += 30
	assert_float(BossFlash.left(e, 99.0)).is_equal_approx(0.03, 0.001)  # 게임 시간(_flash)이 남아 있어도 실제 시각으로 줄어든다
	_now += 40
	assert_float(BossFlash.left(e, 99.0)).is_equal(0.0)


func test_clearing_game_flash_ends_boss_flash() -> void:
	# 광폭 멈춤(FrenzyFreeze)·칼바람이 e._flash = 0으로 번쩍을 지우면 대장급도 그 자리에서 끝난다
	var e := _enemy(true)
	BossFlash.hit(e, 0.15)
	assert_float(BossFlash.left(e, e._flash)).is_greater(0.0)
	e._flash = 0.0
	assert_float(BossFlash.left(e, e._flash)).is_equal(0.0)


func test_boss_relock_after_flash() -> void:
	var e := _enemy(true)
	BossFlash.hit(e, 0.15)
	var first_end := int(e.get_meta(BossFlash.END_MS))
	_now += 20  # 번쩍 중 다시 맞음: 늘지 않는다
	BossFlash.hit(e, 0.15)
	assert_int(int(e.get_meta(BossFlash.END_MS))).is_equal(first_end)
	_now = first_end + 299  # 끝난 뒤 0.3초 안: 다시 걸리지 않는다
	BossFlash.hit(e, 0.15)
	assert_int(int(e.get_meta(BossFlash.END_MS))).is_equal(first_end)
	assert_float(BossFlash.left(e, 99.0)).is_equal(0.0)
	_now = first_end + 300  # 쉼이 끝나면 다시 번쩍
	BossFlash.hit(e, 0.15)
	assert_float(BossFlash.left(e, 99.0)).is_equal_approx(0.06, 0.001)


func test_continuous_hits_cap_share() -> void:
	# 1프레임(16ms)마다 맞아도 번쩍인 시간 비율은 0.06 / (0.06 + 0.3) 이하, 가장 긴 이어짐은 0.06초
	var e := _enemy(true)
	var lit := 0
	var longest := 0
	var run := 0
	for i in 600:
		BossFlash.hit(e, 0.15)
		if BossFlash.left(e, 99.0) > 0.0:
			lit += 1
			run += 1
			longest = maxi(longest, run)
		else:
			run = 0
		_now += 16
	assert_float(float(lit) / 600.0).is_less_equal(0.06 / 0.36 + 0.01)
	assert_int(longest * 16).is_less_equal(64)
