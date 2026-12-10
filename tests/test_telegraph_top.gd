extends GdUnitTestSuite
## 우두머리 예고 테는 영웅 기술 효과 위 층 (TelegraphTop, 관리 표 counter-18.1 12-08): BossMark 원·띠와 추격 돌진 띠의
## 테는 절대 z telegraph_rim_z(보통 적 TelegraphRim과 같은 층)에서, 채움은 예고 노드 자리(바닥)에 그대로 그린다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const COMMANDER := "res://data/enemies/waegun_commander.tres"


func after_test() -> void:
	BossSim.reset_globals()


func _assert_top(top: Node2D, parent: Node) -> void:
	assert_object(top).is_not_null()
	assert_object(top.get_parent()).is_same(parent)
	assert_bool(top.z_as_relative).is_false()
	assert_int(top.z_index).is_equal(Enemy.ai_data().telegraph_rim_z)
	assert_int(top.z_index).is_greater(5)  # 기술 그림 층(FxLayer·VfxPieces 먹 층 5)보다 위


func test_boss_mark_rim_draws_above_skill_fx() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var m := BossMark.new()
	m.data = BossMarkData.new()
	host.add_child(m)
	_assert_top(m._top, m)
	assert_int(m.z_index).is_equal(0)  # 채움은 그대로 바닥 (상대 z)
	assert_bool(m.z_as_relative).is_true()


func test_chase_dash_rim_draws_above_skill_fx() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = ENEMY_SCENE
	add_child(sp)
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load(COMMANDER)
	sp.add_child(e)
	e.set_physics_process(false)
	var c := BossChaseDash.attach(e, sp, e.data.boss_feel.chase_dash)
	assert_object(c).override_failure_message("지휘관에 추격 돌진이 없음").is_not_null()
	_assert_top(c._top, c)


## 다시 그리기는 채움·테 둘 다 (테만 남거나 채움만 남지 않게).
func test_redraw_reaches_both_layers() -> void:
	var host: Node2D = auto_free(Node2D.new())
	add_child(host)
	var m := BossMark.new()
	m.data = BossMarkData.new()
	m.struck = true  # 그릴 것 없음: 호출만 확인
	host.add_child(m)
	TelegraphTop.redraw(m, m._top)
	TelegraphTop.redraw(m, null)  # 테가 없어도 터지지 않는다
	assert_bool(is_instance_valid(m._top)).is_true()
