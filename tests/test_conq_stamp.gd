extends CardsV4Rig
## 정복자의 옥새 (사용자 12-26 "정복자에 옥새 안보이는데?"): 패 첫 장부터 한 번 쓸 때 꼭 하나. 0장은 없음. 변형 위에서도 두 번 찍히지 않는다.

const DT := 1.0 / 60.0
const FULL := {&"conq_power": 3, &"conq_wide": 3, &"major_aftershock": 1}


## 화면에 놓인 그림 가운데 옥새만 센다.
class Spy extends VfxDecals:
	var stamp: SkillVfxData
	var seen := 0

	func burst(d: SkillVfxData, pos: Vector2, dir: Vector2 = Vector2.ZERO, level: int = 0, fit_radius: float = 0.0, band_radius: float = 0.0) -> void:
		seen += 1 if d == stamp else 0
		super(d, pos, dir, level, fit_radius, band_radius)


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
	var spy := Spy.new(fb.feel)
	spy.stamp = c.stamp_vfx
	fb.fx.add_child(spy)
	fb.decals = spy
	ctx.fx = fb.fx
	ctx.skill = c
	var deep := [0]
	var on_add := func(n: Node) -> void: deep[0] += 1 if n is DeepSealFx else 0
	get_tree().node_added.connect(on_add)
	var run := c.cast(ctx, 1.0)
	for i in 130:
		await get_tree().physics_frame
		if not run.finished:
			run.tick(DT)
	get_tree().node_added.disconnect(on_add)
	remove_child(fb)
	return [spy.seen, deep[0]]


func test_seal_comes_with_the_first_card_and_only_once() -> void:
	SkillGrowthData.mode = 0
	for row: Array in [["0장", {}, [0, 0]], ["넓게 1", {&"conq_wide": 1}, [1, 0]], ["많이 1", {&"conq_power": 1}, [1, 0]], ["넓게 3", {&"conq_wide": 3}, [1, 0]],
			["완성", FULL, [1, 0]], ["번지는 땅", FULL.merged({&"conq_spread": 1}), [1, 0]], ["깊은 옥새", FULL.merged({&"conq_seal": 1}), [0, 1]]]:
		assert_array(await _seals(row[1])).override_failure_message(row[0]).is_equal(row[2])
	SkillGrowthData.mode = 1  # 어려움: 한 줄 넷이라도 첫 장부터
	assert_array(await _seals({&"conq_wide": 1})).is_equal([1, 0])
