extends CardsV4Rig
## 0장 낙뢰는 31(3f26f1a6) 그대로: 같은 적을 같은 때 같은 피해로 (메인 12-26). 값은 31에서 이 시험을 돌려 적었다.
## 누른 뒤 멀리 비킨 적도 맞는다 — 변형만 비킨 적을 뺀다.

const GOLD := {  # 모은 정도 → "틱:적:피해"
	0.0: "0:0:10 2:0:3 5:0:5",
	0.5: "0:5:10 2:5:10 3:4:10 5:5:20 6:4:10 7:3:10 9:4:20 10:3:10 11:2:10 11:1:10 13:3:20 14:2:10 14:1:10 15:2:10 15:1:10 17:2:20 17:1:20 18:2:10 18:1:10 19:0:10 21:2:20 21:1:20 22:0:3 24:0:5",
	1.0: "0:0:10 2:0:3 3:2:10 3:1:10 5:0:5 6:2:10 6:1:10 7:5:10 9:2:20 9:1:20 10:5:10 11:3:10 13:5:20 14:3:10 17:3:20 19:4:10 22:4:10 24:4:20 31:3:10 33:3:10 36:3:20 38:2:10 38:1:10 41:2:10 41:1:10 44:2:20 44:1:20 46:5:10 49:5:10 50:2:10 50:1:10 52:5:20 53:2:10 53:1:10 56:2:20 56:1:20 68:0:3 71:0:3 73:0:5",
}


var _cap := []


func before_test() -> void:
	super()
	_cap = [CardFree.on, CardFree.cap_all]
	CardFree.on = false
	CardFree.cap_all = false  # GOLD를 적은 상태. 앞 시험의 전장 차리기가 남긴 범위 상한(340)에 흔들리지 않게


func after_test() -> void:
	CardFree.on = _cap[0]
	CardFree.cap_all = _cap[1]
	super()

func _log(charge: float) -> String:
	enemies.clear()
	SkillGrowthData.mode = 0
	var rb := _build(GW)
	ctx.fx = auto_free(FxLayer.new())
	add_child(ctx.fx)
	var out := PackedStringArray()
	var clock := [0]
	for row: Array in [[Vector2(90, 0), BOSS], [Vector2(-120, 40), SOLDIER], [Vector2(-150, 60), SOLDIER], [Vector2(60, -170), SOLDIER], [Vector2(0, 240), HEAVY], [Vector2(300, 120), SOLDIER]]:
		var e := _foe(row[0], row[1])
		var i := enemies.find(e)
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void:
			out.append("%d:%d:%d" % [clock[0], i, applied]))
	ctx.skill = SkillGrowthData.get_default().scaled_def(rb.hero.kit.charge)
	VfxRng.seed_for_test(3)
	seed(3)
	await get_tree().physics_frame
	ctx.skill.cast(ctx, charge)
	for f in 150:
		clock[0] = f
		if f == 3:  # 첫 벼락 앞뒤로 멀리 비킨다
			enemies[2].global_position += Vector2(-260, 0)
			enemies[0].global_position += Vector2(0, -230)
		await get_tree().physics_frame
	VfxRng.reset()
	return " ".join(out)


func test_the_plain_bolts_hit_as_in_31() -> void:
	for charge: float in [0.0, 0.5, 1.0]:
		var got := await _log(charge)
		assert_str(got).is_equal(GOLD[charge])
