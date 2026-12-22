extends GdUnitTestSuite
## 시마즈 십자 베기 2타: 보통 광폭에서 예고를 보고(반응 0.35초) 내닫으면 판정 순간 영웅이 부채 밖이어야 한다 (main 12-22).
## 게임 판정(EnemyAttackHit.contains)을 그대로 쓴다. 서는 자리: 부채 가운데 축의 대장 몸에 붙은 곳과 2타 거리 중간.
## 내닫기는 0.35초에 시작해 남은 예고만큼 나간다 (직선 비례), 방향은 48 가운데 밖이 되는 것. 무적은 안 셈. 순신·광개토.

const LIVE := "res://data/enemies/noryang_shimazu.tres"
const REACT := 0.35
const HEROES := ["yi_sun_sin", "gwanggaeto"]


func after_test() -> void:
	BossSim.reset_globals()


func _cross(list: Array) -> EnemyAttackData:
	for a: EnemyAttackData in list:
		if a.move_name == "십자 베기":
			return a.follow_up
	return null


func _second() -> Array:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	add_child(sp)
	sp.set_physics_process(false)
	var target: Node2D = auto_free(Node2D.new())
	add_child(target)
	sp.target = target
	sp.horde_enabled = false
	var data := BossSpeed.apply(load(LIVE) as EnemyData)  # 게임 StageApply와 같게
	var e: Enemy = sp.spawn_at(data, Vector2.ZERO)
	e.set_physics_process(false)
	var list: Array = data.patterns
	if _cross(list) == null:  # 십자 베기는 단계 목록에 있다 (광폭은 마지막 단계에서)
		for ph in data.phases:
			if _cross(ph.patterns) != null:
				list = ph.patterns
	return [_cross(BossFrenzy.tuned_for(e, list)), e.body_radius * e.size_mult]


## start에서 내닫아 판정 순간 부채 밖인 방향이 있으면 true. a = 판정 자리.
func _gets_out(a: EnemyAttack, start: Vector2, hero: HeroData, windup: float) -> bool:
	var k := clampf((windup - REACT) / hero.dash_duration, 0.0, 1.0)
	for i in 48:
		var p := start + Vector2.from_angle(TAU * i / 48.0) * hero.dash_distance * k
		if not EnemyAttackHit.contains(a, p):
			return true
	return false


func test_second_cross_leaves_time_to_dash_out_in_frenzy() -> void:
	var got := _second()
	var second := got[0] as EnemyAttackData
	var body: float = got[1]
	assert_object(second).is_not_null()
	var spots := [body + 22.0, second.radius * 0.5]
	for id: String in HEROES:
		var hero := load("res://data/heroes/%s.tres" % id) as HeroData
		for d: float in spots:
			var at := Vector2(0, d)
			var a := EnemyAttack.new(second)
			a.aim_origin = Vector2.ZERO
			a.aim_dir = at.normalized()
			a.target_point = at
			var out := _gets_out(a, at, hero, second.windup)
			print("[shimazu-cross] %s spot %.0f windup %.3f dash %.0f/%.2f out %s" % [id, d, second.windup, hero.dash_distance, hero.dash_duration, out])
			assert_bool(out).override_failure_message("%s spot %.0f" % [id, d]).is_true()
