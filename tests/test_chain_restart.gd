extends GdUnitTestSuite
## 사슬 다시 돌기 (EnemyAttackData.chain_restart): 패턴이 하나뿐인 사슬은 끝 고리에 머물러 그것만 되풀이하던 것
## (1장 3연발 대장 넷: 첫 묶음 뒤 셋째 발 0.55초만). 켠 적만 사슬 끝에서 처음으로 돈다.

const DT := 1.0 / 60.0
const CAPTAINS := ["waegun_gunner_captain", "khitan_bow_captain", "jurchen_bow_captain", "cc_hopper_captain"]


func after_test() -> void:
	EnemyAttack.active_windups = 0


func _atk(w: float, restart: bool = false) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.windup = w
	d.radius = 10.0
	d.cooldown = 0.5
	d.recovery = 0.1
	d.follow_gap = 0.1
	d.chain_restart = restart
	return d


## 예고를 거는 순서 (영웅은 멀리: 다 빗나감).
func _order(a: EnemyAttack, seconds: float) -> Array:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(5000, 0)
	var out := []
	var t := 0.0
	while t < seconds:
		if a.state == EnemyAttack.State.READY and a.cooldown_left() <= 0.0 and a.begin_windup(Vector2.ZERO, p):
			out.append(a.data.windup)
		a.tick(DT, Vector2.ZERO, p)
		t += DT
	return out


func test_single_pattern_chain_restarts() -> void:
	var first := _atk(0.9)
	var last := _atk(0.55, true)
	first.follow_up = last
	var a := EnemyAttack.new(first)
	a.set_patterns([first])
	var seq := _order(a, 6.0)
	assert_array(seq.slice(0, 4)).is_equal([0.9, 0.55, 0.9, 0.55])


func test_without_flag_stays_on_last_link() -> void:  # 옛 동작 (켜지 않은 적은 그대로)
	var first := _atk(0.9)
	var last := _atk(0.55)
	first.follow_up = last
	var a := EnemyAttack.new(first)
	a.set_patterns([first])
	assert_array(_order(a, 6.0).slice(0, 4)).is_equal([0.9, 0.55, 0.55, 0.55])


func test_attack_only_enemy_restarts_from_root() -> void:  # 묶음이 없는 적은 처음 공격으로
	var first := _atk(0.9)
	first.follow_up = _atk(0.55, true)
	var a := EnemyAttack.new(first)
	assert_array(_order(a, 6.0).slice(0, 4)).is_equal([0.9, 0.55, 0.9, 0.55])


func test_tail_after_restart_link_still_restarts() -> void:  # 뒤에 고리가 덧붙어도 (StageKnobs 이어치기 한 고리 더)
	var first := _atk(0.9)
	var mid := _atk(0.55, true)
	var tail := _atk(0.7)
	first.follow_up = mid
	mid.follow_up = tail
	var a := EnemyAttack.new(first)
	a.set_patterns([first])
	assert_array(_order(a, 8.0).slice(0, 4)).is_equal([0.9, 0.55, 0.7, 0.9])


## 데이터: 1장 대장 넷 끝 발에 켜져 있다.
func test_captains_restart_volley() -> void:
	for id in CAPTAINS:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var a: EnemyAttackData = d.patterns[0]
		while a.follow_up:
			a = a.follow_up
		assert_bool(a.chain_restart).override_failure_message(id).is_true()


## 묶음이 여럿이면 (어려움+ 뽑기로 늘어남) 사슬 끝에서 다음 것으로 — 늘 처음으로만 돌면 뽑은 기술이 안 나온다 (독립 검토 88207363).
func test_restart_with_drawn_patterns_moves_on() -> void:
	var first := _atk(0.9)
	first.follow_up = _atk(0.55, true)
	var drawn := _atk(0.7)
	var a := EnemyAttack.new(first)
	a.set_patterns([first, drawn])
	assert_array(_order(a, 8.0).slice(0, 4)).is_equal([0.9, 0.55, 0.7, 0.9])
