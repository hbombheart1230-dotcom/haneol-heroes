extends GdUnitTestSuite
## 물리 걸음에 그림 줄에 오른 적이 그리기 전에 지워져도 EnemySpriteFrame.flush가 끝난다 (12-23: 지워진 객체가 열쇠인 사전 순회).


func after_test() -> void:
	EnemySpriteFrame.reset()


func test_flush_ends_when_queued_enemy_was_freed() -> void:
	EnemySpriteFrame.reset()
	var gone := Enemy.new()
	var kept: Enemy = auto_free(Enemy.new())
	EnemySpriteFrame._pending[gone] = true
	EnemySpriteFrame._pending[kept] = true
	gone.free()
	EnemySpriteFrame.flush()
	assert_bool(EnemySpriteFrame._pending.is_empty()).is_true()
