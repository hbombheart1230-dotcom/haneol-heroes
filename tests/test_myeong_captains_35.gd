extends GdUnitTestSuite
## 명량 중장·정예 (12-28 사용자 "정예 왤케 쎄?"): 멀리서 떨어지던 빠른 공격 없음, 큰 한 방의 틈, 두 번 들이치기의 몫.

const RAID := "res://data/enemies/my_raid_warrior.tres"
const ADMIRAL := "res://data/enemies/my_vice_admiral.tres"
const INFERNO := "res://data/enemies/myeong_inferno.tres"
const SHADOW := "res://data/enemies/myeong_shadow.tres"


func _d() -> CommanderThreatData:
	return load("res://data/combat/commander_threat.tres") as CommanderThreatData


func _shape(list: Array, tier: CommanderKit.Tier, lv: int) -> Array:
	return CommanderKit.shape(list, tier, _d(), lv)


func _with(list: Array, meta: StringName) -> Array:
	return list.filter(func(a: EnemyAttackData) -> bool: return a.has_meta(meta))


## 이 공격이 영웅 최대 체력에서 가져가는 몫 (EnemySetup이 거는 BigHit.damage와 같은 규칙, 최대 체력 100).
func _part(a: EnemyAttackData, lv: int) -> float:
	if a.has_meta(CommanderKit.FRAC):
		return CommanderThreatData.frac_at(a.get_meta(CommanderKit.FRAC), lv)
	if BigHit.is_big(a):
		var b := BigHit.DATA
		var t := clampf(float(a.damage - b.min_damage) / float(b.top_damage - b.min_damage), 0.0, 1.0)
		return lerpf(b.frac_low_by_level[lv], b.frac_high_by_level[lv], t)
	return a.damage / 100.0


func test_raid_warrior_quick_attack_is_a_close_cut() -> void:
	var e := load(RAID) as EnemyData
	for lv in 3:
		var out := _shape(e.patterns, CommanderKit.Tier.ELITE, lv)
		assert_int(out.size()).is_equal(2)  # 뛰어들기에서 저절로 만든 작은 내려찍기가 끼지 않는다
		var small := _with(out, CommanderKit.SMALL)
		assert_int(small.size()).is_equal(1)
		var cut := small[0] as EnemyAttackData
		assert_int(int(cut.kind)).is_equal(int(EnemyAttackData.Kind.CONE))
		assert_float(cut.trigger_range).is_equal(200.0)
		assert_float(cut.windup).is_equal(_d().small_windup)
		assert_float(cut.recovery).is_equal(_d().small_recovery)
		assert_float(cut.cooldown).is_equal(_d().small_cooldown)
		assert_float(_part(cut, lv)).is_equal_approx(_d().small_frac_by_level[lv], 0.001)
		var big := _with(out, CommanderKit.BIG)
		assert_int(big.size()).is_equal(1)
		assert_bool((big[0] as EnemyAttackData).leap).is_true()  # 큰 공격은 뛰어들기 그대로


func test_admiral_and_inferno_big_hits_leave_a_gap() -> void:
	var cone := _with(_shape((load(ADMIRAL) as EnemyData).patterns, CommanderKit.Tier.MID, 0), CommanderKit.BIG)[0] as EnemyAttackData
	assert_float(cone.windup).is_equal_approx(1.15, 0.001)
	assert_float(cone.cooldown).is_equal_approx(2.4, 0.001)
	assert_float(cone.follow_up.cooldown).is_equal_approx(2.4, 0.001)  # 피한 자리 다시 친 뒤에도
	assert_float(cone.radius).is_equal(240.0)
	var slam := _with(_shape((load(INFERNO) as EnemyData).patterns, CommanderKit.Tier.MID, 0), CommanderKit.BIG)[0] as EnemyAttackData
	assert_int(int(slam.kind)).is_equal(int(EnemyAttackData.Kind.SLAM))
	assert_float(slam.windup).is_equal_approx(1.0, 0.001)
	assert_float(slam.cooldown).is_equal_approx(2.4, 0.001)
	assert_float(slam.follow_up.cooldown).is_equal_approx(2.4, 0.001)


## 어떤 둘이 뽑혀도: 두 번 들이치기를 다 맞아도 이웃 전장(45 + 45)을 넘지 않고, 화면을 가로지르는 칼 줄 띠는 제 예고 0.9초를 지킨다.
func test_shadow_draws() -> void:
	var e := load(SHADOW) as EnemyData
	var pool: Array = e.boss_feel.draw_pool.skills
	var seen := 0
	for lv in [1, 2]:
		var cap := 2.0 * BigHit.DATA.frac_low_by_level[lv]
		for i in pool.size():
			for j in range(i + 1, pool.size()):
				var src: Array = e.patterns.duplicate()
				src.append_array([pool[i], pool[j]])
				for a: EnemyAttackData in _shape(src, CommanderKit.Tier.MID, lv):
					if a.draw_name == "쌍칼 두 번 들이치기":
						seen += 1
						assert_float(_part(a, lv) + _part(a.follow_up, lv)).is_less_equal(cap + 0.001)
						assert_float(a.windup).is_equal_approx(0.9, 0.001)
						assert_float(a.follow_up.windup).is_equal_approx(0.9, 0.001)
					elif a.draw_name == "칼 줄 띠":
						seen += 1
						assert_float(a.windup).is_equal_approx(0.9, 0.001)
						assert_bool(a.has_meta(CommanderKit.SMALL)).is_false()
	assert_int(seen).is_equal(8)


## 체력은 그대로.
func test_hp_unchanged() -> void:
	for c: Array in [[RAID, 500], [ADMIRAL, 1200], [INFERNO, 1800], [SHADOW, 1000]]:
		assert_int((load(c[0]) as EnemyData).max_hp).is_equal(c[1])
