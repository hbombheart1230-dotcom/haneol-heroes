extends GdUnitTestSuite
## 바닥 위험을 비키는 중에도 적의 예고를 본다 (BotBothEyes, 12-28). 솜씨는 안 바꾸고, 더 아픈 쪽만 고른다.

const PairRun := preload("res://tools/sim/ap/pair_run.gd")


func _tell(damage: int) -> Dictionary:
	var a := EnemyAttack.new()
	a.data = EnemyAttackData.new()
	a.data.damage = damage
	return {"a": a}


func test_off_unless_asked() -> void:
	assert_bool(BotBothEyes.ON).is_false()
	assert_str(BotBothEyes.tick(null, null, [_tell(40)], 0.0)).is_equal("")


func test_the_worst_noticed_tell_counts() -> void:
	assert_float(BotBothEyes.tell_pain([_tell(5), _tell(40), _tell(12)], null)).is_equal(40.0)
	assert_float(BotBothEyes.tell_pain([], null)).is_equal(0.0)


func test_the_arm_is_bot_25_with_only_this_switch() -> void:
	assert_that(PairRun.ARMS["both"]).is_equal({"ver": "v25", "HH_BOT_BOTH": "1"})
	assert_that(PairRun.ARMS["bot25"]).is_equal({"ver": "v25"})
