extends GdUnitTestSuite
## 걷기가 미끄러져 보이던 것 (2026-12-04): 재생 속도는 이동 속도를 따르고, 명량·노량 걷기는 빠르기에 맞춘 fps.

const FAST := ["myeong_ashigaru", "myeong_skull_ninja", "myeong_dark_ninja", "noryang_ashigaru", "noryang_assassin"]


func test_walk_rate_follows_real_speed() -> void:
	assert_float(EnemySprite.walk_rate(221.0, 221.0)).is_equal(1.0)
	assert_float(EnemySprite.walk_rate(132.6, 221.0)).is_equal_approx(0.6, 0.001)
	assert_float(EnemySprite.walk_rate(20.0, 221.0)).is_equal(0.4)
	assert_float(EnemySprite.walk_rate(600.0, 221.0)).is_equal(1.3)


func test_fast_grunts_step_fast_enough() -> void:
	for id in FAST:
		var s := load("res://assets/sprites/%s/%s.tres" % [id, id]) as SpriteSheetSet
		assert_float(s.fps[s.anim_names.find("run")]).override_failure_message(id).is_greater_equal(13.0)
