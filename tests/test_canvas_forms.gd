extends FormGroundRig
## 사임당 화폭 변형 (32). 변형을 안 고른 완성과 견줘 풀리는 화폭은 떼에서, 조이는 화폭은 대장에서 1.2~1.3배, 반대쪽은 0.7~0.85배 (메인 12-26). [form-ground] 줄에 수를 남긴다.

const SWEEP := &"canvas_unroll"
const FOCUS := &"canvas_clamp"


func test_each_side_wins_its_own_ground() -> void:
	await _compare(&"charge", SWEEP, FOCUS)


## 풀리는 먹은 끝(340 안)까지만, 한 적은 한 번만.
func test_unroll_hits_each_foe_once_inside_the_picture() -> void:
	var rb := _full(&"charge", SWEEP)
	var s := rb.hero.kit.charge as CanvasSkill
	_foe(Vector2(120, 0), SOLDIER)
	_foe(Vector2(0, -300), SOLDIER)
	_foe(Vector2(-390, 0), SOLDIER)
	ctx.skill = s
	CanvasForms._unroll(s, ctx, Vector2.ZERO, minf(s.radius_for(1.0), FoeSpot.SEEK))
	for i in 40:
		await get_tree().physics_frame
	assert_array(enemies.map(func(e: Enemy) -> int: return int(e.get_meta(&"n")))).is_equal([1, 1, 0])


## 조이기 0.1초 전에 못박은 자리를 떠난 대장은 안 맞고, 서 있으면 세 번 맞는다.
func test_a_foe_that_leaves_the_locked_spot_is_missed() -> void:
	for leaves in [false, true]:
		enemies.clear()
		var rb := _full(&"charge", FOCUS)
		var s := rb.hero.kit.charge as CanvasSkill
		var boss := _foe(Vector2(110, 0), UnframedBoss.of(BOSS))
		ctx.skill = s
		CanvasForms._clamp(s, ctx, Vector2.ZERO, 340.0)
		var t := 0.0
		for i in 60:
			await get_tree().physics_frame
			t += 1.0 / 60.0
			if leaves and t > CanvasForms.BEATS[-1] - 0.06:
				boss.global_position = Vector2(-300, 0)
		assert_int(int(boss.get_meta(&"n"))).is_equal(2 if leaves else 3)
		player.free()
