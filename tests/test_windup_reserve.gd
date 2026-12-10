extends GdUnitTestSuite
## 동시 예고 4 상한을 중간 우두머리 무리와 함께 지킴 (WindupReserve): 중간이 겨눌 수 있는 자리를 졸병에게서 비워 둔다.

const DT := 1.0 / 60.0


func after_test() -> void:
	EnemyAttack.active_windups = 0
	WindupReserve.clear()


func _soldier() -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = EnemyAttackData.Kind.SLAM
	d.trigger_range = 500.0
	d.windup = 0.8
	d.radius = 40.0
	return d


## 졸병: 겨누는 수 + 비워 둔 자리가 상한에 닿으면 기다린다. 중간(bypass_cap)은 그대로 건다.
func test_soldier_yields_reserved_slots() -> void:
	var p: Player = auto_free(Player.new())
	add_child(p)
	p.global_position = Vector2(100, 0)
	var stage := RefCounted.new()
	EnemyAttack.active_windups = 2
	WindupReserve.note(stage, 2)
	var a := EnemyAttack.new(_soldier())
	a.tick(DT, Vector2.ZERO, p)
	assert_int(a.state).is_equal(EnemyAttack.State.READY)  # 2 + 2 = 4: 기다림
	WindupReserve.note(stage, 1)
	a.tick(DT, Vector2.ZERO, p)
	assert_int(a.state).is_equal(EnemyAttack.State.WINDUP)  # 2 + 1 < 4
	var mid_d := _soldier()
	mid_d.bypass_cap = true
	EnemyAttack.active_windups = 3
	WindupReserve.note(stage, 2)
	var m := EnemyAttack.new(mid_d)
	m.tick(DT, Vector2.ZERO, p)
	assert_int(m.state).is_equal(EnemyAttack.State.WINDUP)  # 중간은 상한을 안 봄 (무리 상한은 BossStaging)


func test_for_group() -> void:
	assert_int(WindupReserve.for_group([], 2)).is_equal(0)
	WindupReserve.note(RefCounted.new(), 0)
	assert_int(WindupReserve.slots()).is_equal(0)
