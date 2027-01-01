extends GdUnitTestSuite
## 전체 훑기 최적화 (40): 미리 만드는 것이 정말 미리 만들어지고, 예열하는 글자 크기가 그리는 크기와 같다.


func _warmed(list: Array, part: String, px: int, rim: int) -> bool:
	return list.any(func(t: Array) -> bool: return int(t[2]) == px and int(t[3]) == rim and String(t[1]).contains(part))


## 왼쪽 위 묶음이 싸움 중 처음 그리는 글자: 그리는 곳(_draw_*)과 같은 상수·테두리로 예열한다.
func test_badge_warms_the_sizes_it_draws() -> void:
	var list := HeroBadge.warm_texts()
	assert_bool(_warmed(list, "숨 고르기에서", UiStyle.BODY_PX, 4)).is_true()
	assert_bool(_warmed(list, "연타", UiStyle.NOTE_PX, 4)).is_true()
	assert_bool(_warmed(list, "처치", UiStyle.NOTE_PX, 4)).is_true()
	assert_bool(_warmed(list, "0123456789", UiStyle.NOTE_PX, 5)).is_true()


## 전장 시트는 그림뿐 아니라 칸 묶음(SpriteFrames)까지 판 시작에 만들어져 있고, 전장을 떠나면 함께 놓는다.
func test_stage_builds_sprite_frames_ahead() -> void:
	SheetPreload.stage(load("res://data/stages/hansan_1592.tres"))
	var sheets := SheetPreload._live.duplicate()
	assert_int(sheets.size()).is_greater(3)
	for s: SpriteSheetSet in sheets:
		assert_bool(SpriteSheetSet._cache.has(s.resource_path)).override_failure_message(s.resource_path).is_true()
	SheetPreload.stage(null)
	for s: SpriteSheetSet in sheets:
		assert_bool(SpriteSheetSet._cache.has(s.resource_path)).is_false()


## 조총 납탄 그림은 전장 예열이 모은 그림 안에 있다 (첫 발 때 칠하지 않게).
func test_musket_ball_is_painted_ahead() -> void:
	var ball := load("res://data/enemies/look/musket_ball.tres") as ShotLookData
	var found := FxWarmup.collect([load("res://data/stages/hansan_1592.tres")])
	assert_bool(found["textures"].has(ball.texture())).is_true()


## 게임 소리 묶음에 있는 소리는 합성하지 않고, 묶음이 없으면 예전처럼 여덟 가지를 다 만든다.
func test_synth_only_what_the_bank_lacks() -> void:
	var f: Feedback = auto_free(Feedback.new())
	f.bank = load("res://data/audio/sfx_bank.tres")
	add_child(f)
	assert_int(f._sounds.size()).is_equal(0)
	for kind in SfxSynth.DURATIONS:
		assert_bool(f.bank.has(kind)).is_true()
	var g: Feedback = auto_free(Feedback.new())
	add_child(g)
	assert_int(g._sounds.size()).is_equal(SfxSynth.DURATIONS.size())


## 한 번 고르는 동안 같이 쓰는 셈판은 적마다 따로 센 것과 답이 같다.
func test_seat_board_matches_counting_each_time() -> void:
	var owner_a: Node2D = auto_free(Node2D.new())
	var owner_b: Node2D = auto_free(Node2D.new())
	add_child(owner_a)
	add_child(owner_b)
	var foes: Array[Enemy] = []
	for i in 3:
		var e: Enemy = auto_free(Enemy.new())
		e.data = EnemyData.new()
		e.data.is_boss = true
		foes.append(e)
	var all: Array[SummonCritter] = []
	for i in 9:
		var c: SummonCritter = auto_free(SummonCritter.new())
		c.owner_node = owner_b if i == 8 else owner_a
		c.seat_max = 3
		c.target = foes[i % 2] if i != 5 else null
		add_child(c)
		c.set_physics_process(false)
		if not c.is_in_group(CritterSkill.GROUP):
			c.add_to_group(CritterSkill.GROUP)
		all.append(c)
	for c in all:
		var board := {}
		for e in foes:
			assert_bool(CritterBossRules.seated_out(c, e, board)).is_equal(CritterBossRules.seated_out(c, e))
	assert_bool(CritterBossRules.seated_out(all[5], foes[0])).is_true()
	assert_bool(CritterBossRules.seated_out(all[5], foes[2])).is_false()
