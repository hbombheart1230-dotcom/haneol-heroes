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


## 쓰고 비켜도 손해가 아니다: 영웅이 달아나도 길 끝에서 잰 다섯 벼락이 다 떨어지고 다 맞는다 (화면 밖만 빠진다).
func test_a_hero_who_runs_on_still_gets_every_bolt() -> void:
	var rb := _build(GW)
	var foes := []
	for i in 5:
		foes.append(_foe(ThunderRoad.spot(A, B, i, 5), SOLDIER))
	ThunderRoad.strike(rb.hero.kit.charge, ctx, A, B, 5, 0.2, 0.4)
	for i in 100:
		player.global_position += Vector2(342.0 / 60.0, 0)
		await get_tree().physics_frame
	assert_int(foes.filter(func(e: Enemy) -> bool: return _n(e) > 0).size()).is_equal(5)


## 구역을 넘거나 쓰러지면 남은 벼락이 없다.
func test_cancel_drops_the_rest() -> void:
	var rb := _build(GW, {&"pair_road": 1})
	var foe := _foe(ThunderRoad.spot(A, B, 4, 5), SOLDIER)
	ctx.skill = rb.hero.kit.dash
	var run := SynergyState.on_cast(ctx, 1.0)
	ThunderRoad.strike(SynergyThunderRoad.take(ctx), ctx, A, B, 5, 0.2, 0.1)
	await _frames(12)
	assert_bool(run.tick(0.2)).is_false()
	assert_bool(run.cancel()).is_true()
	await _frames(80)
	assert_int(_n(foe)).is_equal(0)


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
