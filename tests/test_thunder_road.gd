extends CardsV4Rig
## 짝패 '벼락 길' (32): 천둥이 지난 길에 하늘 벼락 다섯이 처음부터 끝까지 차례로, 그 순간 그 자리의 적이 한 번씩 맞는다.

const A := Vector2(-240, 0)  # 끝 = 영웅 (원점)
const B := Vector2.ZERO


func _n(e: Enemy) -> int:
	return int(e.get_meta(&"n"))


func _frames(n: int) -> void:
	for i in n:
		await get_tree().physics_frame


func test_bolts_land_one_after_another_along_the_path() -> void:
	var rb := _build(GW)
	var head := _foe(ThunderRoad.spot(A, B, 0, 5), SOLDIER)
	var tail := _foe(ThunderRoad.spot(A, B, 4, 5), SOLDIER)
	assert_int(ThunderRoad.strike(rb.hero.kit.charge, ctx, A, B, 5, 0.2, 0.1)).is_equal(2)
	await _frames(20)
	assert_int(_n(head)).is_greater(0)
	assert_int(_n(tail)).is_equal(0)  # 끝은 아직
	await _frames(60)
	assert_int(_n(tail)).is_equal(_n(head))


func test_hits_who_stands_there_then_and_only_once() -> void:
	var rb := _build(GW)
	var left := _foe(ThunderRoad.spot(A, B, 4, 5), SOLDIER)
	var came := _foe(Vector2(0, 400), SOLDIER)
	var mid := _foe(ThunderRoad.spot(A, B, 1, 5).lerp(ThunderRoad.spot(A, B, 2, 5), 0.5), SOLDIER)  # 두 벼락이 다 닿는 자리
	ThunderRoad.strike(rb.hero.kit.charge, ctx, A, B, 5, 0.2, 0.1)
	left.global_position = Vector2(0, -400)
	came.global_position = ThunderRoad.spot(A, B, 3, 5)
	await _frames(80)
	assert_int(_n(left)).is_equal(0)
	assert_int(_n(came)).is_greater(0)
	assert_int(_n(mid)).is_equal(_n(came))
