extends GdUnitTestSuite
## 공격 간격이 배율대로 줄어드는가 (12-22 사용자 OK, 버그 고침: 쿨만 곱하면 회복에 가려 간격에 거의 안 닿음 → AttackWaits).
##   대장 빠르기 단계: 빠르게 간격 ≈ 보통 × 0.87, 아주 빠르게 ≈ × 0.75 (BossSim, 피하는 봇, 같은 씨앗, 대장 맞추기 곱 켬 = 실제 판).
##   12-22 1차: 맞추기 끔이면 와키 보통 1.74초로 예고 바닥·쫓기 몫이 커 배율이 덜 닿음 → 실제 판 값으로 잼.
##   광폭 전/후: 간격 ≈ × 0.85 (공격 목록의 예고 + max(회복, 쿨) 합), 걷기 × 1.15.
## 결과는 [boss-tempo] 줄.

const BOSSES := ["waegun_commander", "noryang_shimazu"]
const YI := "res://data/heroes/yi_sun_sin.tres"
const RUN_S := 60.0
const STEP := 0.5
const FAST := 0.87
const VFAST := 0.75
const FRENZY := 0.85
const TOL := 0.06


func after_test() -> void:
	BossSim.reset_globals()
	BossSpeed.set_override = null
	BossSpeed.tune_override = null


func _pin(level: String) -> void:
	var s := (load(BossSpeed.PATH) as BossSpeedSet).duplicate() as BossSpeedSet
	s.pick = load("res://data/combat/boss_speed/%s.tres" % level) as BossSpeedData
	s.toggle_id = &""
	BossSpeed.set_override = s


## 예고 한 번 주기 (초): 싸운 초 / 예고 시작 수.
func _interval(id: String, level: String) -> float:
	_pin(level)
	var d := ResourceLoader.load("res://data/enemies/%s.tres" % id, "", ResourceLoader.CACHE_MODE_IGNORE_DEEP) as EnemyData
	var sim := BossSim.new(self)
	sim.use_hero(YI, 90.0, 170.0)
	await sim.setup(d, 11)
	sim.run(BossSim.Bot.DODGE, 4.0)  # 등장 멈춤 뒤
	var n0 := int(sim.boss.attack.windup_serial) if is_instance_valid(sim.boss) else 0
	var t := 0.0
	while t < RUN_S and not sim.player.is_dead() and is_instance_valid(sim.boss) and not sim.boss.health.is_dead():
		sim.run(BossSim.Bot.DODGE, STEP)
		t += STEP
	var n := (int(sim.boss.attack.windup_serial) if is_instance_valid(sim.boss) else n0) - n0
	sim.free_all()
	return t / maxf(n, 1)


func test_level_interval_ratio() -> void:
	for id in BOSSES:
		var n: float = await _interval(id, "normal")
		var f: float = await _interval(id, "fast")
		var v: float = await _interval(id, "vfast")
		print("[boss-tempo] %-18s level interval normal %.2fs fast %.2fs (x%.2f) vfast %.2fs (x%.2f)" % [id, n, f, f / n, v, v / n])
		assert_float(f / n).override_failure_message("%s fast x%.2f" % [id, f / n]).is_between(FAST - TOL, FAST + TOL)
		assert_float(v / n).override_failure_message("%s vfast x%.2f" % [id, v / n]).is_between(VFAST - TOL, VFAST + TOL)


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
		assert_float(after / before).override_failure_message("%s frenzy x%.2f" % [d.id, after / before]).is_between(FRENZY - TOL, FRENZY + TOL)
		assert_float(e.move_speed / walk0).is_equal_approx(f.frenzy_speed_mult, 0.001)
