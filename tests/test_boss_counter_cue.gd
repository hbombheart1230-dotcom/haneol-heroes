extends GdUnitTestSuite
## '지금 받아쳐라' 흰 먹 신호 (BossCounter.cue_flash, 메인 12-10): 받아치기 창이 열리는 순간 무기 끝 빛살(WeaponCueFx) + 영웅 쪽
## 칼 높이 흰 붓 획. 금빛·빨강(공격 예고)과 다른 흰색, 짧게 (≤0.3초), 시뮬(GameTime.clock)에선 안 그림.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")

var fx: FxLayer


func before_test() -> void:
	fx = auto_free(FxLayer.new())
	add_child(fx)


func after_test() -> void:
	GameTime.clock = Callable()


func _boss() -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = BOSS
	add_child(auto_free(e))
	e.set_physics_process(false)
	return e


func test_cue_is_white_short_not_gold_or_red() -> void:
	var d := BossCounter.DATA
	assert_bool(d.cue_color.r > 0.9 and d.cue_color.g > 0.9 and d.cue_color.b > 0.9).override_failure_message("흰색").is_true()
	assert_bool(d.cue_color.is_equal_approx(d.color)).is_false()
	assert_float(d.cue_time).is_between(0.15, 0.3)


func test_flash_is_weapon_gleam_and_glint_no_ring() -> void:
	var e := _boss()
	var hero := auto_free(Node2D.new()) as Node2D
	add_child(hero)
	hero.global_position = Vector2(200, 0)
	var before := fx.record_count()
	BossCounter.cue_flash(e, fx, hero, BossCounter.DATA)
	assert_int(fx.record_count()).is_equal(before + 1)  # 칼 쪽 획 하나 (고리 없음)
	assert_bool(fx._fx.any(func(r: Dictionary) -> bool: return r["kind"] == "ring")).is_false()
	assert_int(fx.get_children().filter(func(c: Node) -> bool: return c is WeaponCueFx).size()).is_equal(1)  # 3D 몸이 없어도 뜬다


func test_no_flash_in_sims() -> void:
	var e := _boss()
	GameTime.clock = func() -> float: return 0.0
	BossCounter.cue_flash(e, fx, null, BossCounter.DATA)
	assert_int(fx.record_count()).is_equal(0)
