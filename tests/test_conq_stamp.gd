extends CardsV4Rig
## 정복자의 옥새 (사용자 12-27 "너무 늦게 나오고"): 0장부터 첫 쿵에 바로 하나가 찍히고, 같은 옥새가 둘째 쿵과 쾅에 더 깊이 눌린다. 변형 위에서도 두 번 찍히지 않는다.

const DT := 1.0 / 60.0
const FULL := {&"conq_power": 3, &"conq_wide": 3, &"major_aftershock": 1}


var at_once := 0  # 쓴 그 순간 벌써 찍힌 옥새 수
var depths: Array[Vector2] = []  # (눌린 번, 그 깊이)


## 한 번 쓴다. 반환 [내리찍는 옥새, 깊이 박히는 옥새].
func _seals(cards: Dictionary) -> Array:
	enemies.clear()
	var c := _build(GW, cards).hero.kit.counter as ConquerorSkill
	_foe(Vector2(90, 0), SOLDIER)
	_foe(Vector2(-90, 30), BOSS)
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	ctx.fx = fb.fx
	ctx.skill = c
	var deep := [0]
	var seals: Array[ConquerorSealFx] = []
	depths.clear()
	var on_add := func(n: Node) -> void:
		deep[0] += 1 if n is DeepSealFx else 0
		if n is ConquerorSealFx:
			seals.append(n)
	get_tree().node_added.connect(on_add)
	var run := c.cast(ctx, 1.0)
	at_once = seals.size()
	for i in 130:
		if not seals.is_empty() and is_instance_valid(seals[0]):
			var last := Vector2(seals[0].presses, seals[0]._to)
			if depths.is_empty() or depths[-1] != last:
				depths.append(last)
		await get_tree().physics_frame
		if not run.finished:
			run.tick(DT)
	get_tree().node_added.disconnect(on_add)
	remove_child(fb)
	return [seals.size(), deep[0]]


func test_one_seal_at_every_card_count() -> void:
	SkillGrowthData.mode = 0
	for row: Array in [["0장", {}, [1, 0]], ["넓게 1", {&"conq_wide": 1}, [1, 0]], ["많이 1", {&"conq_power": 1}, [1, 0]], ["넓게 3", {&"conq_wide": 3}, [1, 0]],
			["완성", FULL, [1, 0]], ["번지는 땅", FULL.merged({&"conq_spread": 1}), [1, 0]], ["깊은 옥새", FULL.merged({&"conq_seal": 1}), [0, 1]]]:
		assert_array(await _seals(row[1])).override_failure_message(row[0]).is_equal(row[2])
		assert_int(at_once).override_failure_message(row[0]).is_equal(row[2][0])  # 첫 쿵에 바로
		if row[2][0] == 1:  # 쿵 · 쿵 · 쾅: 하나가 세 번, 갈수록 깊이
			assert_array(depths.map(func(v: Vector2) -> float: return v.y)).override_failure_message(row[0]).is_equal(ConquerorSealFx.DEPTH)
			assert_float(depths[-1].x).is_equal(3.0)
	SkillGrowthData.mode = 1  # 어려움: 한 줄 넷이라도 첫 장부터
	assert_array(await _seals({&"conq_wide": 1})).is_equal([1, 0])


## 0장은 작게, 넓게 장마다 커진다. 마지막에 가장 깊이, 가장 밝게.
func test_the_seal_grows_with_the_wide_cards() -> void:
	SkillGrowthData.mode = 0
	var d := load("res://data/vfx/skill/gwanggaeto_conqueror_stamp.tres") as SkillVfxData
	var last := 0.0
	for wide in 4:
		var now := ConquerorSealFx.size_at(d, SkillRows.level_for(wide, 0))
		assert_float(now).is_greater(last)
		last = now
	assert_float(ConquerorSealFx.DEPTH[2] - ConquerorSealFx.DEPTH[1]).is_greater(ConquerorSealFx.DEPTH[1] - ConquerorSealFx.DEPTH[0])
	assert_float(ConquerorSealFx.GLOW[2]).is_equal(1.0)


## 잇달아 쓰면 앞 옥새는 걷힌다: 글자가 포개지지 않는다.
func test_a_new_cast_replaces_the_old_seal() -> void:
	var c := _build(GW).hero.kit.counter as ConquerorSkill
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	add_child(fb.fx)
	add_child(fb)
	ctx.fx = fb.fx
	for i in 2:
		ConquerorSealFx.stamp(ctx, c.stamp_vfx, Vector2(40.0 * i, 0), 0.0, 0)
	assert_int(ConquerorSealFx._all(ctx).size()).is_equal(1)
	assert_object(ConquerorSealFx.find(ctx, Vector2(40, 0))).is_not_null()
	remove_child(fb)
