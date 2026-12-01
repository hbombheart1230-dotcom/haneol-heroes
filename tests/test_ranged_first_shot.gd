extends GdUnitTestSuite
## 원거리 적이 나오자마자 쏘는가 (feel/ranged-first-shot): 영웅이 사거리 안에 있는 채로 나온 적이 예고를 시작하고 쏘기까지 걸리는 시간.
## 예고(windup)는 그대로 거친다. 같은 씨앗 40개로 평균·최대를 잰다 (일제 사격 박자 EnemyAIData.volley_*와 첫 대기 포함).

const DT := 1.0 / 60.0
const CASES := {
	"궁수": "res://data/enemies/archer.tres",
	"여진 궁수": "res://data/enemies/jurchen_archer.tres",
	"활 대장": "res://data/enemies/jurchen_bow_captain.tres",
	"철포병": "res://data/enemies/waegun_gunner.tres",
	"철포 대장": "res://data/enemies/waegun_gunner_captain.tres",
}
var _t := 0.0


func after_test() -> void:
	EnemyAttack.clock = Callable()
	EnemyAttack.active_windups = 0


func _attack_of(d: EnemyData) -> EnemyAttackData:
	var beh := d.behaviour
	if beh and beh.attack:
		return beh.attack
	if d.attack:
		return d.attack
	return d.patterns[0] if not d.patterns.is_empty() else null  # 활 대장·철포 대장: 패턴 첫 공격


## [예고 시작까지, 쏠 때까지] 초. 시작 시각은 판 시각의 임의 지점(박자 위상)에서.
func _first_shot(d: EnemyData, seed_v: int, phase: float) -> Vector2:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(100, 0)
	_t = phase
	EnemyAttack.clock = func() -> float: return _t
	var a := EnemyAttack.new(_attack_of(d), EnemyAttack.first_wait(seed_v, Enemy.AI, true))
	a.ai = Enemy.AI
	a.first_shot_free = Enemy.AI.volley_first_free
	var t0 := _t
	var start := -1.0
	while _t - t0 < 12.0:
		_t += DT
		var was := a.state
		var r := a.tick(DT, Vector2.ZERO, p)
		if start < 0.0 and was == EnemyAttack.State.READY and a.state == EnemyAttack.State.WINDUP:
			start = _t - t0
		if r == EnemyAttack.Result.FIRED:
			return Vector2(start, _t - t0)
	return Vector2(start, 99.0)


func _table(label: String) -> float:
	var worst := 0.0
	for name in CASES:
		var d: EnemyData = load(CASES[name])
		var sum_s := 0.0
		var sum_f := 0.0
		var max_f := 0.0
		for i in 40:
			var r := _first_shot(d, 1000 + i, float(i) * 0.37)
			sum_s += r.x
			sum_f += r.y
			max_f = maxf(max_f, r.y)
		print("[first-shot] %s %s: 예고 시작 평균 %.2f초, 쏘기까지 평균 %.2f초 최대 %.2f초 (예고 %.2f초)" % [label, name, sum_s / 40.0, sum_f / 40.0, max_f, _attack_of(d).windup])
		worst = maxf(worst, max_f - _attack_of(d).windup)
	return worst


func test_ranged_first_shot_before_and_after() -> void:
	var ai: EnemyAIData = Enemy.AI
	var saved := [ai.ranged_first_wait_min, ai.ranged_first_wait_max, ai.volley_first_free]
	ai.ranged_first_wait_min = 0.3  # 예전 값
	ai.ranged_first_wait_max = 1.5
	ai.volley_first_free = false
	var old_worst := _table("예전")
	ai.ranged_first_wait_min = saved[0]
	ai.ranged_first_wait_max = saved[1]
	ai.volley_first_free = saved[2]
	var new_worst := _table("지금")
	assert_float(new_worst).is_less(old_worst)  # 예고 뒤 기다림(예고 길이를 뺀 최대)이 줄었다
	assert_float(new_worst).is_less(0.3)  # 나오자마자: 예고 길이 + 0.3초 안에 쏜다 (예고는 그대로 거침)


func test_first_shot_still_goes_through_the_telegraph() -> void:
	var d: EnemyData = load("res://data/enemies/waegun_gunner.tres")
	var r := _first_shot(d, 1000, 0.0)
	assert_float(r.y - r.x).is_greater_equal(_attack_of(d).windup - 0.03)  # 예고 시작 → 사격 사이는 예고 길이 그대로


func test_first_shot_free_is_used_once() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(100, 0)
	_t = 0.37  # 박자 창 밖
	EnemyAttack.clock = func() -> float: return _t
	var d: EnemyData = load("res://data/enemies/waegun_gunner.tres")
	var a := EnemyAttack.new(_attack_of(d), 0.0)
	a.ai = Enemy.AI
	a.first_shot_free = true
	a.tick(DT, Vector2.ZERO, p)
	assert_bool(a.is_busy()).is_true()  # 박자 밖인데도 첫 예고는 바로
	assert_bool(a.first_shot_free).is_false()  # 한 번 쓰면 꺼진다 (다음부터는 박자)


func _spawned(path: String) -> Enemy:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = load(path)
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_setup_wiring_short_wait_only_for_shooters_and_first_shot_only_for_volley() -> void:
	var archer := _spawned("res://data/enemies/archer.tres")
	assert_float(archer.attack._cooldown).is_less_equal(Enemy.AI.ranged_first_wait_max)  # 원거리: 나오자마자
	var gunner := _spawned("res://data/enemies/waegun_gunner.tres")
	assert_bool(gunner.attack.first_shot_free).is_true()  # 일제 사격 철포병만 박자를 건너뜀
	assert_bool(archer.attack.first_shot_free).is_false()
	var captain := _spawned("res://data/enemies/jurchen_bow_captain.tres")
	assert_float(captain.attack._cooldown).is_less_equal(Enemy.AI.ranged_first_wait_max)  # 사격 패턴 대장도
	var soldier := _spawned("res://data/enemies/waegun_soldier.tres")
	assert_float(soldier.attack._cooldown).is_greater_equal(0.3)  # 근접은 예전 0.3~1.5초 그대로
	var boss := _spawned("res://data/enemies/jurchen_chieftain.tres")
	assert_float(boss.attack._cooldown).is_equal(1.0)  # 우두머리는 예전처럼 1.0초



## 씨앗 없는 적(보통 게임)의 첫 대기도 전역 난수 줄을 쓰지 않는다 (Codex 시험판 11 지적): 전역 줄이 그대로이고 값은 범위 안.
func test_first_wait_without_seed_leaves_the_global_random_line_alone() -> void:
	seed(4242)
	var expect := randf()
	seed(4242)
	var w := EnemyAttack.first_wait(-1, Enemy.AI, false)
	assert_float(randf()).is_equal(expect)
	assert_float(w).is_between(0.3, 1.5)
	var s := EnemyAttack.first_wait(-1, Enemy.AI, true)
	assert_float(s).is_between(Enemy.AI.ranged_first_wait_min, maxf(Enemy.AI.ranged_first_wait_max, Enemy.AI.ranged_first_wait_min))
	assert_float(EnemyAttack.first_wait(7, Enemy.AI, false)).is_equal(EnemyAttack.first_wait(7, Enemy.AI, false))  # 씨앗 있으면 늘 같다
	randomize()  # 고정한 전역 씨앗을 뒤 시험에 남기지 않는다
