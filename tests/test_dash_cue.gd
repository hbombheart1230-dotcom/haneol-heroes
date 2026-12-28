extends PilsalWindowRig
## 내달아라 화살촉 (DashCue)과 와키 사슬의 던지는 거리 (29, 읽힘 판 12-24).

const WAKI := "res://data/enemies/waegun_commander.tres"
const FROG := "res://data/enemies/cc_frog.tres"
const GAL := "res://data/enemies/jurchen_chieftain.tres"
const SODA := "res://data/enemies/tsushima_pirate_chief.tres"


func _chain(b: Enemy) -> EnemyAttackData:
	for d in b.attack.patterns:
		if d.debuff and d.debuff.kind == BossDebuffData.Kind.TETHER:
			return d
	return null


## 화살촉 수: 내닫기로 푸는 넷만, 소다는 남은 겹만큼. 두드리기·제 화살촉이 있는 것은 없다.
func test_only_dash_escapes_get_the_arrow() -> void:
	assert_int(DashCue.count(BossTether.new())).is_equal(1)
	assert_int(DashCue.count(BossFling.new())).is_equal(1)
	assert_int(DashCue.count(BossGrab.new())).is_equal(1)
	var f := BossFuse.new()
	assert_int(DashCue.count(f)).is_equal(2)
	f.loops = 1
	assert_int(DashCue.count(f)).is_equal(1)
	assert_int(DashCue.count(BossSwallow.new())).is_equal(0)
	assert_int(DashCue.count(BossDragRun.new())).is_equal(0)
	assert_int(DashCue.count(BossCage.new())).is_equal(0)


func test_it_points_away_or_where_the_thumb_pushes() -> void:
	assert_vector(DashCue.way(Vector2.ZERO, Vector2(0, 200), Vector2.ZERO)).is_equal(Vector2.DOWN)
	assert_vector(DashCue.way(Vector2.ZERO, Vector2(0, 200), Vector2.LEFT)).is_equal(Vector2.LEFT)
	assert_vector(DashCue.way(Vector2.ZERO, Vector2.ZERO, Vector2.ZERO)).is_equal(Vector2.DOWN)


## 내닫기 화살촉에는 붓줄이 붙고 앞에서 쏘아져 나간다. 걸어서 푸는 올가미·우리는 이 그림을 안 쓴다 (count 0).
func test_dash_lines_shoot_out_first() -> void:
	assert_int(HintRule.DATA.dash_lines.size()).is_greater_equal(1)
	assert_float(DashCue.shot(0.0)).is_equal(0.0)
	assert_float(DashCue.shot(HintRule.DATA.dash_shot * 0.5)).is_greater(0.6)
	assert_float(DashCue.shot(1.0)).is_equal(1.0)


## 가리키는 뜻이 참인지: 이 넷은 정말 어느 쪽으로 내달아도 풀린다 (심지는 두 번).
func test_any_direction_really_frees() -> void:
	for path: String in [WAKI, FROG, GAL, SODA]:
		for dir: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			var b := _open(load(path), false, false)
			var d: EnemyAttackData = _chain(b)
			var s := b.data.boss_feel.frenzy_skill
			if d == null:
				d = BossDebuff.fit_chain(s.trade_in if s.trade_in else s.attack, 0)
			player.cc_guard = CcGuard.new()
			player.global_position = b.global_position + Vector2(0, 260)
			b.attack.data = d
			b.attack.state = EnemyAttack.State.RECOVER
			assert_bool(BossDebuff.land(b, d, player)).override_failure_message(path).is_true()
			for n in DashCue.count(BossDebuff.of(b)):
				now += 0.3
				BossDebuff.tick(b)
				PlayerDash.cut(player)
				assert_bool(player.request_dash(dir)).is_true()
				now += DT
				BossDebuff.tick(b)
			assert_object(BossDebuff.of(b)).override_failure_message("%s %s" % [path, dir]).is_null()
			assert_int(int(b.get_meta(BossDebuff.BROKEN, 0))).is_equal(1)
			PlayerDash.cut(player)
			player._skill_invuln = 0.0
			player.dash.charges = player.dash.max_charges
			_drop()


## 풀어낸 답(쏘아져 나가는 화살촉)은 내달아 풀었을 때 한 번만. 시간이 다 되어 끝난 것에는 없다. 그림이 다 나온 뒤 스스로 사라진다.
func test_the_answer_only_for_the_hand() -> void:
	for way: String in ["hand", "time", "time_while_dashing"]:  # 내닫는 중에 저절로 끝난 것(심지가 다 탐)도 풀어낸 것이 아니다
		var by_hand := way == "hand"
		var b := _open(load(WAKI), false, false)
		player.global_position = b.global_position + Vector2(0, 260)
		PlayerDash.cut(player)
		var run := BossTether.new()
		b.set_meta(BossDebuff.META, run)
		var c: DashCue = auto_free(DashCue.new())
		c.hint = HintRule.new(0, true)
		c.run = weakref(run)
		c.boss = weakref(b)
		c.hero = weakref(player)
		c.legs = LassoLegs.new(b)
		c._n = 1
		add_child(c)
		c._process(0.1)
		assert_float(c._win).is_equal(-1.0)
		if way != "time":
			player.dash.charges = 1
			assert_bool(player.request_dash(Vector2.RIGHT)).is_true()
		b.remove_meta(BossDebuff.META)
		if by_hand:
			BossDebuff.broke_free(b, 0.0)
		c._process(0.1)
		assert_bool(c._win >= 0.0).is_equal(by_hand)
		if by_hand:  # 실제로 내달은 쪽으로 쏘아져 나간다
			c._process(0.05)
			assert_float(c._way.dot(Vector2.RIGHT)).is_greater(0.99)
		c._process(DashCue.FADE + 0.02)
		assert_bool(c.is_queued_for_deletion()).is_equal(not by_hand)
		c._process(HintRule.DATA.win_time)
		assert_bool(c.is_queued_for_deletion()).is_true()
		PlayerDash.cut(player)
		_drop()


## 튕겨 날아갈 때는 거슬러 (대장 쪽), 손가락이 어느 쪽을 밀든. 붙잡혔을 때는 던질 쪽 그대로.
func test_a_flung_hero_is_told_to_dash_back() -> void:
	var b := _open(load(WAKI), false, false)
	player.global_position = b.global_position + Vector2(0, 260)
	var c: DashCue = auto_free(DashCue.new())
	for push: Vector2 in [Vector2.ZERO, Vector2.DOWN, Vector2.LEFT]:
		player.set_move_input(push)
		assert_vector(c._want(b, player, BossFling.new())).is_equal_approx(Vector2.UP, Vector2(0.01, 0.01))
	player.set_move_input(Vector2.ZERO)
	var g := BossGrab.new()
	g.aim = Vector2.LEFT
	assert_vector(c._want(b, player, g)).is_equal(Vector2.LEFT)
	_drop()


## 풀어낸 순간 안내 글 자리에 "해냈다" 글이 갈아 끼워진다. 그 사이 다른 글이 떠 있으면 안 건드리고, 안내를 거둔 난이도에서는 안 뜬다.
func test_the_win_word_takes_the_place_of_the_order() -> void:
	for n: String in ["oidang", "murongxi", "shimazu", "galdahap"]:
		var text := FileAccess.get_file_as_string("res://data/enemies/frenzy_skill/%s.tres" % n)
		assert_str(text).override_failure_message(n).contains("win_word = \"")
	for how: String in ["order", "other", "quiet"]:
		var b := _open(load(WAKI), false, false)
		var look := BossDebuffData.new()
		look.word = "내달아라!"
		look.win_word = "빠져나왔다!"
		var c: DashCue = auto_free(DashCue.new())
		c.hint = HintRule.new(2 if how == "quiet" else 0, how != "quiet")
		c.look = look
		c.legs = LassoLegs.new(b)
		BigBeatCueView.stagger(b, "다른 글" if how == "other" else look.word, 2.0, 60, 0.2)
		c._won(b, player)
		var v := BigBeatCueView.of(b)
		assert_str(v.stagger_word).override_failure_message(how).is_equal({"order": "빠져나왔다!", "other": "다른 글", "quiet": "내달아라!"}[how])
		if how == "quiet":
			assert_float(v._done).is_less_equal(0.25)
		BigBeatCueView.dismiss(b)
		_drop()


## 사슬은 멀 때만: 가까우면 다른 수로 바꾸고, 제 거리면 그대로, 어떤 경우에도 멈춰 서지 않는다.
func test_no_chain_in_the_face() -> void:
	for last in [-1, 0, 5, 6]:
		var b := _open(load(WAKI), false, false)
		var chain := _chain(b)
		b.attack.last_kind = last
		b.attack.data = chain
		player.global_position = b.global_position + Vector2(0, chain.min_range + 40.0)
		assert_bool(BossDebuff.too_near(b, chain)).is_false()
		assert_bool(BossDebuff.defers(b)).is_false()
		assert_object(b.attack.data).is_same(chain)
		player.global_position = b.global_position + Vector2(0, 110)
		assert_bool(BossDebuff.defers(b)).is_true()
		assert_object(b.attack.data.debuff).is_null()
		assert_bool(BossDebuff.defers(b)).is_false()  # 다음 틱엔 바뀐 수가 나간다
		_drop()


## 군기는 40초에 한 번: 가까워서 사슬을 접을 때도 기다림을 지킨다 (안 그러면 부순 군기가 곧바로 다시 선다 — 독립 검토 12-24).
func test_the_swap_waits_for_the_flag_too() -> void:
	for ready: bool in [false, true]:
		var b := _open(load(WAKI), false, false)
		var a := b.attack
		var chain := _chain(b)
		var flag: EnemyAttackData = a.patterns.filter(func(x: EnemyAttackData) -> bool: return x.reuse_after > 0.0)[0]
		var combo: EnemyAttackData = a.patterns.filter(func(x: EnemyAttackData) -> bool: return x.debuff == null and x.reuse_after <= 0.0)[0]
		a.last_kind = BossPatternPicker.shape_of(combo)
		a.used_at[BossPatternPicker.key_of(flag)] = a.age - (flag.reuse_after + 1.0 if ready else 1.0)
		a.data = chain
		player.global_position = b.global_position + Vector2(0, 110)
		assert_bool(BossDebuff.defers(b)).is_true()
		if ready:
			assert_object(a.data).is_same(flag)
		else:  # 군기를 당겨 쓰지 않고, 부채바람과 사슬 끝 베기 가운데 방금 친 것이 아닌 쪽으로 메운다
			for last: EnemyAttackData in [combo, chain.follow_up]:
				a.data = chain
				a.last_struck = last
				assert_bool(BossDebuff.defers(b)).is_true()
				assert_object(a.data).is_same(chain.follow_up if last == combo else combo)
				assert_bool(BossDebuff.defers(b)).is_false()
		_drop()


func test_a_locked_chain_is_left_alone() -> void:
	var b := _open(load(WAKI), false, false)
	var chain := _chain(b)
	b.attack.data = chain
	b.attack.set_meta(BossBigBeat.LOCK, chain)
	player.global_position = b.global_position + Vector2(0, 110)
	BossDebuff.defers(b)
	assert_object(b.attack.data).is_same(chain)
	b.attack.remove_meta(BossBigBeat.LOCK)


## 붙잡아 던지기: 잡는 순간 정한 쪽 하나만 가리키고, 정말 그쪽으로 던진다. 손가락을 돌려도 안 바뀐다 (33).
func test_grab_arrow_stays_on_the_throw_side() -> void:
	var b := _open(load(GAL), false, false)
	var d := _chain(b)
	if d == null:
		var s := b.data.boss_feel.frenzy_skill
		d = BossDebuff.fit_chain(s.trade_in if s.trade_in else s.attack, 0)
	player.cc_guard = CcGuard.new()
	player.global_position = b.global_position + Vector2(0, 200)
	b.attack.data = d
	b.attack.state = EnemyAttack.State.RECOVER
	assert_bool(BossDebuff.land(b, d, player)).is_true()
	var run := BossDebuff.of(b) as BossGrab
	var cue := DashCue.new()
	var first := cue._want(b, player, run)
	player.move_input = -first
	assert_vector(cue._want(b, player, run)).is_equal(first)
	for i in 60:
		now += DT
		BossDebuff.tick(b)
		if run.thrown:
			break
	assert_bool(run.thrown).is_true()
	assert_vector(run.way).is_equal(first)
	cue.free()
	player.move_input = Vector2.ZERO
	_drop()


## 붙잡힌 동안 옅어진 영웅 그림은 풀리면 제 값으로, 스스로 투명도를 움직이는 그림은 그대로.
func test_hero_art_hush_gives_back() -> void:
	var fb: Feedback = auto_free(Feedback.new())
	fb.fx = auto_free(FxLayer.new())
	var mine: Node2D = auto_free(Node2D.new())
	var own: Node2D = auto_free(Node2D.new())
	own.modulate.a = 0.5
	var troop := PaintFlashLayer.new()  # 졸병이 치는 섬광 층: 영웅 그림이 아니다
	fb.fx.add_child(troop)
	fb.fx.add_child(mine)
	fb.fx.add_child(own)
	var kept := Feedback.instance
	Feedback.instance = fb
	var h := HeroArtHush.new()
	h.tick(true, 0.05)
	assert_float(mine.modulate.a).is_between(HeroArtHush.LOW + 0.1, 0.9)  # 갑자기 끄지 않는다
	h.tick(true, 0.06)
	assert_float(mine.modulate.a).is_equal_approx(HeroArtHush.LOW, 0.01)
	assert_float(own.modulate.a).is_equal_approx(0.5, 0.01)
	assert_float(troop.modulate.a).is_equal(1.0)
	assert_bool(h.tick(false, 0.2)).is_true()
	assert_float(mine.modulate.a).is_equal(1.0)
	h.tick(true, 0.2)
	h.clear()
	assert_float(mine.modulate.a).is_equal(1.0)
	Feedback.instance = kept


## 다닐 자리 왼쪽 끝: 치켜든 손이 밖이라도 벽 쪽으로 던지지 않고, 화살촉과 날아가는 쪽이 같다.
func test_a_throw_at_the_edge_goes_inward() -> void:
	var b := _open(load(GAL), false, false)
	var s := b.data.boss_feel.frenzy_skill
	var d := BossDebuff.fit_chain(s.trade_in if s.trade_in else s.attack, 0)
	var at := b.global_position
	player.cc_guard = CcGuard.new()
	player.walk_area = PackedVector2Array([at + Vector2(-60, -900), at + Vector2(1200, -900), at + Vector2(1200, 900), at + Vector2(-60, 900)])
	player.global_position = at + Vector2(-50, 0)
	b.attack.data = d
	b.attack.state = EnemyAttack.State.RECOVER
	assert_bool(BossDebuff.land(b, d, player)).is_true()
	var way := (BossDebuff.of(b) as BossGrab).aim
	assert_bool(WalkArea.contains(player.walk_area, player.global_position + way * 120.0)).override_failure_message(str(way)).is_true()
	player.walk_area = PackedVector2Array()
	_drop()


## 35: 화살촉은 팔만 휜다. 끝은 두 팔이 한 점에서 만나 앞으로 뾰족하고(방향이 먼저 읽히게), 두 팔은 길이·굵기가 다르다.
func test_the_head_keeps_one_sharp_tip_and_bends_its_arms() -> void:
	var up: Array = BrushHead.ARMS[0]
	var low: Array = BrushHead.ARMS[1]
	assert_vector(BrushHead.bend(0.0, 0.0, up)).is_equal(Vector2(0.5, 0.0))
	assert_vector(BrushHead.bend(0.0, 0.0, low)).is_equal(Vector2(0.5, 0.0))
	for arm: Array in BrushHead.ARMS:
		for d: float in [0.02, 0.05]:  # 끝 언저리는 그림 그대로
			assert_vector(BrushHead.bend(d, 0.1, arm)).is_equal_approx(Vector2(0.5 - d, float(arm[0]) * 0.1), Vector2.ONE * 0.015)
		var a := BrushHead.bend(0.0, 0.0, arm)
		var m := BrushHead.bend(0.5, BrushHead.SLOPE * 0.5, arm)
		var b := BrushHead.bend(1.0, BrushHead.SLOPE, arm)
		assert_float(absf((b - a).normalized().cross(m - a))).is_greater(0.025)
		assert_float(absf(m.y) / (0.5 - m.x)).is_less(BrushHead.SLOPE)  # 끝 각이 곧은 V보다 좁다
	assert_float(BrushHead.bend(1.0, 0.4, up).x).is_less(BrushHead.bend(1.0, 0.4, low).x)
	assert_float(BrushHead.line_thick(1.0)).is_less(0.25)  # 붓줄도 앞이 모인다
	assert_float(BrushHead.line_thick(0.0)).is_equal(1.0)
	var h := BrushHead.new()
	h.put(Vector2.ZERO, 0.0, Vector2(84, 76), Color.BLACK, Color.WHITE)
	h.line(Vector2.ZERO, Vector2(90, 0), 30.0, Color.BLACK, Color.WHITE)
	assert_int(h._ink.uvs.size()).is_equal(h._ink.points.size())
	assert_int(h._ink.colors.size()).is_equal(h._ink.points.size())
	for k in h._ink.indices:
		assert_int(k).is_less(h._ink.points.size())
