extends GdUnitTestSuite
## 시마즈 십자 베기 2타: 보통 광폭에서도 예고를 보고 내닫기로 자리를 벗어날 수 있어야 한다 (main 12-22).
## 여유 = 실제 광폭 예고 − 반응 0.35 − 내닫기로 벗어나는 시간(가장 느린 영웅의 내닫기, 무적은 안 셈) > 0.

const LIVE := "res://data/enemies/noryang_shimazu.tres"
const REACT := 0.35
const HEROES := ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]


func after_test() -> void:
	BossSim.reset_globals()


func _cross(list: Array) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.move_name == "십자 베기":
			return a.follow_up
	return null


func test_second_cross_leaves_time_to_dash_out_in_frenzy() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	add_child(sp)
	sp.set_physics_process(false)
	var target: Node2D = auto_free(Node2D.new())
	add_child(target)
	sp.target = target
	sp.horde_enabled = false
	var data := BossSpeed.apply(load(LIVE) as EnemyData)  # 게임 StageApply와 같게 (보통 = 기본 빠르기)
	var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
	e.set_physics_process(false)
	var list: Array = data.patterns
	if _cross(list) == null:  # 십자 베기는 단계 목록에 있다 (광폭은 마지막 단계에서)
		for ph in data.phases:
			if _cross(ph.patterns) != null:
				list = ph.patterns
	var second := _cross(BossFrenzy.tuned_for(e, list))
	assert_object(second).is_not_null()
	var dash := 0.0
	for id in HEROES:
		dash = maxf(dash, (load("res://data/heroes/%s.tres" % id) as HeroData).dash_duration)
	var margin := second.windup - REACT - dash
	print("[shimazu-cross] frenzy windup %.3f dash %.2f margin %.3f cooldown %.2f" % [second.windup, dash, margin, second.cooldown])
	assert_float(margin).is_greater(0.0)
