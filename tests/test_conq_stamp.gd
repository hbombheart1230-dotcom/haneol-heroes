extends CardsV4Rig
## 정복자의 옥새 (사용자 12-27 "너무 늦게 나오고"): 0장부터 첫 쿵에 바로 하나가 찍히고, 같은 옥새가 둘째 쿵과 쾅에 더 깊이 눌린다. 변형 위에서도 두 번 찍히지 않는다.

const DT := 1.0 / 60.0
const FULL := {&"conq_power": 3, &"conq_wide": 3, &"major_aftershock": 1}


var at_once := 0  # 쓴 그 순간 벌써 찍힌 옥새 수
var depths: Array[Vector2] = []  # (눌린 번, 그 깊이)


## 한 번 쓴다. 반환 [옥새, 가장 센 적에게 달려가는 금].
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
			["완성", FULL, [1, 0]], ["번지는 땅", FULL.merged({&"conq_spread": 1}), [1, 0]], ["깊은 옥새", FULL.merged({&"conq_seal": 1}), [1, 1]]]:
		assert_array(await _seals(row[1])).override_failure_message(row[0]).is_equal(row[2])
		assert_int(at_once).override_failure_message(row[0]).is_equal(row[2][0])  # 첫 쿵에 바로
		if row[2][0] == 1:  # 하나가 쿵마다 한 번씩, 갈수록 깊이
			var beats := (ctx.skill as ConquerorSkill).beats
			var deeper := 1 if row[2][1] == 1 else 0  # 깊은 옥새: 쾅 뒤에 한 번 더 꺼진다
			assert_int(depths.size()).override_failure_message(row[0]).is_equal(beats + deeper)
			assert_float(depths[-1].x).is_equal(float(beats))
			for i in range(1, depths.size()):
				assert_float(depths[i].y).override_failure_message(row[0]).is_greater(depths[i - 1].y)
			assert_float(depths[beats - 1].y).is_equal(ConquerorSealFx.BOOM)
			assert_float(depths[-1].y).is_equal(ConquerorSealFx.DEEPEST if deeper else ConquerorSealFx.BOOM)
	SkillGrowthData.mode = 1  # 어려움: 한 줄 넷이라도 첫 장부터
	assert_array(await _seals({&"conq_wide": 1})).is_equal([1, 0])


## 0장은 작게, 넓게 장마다 커진다. 마지막에 가장 깊이, 가장 밝게.
func test_the_seal_grows_with_the_wide_cards() -> void:
	SkillGrowthData.mode = 0
	var d := load("res://data/vfx/skill/gwanggaeto_conqueror_stamp.tres") as SkillVfxData
	var last := 0.0
	for wide in 4:
		var now := ConquerorSealFx.size_at(d, SkillRows.level_for(wide, 0))
		assert_float(now).override_failure_message("%d장: 앞 장보다 눈에 띄게 (열에 하나 넘게) 크다" % wide).is_greater(last * 1.1)
		last = now
	assert_float(ConquerorSealFx.STAY).is_greater_equal(0.4)  # 마지막 쾅 뒤에 글자가 읽힐 만큼 남는다 (메인 12-27)


## 쿵이 셋이든 여섯이든 깊이를 고르게 나누고, 마지막 쾅이 가장 크게 내려간다.
func test_the_last_beat_goes_deepest() -> void:
	for beats: int in [3, 4, 5, 6]:
		var steps: Array[float] = []
		for b in range(1, beats):
			steps.append(ConquerorSealFx.depth_at(float(b) / (beats - 1)) - ConquerorSealFx.depth_at(float(b - 1) / (beats - 1)))
		for i in range(1, steps.size() - 1):
			assert_float(steps[i]).is_equal_approx(steps[0], 0.01)
		assert_float(steps[-1]).is_greater(steps[0])


## 창이 닿기 전엔 아무것도 없고, 닿는 칸에 금빛 없는 음각과 먼지·금. 쿵마다 금빛이 고르게 차고, 쾅에 다 차 번쩍인 뒤 식는다.
func test_the_seal_is_carved_then_fills_with_gold() -> void:
	for beats: int in [3, 6]:
		var seal: ConquerorSealFx = auto_free(ConquerorSealFx.new())
		seal._tex = preload("res://assets/vfx/gw_seal.png")
		add_child(seal)
		seal.press(0.0)
		assert_bool(seal.visible).is_false()
		seal._process(ConquerorSealFx.CONTACT + 0.001)
		assert_bool(seal.visible).is_true()
		var slam := seal._slam
		assert_int(slam.paths.size()).is_equal(4)  # 네 변에서 하나씩
		assert_float(_u(seal, "round_hero")).is_equal(1.0)
		assert_float(_u(seal, "depth")).is_equal(ConquerorSealFx.TAP)  # 닿는 칸에 벌써 읽힌다
		assert_float(_u(seal, "fill")).is_equal(0.0)
		for b in range(1, beats):
			seal.press(float(b) / (beats - 1))
			if b == beats - 1:
				assert_float(_u(seal, "flash")).is_equal(1.0)
			else:
				assert_float(_u(seal, "flash")).is_equal(0.0)
			seal._process(ConquerorSealFx.RUN + 0.001)
			assert_float(_u(seal, "fill")).is_equal_approx(float(b) / (beats - 1), 0.001)
			assert_float(_u(seal, "cool")).is_equal(0.0)
		seal._process(ConquerorSealFx.COOL_AT + ConquerorSealFx.COOL)
		assert_float(_u(seal, "cool")).is_equal(1.0)
		assert_float(_u(seal, "fade")).is_equal_approx(0.0, 0.01)
		assert_float(ConquerorSealFx.COOL_AT + ConquerorSealFx.COOL).is_less(1.0)  # 밝은 판이 1초 넘게 남지 않는다
		assert_object(seal._slam).is_same(slam)  # 먼지와 금은 한 번


func _u(seal: ConquerorSealFx, key: String) -> float:
	return seal._mat.get_shader_parameter(key)


## 옥새의 한가운데 = 갈라짐의 한가운데 (사용자 12-28 "가운데 찍혀야"): 넓게 장 수마다, 완성과 번지는 땅에서도, 잇달아 써도. 네 모서리는 맞는 넓이 안이고, 금은 그 네모에서 뻗는다.
func test_the_seal_is_stamped_on_the_middle_of_the_cracks() -> void:
	for mode in 2:
		SkillGrowthData.mode = mode
		for cards: Dictionary in [{}, {&"conq_wide": 1}, {&"conq_wide": 2}, {&"conq_wide": 3 + mode}, {&"conq_power": 3 + mode, &"conq_wide": 3 + mode}, {&"conq_power": 3 + mode, &"conq_wide": 3 + mode, &"conq_spread": 1}, {&"conq_power": 3 + mode, &"conq_wide": 3 + mode, &"conq_seal": 1}]:
			var c := _build(GW, cards).hero.kit.counter as ConquerorSkill
			ctx.fx = auto_free(FxLayer.new())
			add_child(ctx.fx)
			var fb: Feedback = auto_free(Feedback.new())
			fb.fx = ctx.fx
			add_child(fb)
			ctx.skill = c
			for at: Vector2 in [Vector2(30, -20), Vector2(130, 45)]:  # 잇달아 두 번
				for b in c.beats:
					c._ground(ctx, at, float(b) / (c.beats - 1))
					var seal := ConquerorSealFx.find(ctx, at)
					var ground := GwQuakeGround.find(ctx.fx, at, c.radius + c.ring_edge_px)
					assert_vector(seal.global_position).override_failure_message(str(cards)).is_equal_approx(ground.global_position, Vector2(0.01, 0.01))
					assert_float((ground.material as ShaderMaterial).get_shader_parameter("seal")).is_equal(seal.size * 0.5)
					assert_float(seal.size * 0.5 * sqrt(2.0)).is_less(ground.reach)
			var lasting := ConquerorSealFx.find(ctx, Vector2(130, 45))
			var under := GwQuakeGround.find(ctx.fx, Vector2(130, 45), c.radius + c.ring_edge_px)
			var mat := under.material as ShaderMaterial
			assert_float(mat.get_shader_parameter("seal_gone")).is_equal(0.0)
			lasting._born = 1.0
			lasting._process(ConquerorSealFx.CONTACT)
			lasting._process(ConquerorSealFx.STAY + ConquerorSealFx.FADE * 0.5)  # 옥새가 걷히는 만큼 그 밑의 금이 드러난다: 빈 네모가 안 남는다 (검토 12-28)
			assert_float(mat.get_shader_parameter("seal_gone")).is_equal_approx(0.5, 0.05)
			lasting.free()
			assert_float(mat.get_shader_parameter("seal_gone")).is_equal(1.0)
			var first := GwQuakeGround.find(ctx.fx, Vector2(30, -20), c.radius + c.ring_edge_px)
			assert_float((first.material as ShaderMaterial).get_shader_parameter("seal_gone")).is_equal(1.0)  # 다른 자리에 새로 쓴 때도
			for i in 2:  # 같은 자리에 거듭 써도 새 옥새의 네모는 비어 있다
				c._ground(ctx, Vector2.ZERO, 0.0)
				await get_tree().process_frame
				var again := GwQuakeGround.find(ctx.fx, Vector2.ZERO, c.radius + c.ring_edge_px)
				assert_float((again.material as ShaderMaterial).get_shader_parameter("seal_gone")).is_equal(0.0)
			remove_child(fb)
	SkillGrowthData.mode = 0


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
	ConquerorSealFx.stamp(ctx, c.stamp_vfx, Vector2.ZERO, 0.5, 0)  # 앞 기술의 남은 쿵은 새 옥새를 안 옮긴다
	ConquerorSealFx.stamp(ctx, c.stamp_vfx, Vector2.ZERO, 1.0, 0)
	assert_int(ConquerorSealFx._all(ctx).size()).is_equal(1)
	assert_object(ConquerorSealFx.find(ctx, Vector2(40, 0))).is_not_null()
	assert_int(ConquerorSealFx.find(ctx, Vector2(40, 0)).presses).is_equal(1)
	remove_child(fb)


## 어떤 패로 어떻게 잇달아 써도 王은 늘 갈라짐의 가운데, 한 번에 하나 (사용자 12-28 "막 여기저기 구석에 찍히는데 뭐야"): 변형 셋, 짝패 무너지는 땅과 땅 가르기를 함께 들고, 자리를 옮겨 세 번.
func test_never_two_seals_and_never_off_the_middle() -> void:
	SkillGrowthData.mode = 0
	var quake := {&"quake_heavy": 3, &"quake_wide": 3, &"major_aftershock": 1, &"earth_split": 1}
	for form: Dictionary in [{}, {&"major_restamp": 1}, {&"conq_spread": 1}, {&"conq_seal": 1}]:
		enemies.clear()
		var kit := _build(GW, quake.merged({&"conq_power": 3, &"conq_wide": 3}).merged(form)).hero.kit
		for at: Vector2 in [Vector2(90, 0), Vector2(-60, 70), Vector2(200, -90)]:
			_foe(at, SOLDIER)
		_foe(Vector2(-150, 30), MID)
		var fb: Feedback = auto_free(Feedback.new())
		fb.fx = auto_free(FxLayer.new())
		add_child(fb.fx)
		add_child(fb)
		ctx.fx = fb.fx
		var runs: Array[SkillRun] = []
		var seen := 0
		for i in 150:
			if i in [0, 24, 60]:  # 앞 기술이 다 끝나기 전에 다른 자리에서 또
				player.global_position = Vector2(i * 2.0, i * -1.0)
				ctx.skill = kit.counter
				runs.append(kit.counter.cast(ctx, 1.0))
			if i == 40:
				ctx.skill = kit.tap
				runs.append(kit.tap.cast(ctx, 1.0))
			await get_tree().physics_frame
			for r in runs:
				if not r.finished:
					r.tick(DT)
			var live := ConquerorSealFx._all(ctx)
			assert_int(live.size()).override_failure_message("%s %d틀: 옥새 %d" % [form, i, live.size()]).is_less_equal(1)
			for s in live:
				seen += 1
				var mid := get_children().filter(func(n: Node) -> bool: return n is GwQuakeGround and n.global_position.is_equal_approx(s.global_position))
				assert_int(mid.size()).override_failure_message("%s %d틀: 옥새가 갈라짐의 가운데가 아니다" % [form, i]).is_greater(0)
			var others := get_tree().root.find_children("*", "Node2D", true, false).filter(func(n: Node) -> bool:
				return not n is ConquerorSealFx and not n is FxWarmupLayer and (n as CanvasItem).material is ShaderMaterial and ((n as CanvasItem).material as ShaderMaterial).shader == ConquerorSealFx.SHADER)
			assert_int(others.size()).override_failure_message("%s: 王을 새기는 다른 그림" % form).is_equal(0)
		assert_int(seen).is_greater(60)
		for n in get_children():
			if n is ConquerorSealFx or n is GwQuakeGround or n is DeepSealFx:
				n.free()
		remove_child(fb)
	player.global_position = Vector2.ZERO
