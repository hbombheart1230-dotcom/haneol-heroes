extends GdUnitTestSuite
## '지금 받아쳐라' 신호 (12-23): 몸 전체가 밝아짐 + 반격 단추의 시간 테. 고리·빛살·칼 획을 그리지 않는다.
## 모든 반격 창(공격 예고·기꺾 창·필살 답)이 몸 번쩍을 켜야 한다 — 다른 그림이 없으니 빠지면 신호가 없다.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")


func after_test() -> void:
	EnemyAttack.clock = Callable()


func _boss() -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = BOSS
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_body_brightens_only_while_the_window_is_open() -> void:
	var e := _boss()
	var now := [0.0]
	EnemyAttack.clock = func() -> float: return now[0]
	assert_object(BossCounter.glow(e)).is_equal(Color.WHITE)
	BossCounter.flash(e, 0.5)
	assert_object(BossCounter.glow(e)).is_equal(BossCounter.DATA.body_glow)
	assert_bool(BossCounter.open_now(e)).is_false()  # 겉모습만: 휘청 판정은 안 연다
	now[0] = 0.6
	assert_object(BossCounter.glow(e)).is_equal(Color.WHITE)
	var g := BossCounter.DATA.body_glow
	assert_float(minf(g.r, minf(g.g, g.b))).is_greater(1.4)  # 또렷이


func test_every_other_window_flashes_the_body() -> void:
	for p: String in ["res://scripts/combat/boss_check_windows.gd", "res://scripts/combat/pilsal_counter_answer.gd"]:
		assert_str((load(p) as GDScript).source_code).override_failure_message(p).contains("BossCounter.flash(e, ")


func test_no_ring_or_streak_left() -> void:
	for pr in BossCounter.DATA.get_property_list():
		for bad: String in ["ring", "cue_", "glint"]:
			assert_str(String(pr["name"])).not_contains(bad)
