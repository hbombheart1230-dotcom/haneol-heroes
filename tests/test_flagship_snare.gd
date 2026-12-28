extends GdUnitTestSuite
## 노량 기함 대장 닻줄 (12-28): 꾸러미가 0.5초로 줄이던 예고를 자료의 0.8초로 지킨다 (0.8초 묶는 기술이라 읽을 틈이 있어야 한다).

const CAPTAIN := preload("res://data/enemies/ny_flagship_captain.tres")
const LANTERN := preload("res://data/enemies/noryang_lantern.tres")


func _shape(src: Array, lv: int) -> Array:
	return CommanderKit.shape(src, CommanderKit.Tier.MID, load("res://data/combat/commander_threat.tres"), lv)


## 뽑기 둘의 모든 짝을 더한 목록 (첫 칸 = 뽑기 없음).
func _lists(e: EnemyData) -> Array:
	var out: Array = [e.patterns]
	var pool: Array = e.boss_feel.draw_pool.skills
	for i in pool.size():
		for j in range(i + 1, pool.size()):
			var src: Array = e.patterns.duplicate()
			src.append_array([pool[i], pool[j]])
			out.append(src)
	return out


func test_snare_keeps_its_windup_whatever_is_drawn() -> void:
	var lists := _lists(CAPTAIN)
	assert_int(lists.size()).is_greater(1)
	for lv in 3:
		for src: Array in lists:
			var seen := 0
			for a: EnemyAttackData in _shape(src, lv):
				if a.root_time > 0.0:
					seen += 1
					assert_float(a.windup).is_equal_approx(0.8, 0.001)
					assert_float(a.root_time).is_equal_approx(0.8, 0.001)
					assert_object(a.follow_up).is_not_null()  # 뒤따르는 한 발 그대로
				elif a.draw_name == "불씨 흩기":  # 닻줄 대신 이것이 0.5초로 줄지 않는다
					assert_float(a.windup).is_equal_approx(1.0, 0.001)
			assert_int(seen).is_equal(1)


## 같은 뽑기를 쓰는 등불 대장: 불씨 흩기가 뽑히면 그것이 큰 공격인 것은 예전 그대로.
func test_lantern_captain_unchanged() -> void:
	for src: Array in _lists(LANTERN):
		var drawn := src.any(func(a: EnemyAttackData) -> bool: return a.draw_name == "불씨 흩기")
		var big := _shape(src, 1).filter(func(a: EnemyAttackData) -> bool: return a.has_meta(CommanderKit.BIG))
		assert_int(big.size()).is_equal(1)
		assert_bool((big[0] as EnemyAttackData).draw_name == "불씨 흩기").is_equal(drawn)
