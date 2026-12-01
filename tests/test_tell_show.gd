extends GdUnitTestSuite
## 바닥 예고 보이기 난이도별 (TellShowData, 2026-12-02 결정 2번 미리 깔기): 기본은 모두 '지금' (게임 그대로).
## 가 = 바닥 예고 없음, 나 = 예고 짧게, 다 = 맞기 마지막 0.4초만. 몸짓만으로 못 읽는 공격은 always_floor로 남긴다.

const HEAVY := preload("res://data/enemies/heavy.tres")


func after_test() -> void:
	TellShowData._cached = null
	EnemyAttack.active_windups = 0


func _rec() -> TellShowData:
	var d := TellShowData.get_default().duplicate() as TellShowData
	d.mode_by_level = PackedInt32Array([0, 3, 1])  # 추천: 보통 지금, 어려움 다, 지옥 가
	TellShowData._cached = d
	return d


func _windup(level: int) -> EnemyAttack:
	var p: Player = auto_free(Player.new())
	var a := EnemyAttack.new(HEAVY.attack, 0.0)
	a.tell_level = level
	assert_bool(a.begin_windup(Vector2.ZERO, p)).is_true()
	return a


func test_default_keeps_the_game_as_it_is() -> void:
	var d := TellShowData.get_default()
	assert_int(d.mode_by_level.size()).is_equal(0)
	for level in 3:
		var a := _windup(level)
		assert_bool(d.floor_visible(a, level)).is_true()
		assert_float(a.windup_left()).is_equal_approx(HEAVY.attack.windup, 0.0001)


func test_recommended_levels() -> void:
	var d := _rec()
	var normal := _windup(0)
	assert_bool(d.floor_visible(normal, 0)).is_true()
	var hard := _windup(1)  # 다: 마지막 0.4초만
	assert_bool(d.floor_visible(hard, 1)).is_false()
	hard.tick(HEAVY.attack.windup - 0.3, Vector2.ZERO, null)
	assert_bool(d.floor_visible(hard, 1)).is_true()
	var hell := _windup(2)  # 가: 바닥 예고 없음
	assert_bool(d.floor_visible(hell, 2)).is_false()
	d.always_floor = PackedStringArray([HEAVY.attack.resource_path])  # 몸짓만으로 못 읽는 공격은 남긴다
	assert_bool(d.floor_visible(hell, 2)).is_true()


func test_short_mode_shortens_the_windup_with_a_floor() -> void:
	var d := _rec()
	d.mode_by_level = PackedInt32Array([0, 2, 2])
	var a := _windup(1)
	assert_float(a.windup_left()).is_equal_approx(maxf(HEAVY.attack.windup * d.short_mult, minf(d.short_min, HEAVY.attack.windup)), 0.0001)
	var x := EnemyAttackData.new()
	x.windup = 0.5
	assert_float(d.windup_for(x, 1)).is_equal_approx(0.5, 0.0001)  # 0.3이 아니라 바닥 (0.6, 이미 더 짧으면 그대로)
	x.windup = 0.2
	assert_float(d.windup_for(x, 1)).is_equal_approx(0.2, 0.0001)  # 이미 짧으면 그대로
	assert_float(d.windup_for(x, 0)).is_equal_approx(0.2, 0.0001)


func test_both_draw_paths_and_the_enemy_level_are_wired() -> void:
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/enemy_art.gd").contains("floor_visible(a, a.tell_level)")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/ranged_telegraph_layer.gd").contains("floor_visible(e.attack, e.attack.tell_level)")).is_true()
	assert_bool(FileAccess.get_file_as_string("res://scripts/combat/enemy.gd").contains("attack.tell_level = difficulty_level")).is_true()


## 스포너가 난이도를 넣는 순간 공격에도 (첫 예고부터).
func test_difficulty_reaches_the_attack_at_once() -> void:
	var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
	e.data = HEAVY
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.difficulty_level = 2
	assert_int(e.attack.tell_level).is_equal(2)
