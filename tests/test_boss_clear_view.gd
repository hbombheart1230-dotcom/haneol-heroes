extends GdUnitTestSuite
## 우두머리 가리지 않기 (BossClearView, 메인 12-10 승인): 우두머리가 살아 있으면 가운데 안내 띠는 체력 막대 아래로·옅게,
## 발밑 먹 고리를 덮은 기술 그림은 0.15초 뒤 흐려진다. 우두머리 없음·시뮬(GameTime.clock)에선 그대로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const BOSS := preload("res://data/enemies/waegun_commander.tres")


func after_test() -> void:
	GameTime.clock = Callable()
	BossClearView._frame = -1


func _boss() -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = BOSS
	add_child(auto_free(e))
	e.set_physics_process(false)
	BossClearView._frame = -1
	return e


func test_band_unchanged_without_boss() -> void:
	BossClearView._frame = -1
	assert_vector(BossClearView.band(self, 0.28)).is_equal(Vector2(0.28, 1.0))


func test_band_moves_up_and_fades_during_boss() -> void:
	_boss()
	var d := BossInk.data()
	var bv := BossClearView.band(self, 0.28)
	assert_float(bv.x).is_equal_approx(d.band_boss_y_ratio, 0.0001)
	assert_float(bv.x).is_less(0.28)  # 몸 위쪽 (체력 막대 바로 아래)
	assert_float(bv.y).is_between(0.3, 0.9)  # 옅게, 그래도 읽힘


func test_dead_boss_or_sim_leaves_band() -> void:
	var e := _boss()
	GameTime.clock = func() -> float: return 0.0
	assert_vector(BossClearView.band(self, 0.36)).is_equal(Vector2(0.36, 1.0))  # 시뮬엔 안 함
	GameTime.clock = Callable()
	BossClearView._frame = -1
	assert_bool(BossClearView.boss_fight(self)).is_true()
	e.health.current = 0
	BossClearView._frame = -1
	if e.health.is_dead():
		assert_bool(BossClearView.boss_fight(self)).is_false()


func test_decal_on_feet_fades_after_015() -> void:
	var d := BossInk.data()
	var feet := PackedVector3Array([Vector3(0, 0, 60)])
	assert_float(d.foot_clear_time).is_less_equal(0.15)
	assert_float(BossClearView.decal_alpha(Vector2(20, 0), 200.0, 0.1, feet, d)).is_equal(1.0)  # 처음 0.15초는 그대로
	var t_done := d.foot_clear_time + d.foot_clear_fade
	assert_float(BossClearView.decal_alpha(Vector2(20, 0), 200.0, t_done, feet, d)).is_equal_approx(d.foot_clear_alpha, 0.001)
	assert_float(BossClearView.decal_alpha(Vector2(600, 0), 200.0, t_done, feet, d)).is_equal(1.0)  # 발에서 먼 그림은 그대로
	assert_float(d.foot_clear_alpha).is_less(0.5)


func test_feet_follow_live_boss() -> void:
	var e := _boss()
	e.global_position = Vector2(40, 80)
	BossClearView._frame = -1
	var f := BossClearView.feet(self)
	assert_int(f.size()).is_equal(1)
	assert_float(f[0].x).is_equal(40.0)
	assert_float(f[0].z).is_greater(e.body_radius)
