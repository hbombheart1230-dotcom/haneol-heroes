extends GdUnitTestSuite
## 공격 간격이 배율대로 줄어드는가 (12-22 사용자 OK, 버그 고침: 쿨만 곱하면 회복에 가려 간격에 거의 안 닿음 → AttackWaits).
##   대장 빠르기 단계: 빠르게 간격 ≈ 보통 × 0.87, 아주 빠르게 ≈ × 0.75 (대장 맞추기 곱 켬 = 실제 판).
##   광폭 전/후: 간격 ≈ × 0.85 (공격 목록의 예고 + max(회복, 쿨) 합), 걷기 × 1.15. 광폭 시점 '무작위'면 × 0.75·× 1.35 (test_frenzy_roll).
##   12-22 2차: BossSim 판 간격은 다가가기·사거리 몫이 커 대장마다 ×0.61~×1.00으로 들쭉날쭉 → 시험은 공격 목록 합으로 결정적으로,
##   실제 판 단계 비율은 12×3단계 시뮬 표로 본다.
## 결과는 [boss-tempo] 줄.

## 목록 합 기준 (다가가기 몫 없음): 판 간격 목표 ×0.87·×0.75는 시뮬 표로. 12-22 2차 목록 합 ×0.77~0.81·×0.66~0.70.
const FAST := 0.79
const VFAST := 0.68
const FRENZY := 0.85
const TOL := 0.05
## 광폭 비율: 예고가 긴 대장(갈다합·오시와케)은 기다림 곱이 덜 닿는다 (×0.90·×0.91).
const FRENZY_TOL := 0.07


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
		print("[boss-tempo] %-22s level beat normal %.2fs fast x%.2f vfast x%.2f" % [d.id, n, f, v])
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


func test_frenzy_interval_and_walk_ratio() -> void:
	_pin("normal")
	for path in DirAccess.get_files_at("res://data/enemies"):
		if not path.ends_with(".tres"):
			continue
		var d := load("res://data/enemies/" + path) as EnemyData
		if d == null or not d.is_boss or d.boss_feel == null or d.boss_feel.frame == null:
			continue
		var e: Enemy = auto_free(Enemy.new())
		e.data = d
		e.move_speed = maxf(d.move_speed, 100.0)
		e.attack = EnemyAttack.new(d.patterns[0] if not d.patterns.is_empty() else d.attack)
		var f := d.boss_feel.frame
		var before := _beat(d.patterns)
		var after := _beat(BossFrenzy.tuned_for(e, d.patterns))
		var walk0 := e.move_speed
		BossFrame.on_frenzy_return(e, f)
		print("[boss-tempo] %-22s frenzy interval x%.2f walk x%.2f" % [d.id, after / before, e.move_speed / walk0])
		assert_float(after / before).override_failure_message("%s frenzy x%.2f" % [d.id, after / before]).is_between(FRENZY - FRENZY_TOL, FRENZY + FRENZY_TOL)
		assert_float(e.move_speed / walk0).is_equal_approx(f.frenzy_speed_mult, 0.001)
