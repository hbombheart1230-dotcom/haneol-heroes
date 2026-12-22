extends GdUnitTestSuite
## 공격 간격이 배율대로 줄어드는가 (12-22 사용자 OK, 버그 고침: 쿨만 곱하면 회복에 가려 간격에 거의 안 닿음 → AttackWaits).
##   대장 빠르기 단계: 빠르게 간격 ≈ 보통 × 0.87, 아주 빠르게 ≈ × 0.75 (대장 맞추기 곱 켬 = 실제 판).
##   광폭 뒤 빠르기는 test_boss_speed_after (12-22, 본디 × 맞추기 × 뒤 단계 하나).
##   12-22 2차: BossSim 판 간격은 다가가기·사거리 몫이 커 대장마다 ×0.61~×1.00으로 들쭉날쭉 → 시험은 공격 목록 합으로 결정적으로,
##   실제 판 단계 비율은 12×3단계 시뮬 표로 본다.
## 결과는 [boss-tempo] 줄.

## 목록 합 기준 (다가가기 몫 없음): 판 간격 목표 ×0.87·×0.75는 시뮬 표로. 12-22 2차 목록 합 ×0.77~0.81·×0.66~0.70.
const FAST := 0.79
const VFAST := 0.68
const TOL := 0.05
## 12-22 몰아침 (광폭 뒤 기본, 회복 0.40·쉬는 틈 0.35): 목록 합 ×0.45~0.61 (아주 빠르게 값을 바꿨을 때 잰 것, run 51029773201).
const ONSLAUGHT := 0.53
const ONSLAUGHT_TOL := 0.09


func after_test() -> void:
	BossSpeed.set_override = null


func _pin(level: String) -> void:
	var s := (load(BossSpeed.PATH) as BossSpeedSet).duplicate() as BossSpeedSet
	s.pick = load("res://data/combat/boss_speed/%s.tres" % level) as BossSpeedData
	s.toggle_id = &""
	BossSpeed.set_override = s


## 프레임 있는 우두머리 데이터들.
func _bosses() -> Array[EnemyData]:
	var out: Array[EnemyData] = []
	for path in DirAccess.get_files_at("res://data/enemies"):
		if not path.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + path) as EnemyData
		if d and d.is_boss and d.boss_feel and d.boss_feel.frame:
			out.append(d)
	return out


## 고른 단계를 건 사본의 공격 목록 한 바퀴 합 (대장 맞추기 곱 포함 = 실제 판).
func _level_beat(d: EnemyData, level: String) -> float:
	_pin(level)
	return _beat(BossSpeed.apply(d).patterns)


func test_level_interval_ratio() -> void:
	for d in _bosses():
		var n := _level_beat(d, "normal")
		var f := _level_beat(d, "fast") / n
		var v := _level_beat(d, "vfast") / n
		var o := _level_beat(d, "onslaught") / n
		print("[boss-tempo] %-22s level beat normal %.2fs fast x%.2f vfast x%.2f onslaught x%.2f" % [d.id, n, f, v, o])
		assert_float(o).override_failure_message("%s onslaught x%.2f" % [d.id, o]).is_between(ONSLAUGHT - ONSLAUGHT_TOL, ONSLAUGHT + ONSLAUGHT_TOL)
		assert_float(f).override_failure_message("%s fast x%.2f" % [d.id, f]).is_between(FAST - TOL, FAST + TOL)
		assert_float(v).override_failure_message("%s vfast x%.2f" % [d.id, v]).is_between(VFAST - TOL, VFAST + TOL)


## 한 목록의 공격 한 번 몫 합: 예고 + max(회복, 쿨) (이어치기는 이어치기 틈).
static func _beat(list: Array) -> float:
	var s := 0.0
	for p in list:
		var a := p as EnemyAttackData
		while a:
			s += a.windup + maxf(a.recovery, a.follow_gap if a.follow_up else a.cooldown)
			a = a.follow_up
	return s
