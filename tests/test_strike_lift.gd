extends GdUnitTestSuite
## 영웅을 맞힌 공격의 그림만 어두운 막 위·영웅 몸 아래로 (39, StrikeLift). 빗나간 것·나눠 쓰는 층·다른 적의 그림은 그대로, 막이 걷히면 제 층으로.

const ENEMY_SCENE := preload("res://scenes/enemy.tscn")
const DT := 1.0 / 60.0

var player: Player
var cue: HurtCue
var _was: Feedback


func before_test() -> void:
	_was = Feedback.instance
	GameTime.film_ms = 100000
	HeroOcclusion.hero_covered = false
	var f := auto_free(Feedback.new()) as Feedback
	f.fx = auto_free(FxLayer.new())
	f.fx.z_index = 5
	add_child(f.fx)
	add_child(f)
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	player.global_position = Vector2(0, 150)
	cue = auto_free(HurtCue.attach(self, player)) as HurtCue


func after_test() -> void:
	HurtCue.cancel()
	HeroOcclusion.hero_covered = false
	EnemyAttack.active_windups = 0
	EnemyLeap.live = 0
	Feedback.instance = _was
	GameTime.film_ms = -1


func _enemy(id: String) -> Enemy:
	var e: Enemy = ENEMY_SCENE.instantiate()
	e.data = load("res://data/enemies/%s.tres" % id)
	add_child(auto_free(e))
	e.set_physics_process(false)
	e.target = player
	e.global_position = Vector2.ZERO
	return e


## 이 기술을 진짜 길로 끝까지 친다 (예고 → 치는 순간 → 그림).
func _strike(e: Enemy, move: String) -> void:
	for d: EnemyAttackData in e.data.patterns:
		if BossElementFx.move_id(d) == move:
			e.attack.data = d
	assert_str(BossElementFx.move_id(e.attack.data)).is_equal(move)
	e.attack._end_windup()
	e.attack.state = EnemyAttack.State.READY
	assert_bool(e.attack.begin_windup(e.global_position, player)).is_true()
	EnemyActions.on_windup(e)
	EnemyAttackFx.windup(e)
	for i in 300:
		var r := e.attack.tick(DT, e.global_position, player)
		var lead := MetaRef.live(e, StrikeLead.META) as StrikeLead
		if lead and r == EnemyAttack.Result.NONE:
			lead._process(DT)
		if r != EnemyAttack.Result.NONE:
			EnemyActions.on_attack_result(e, r)
			return


func _strokes() -> Array:
	return Feedback.instance.fx.get_children().filter(func(n: Node) -> bool: return (n is ElementStrokeFx or n is FlowRibbonFx) and not n.is_queued_for_deletion())


func _lift() -> StrikeLift:
	return StrikeLift._live if is_instance_valid(StrikeLift._live) else null


func _rises_then_returns(id: String, move: String) -> void:
	var e := _enemy(id)
	_strike(e, move)
	assert_bool(e.attack.last_hit).is_true()
	assert_int(HurtCue.lift_z).is_equal(cue.data.hero_z)
	assert_object(_lift()).is_not_null()
	var mine: Array = _lift()._was.map(func(w: Array) -> Node: return w[0]).filter(func(n: Node) -> bool: return _strokes().has(n))  # 예고 때 몸으로 모이던 획은 이 공격의 그림이 아니다
	assert_int(mine.size()).is_greater(0)
	for n: Node2D in mine:
		assert_int(StrikeLift.z_of(n)).is_between(cue.data.veil_z + 1, cue.data.hero_z)
	GameTime.film_ms += 1000
	cue._step()
	_lift()._process(DT)
	for n: Node2D in mine:
		assert_int(StrikeLift.z_of(n)).is_less(cue.data.veil_z)
	assert_bool(StrikeLift._live.is_queued_for_deletion()).is_true()


## 맞기 전부터 그어 둔 획 (StrikeLead).
func test_the_early_stroke_rises_over_the_veil_then_returns() -> void:
	_rises_then_returns("waegun_commander", "부채바람 세 자락")


## 거인의 그늘 위에 긋는 칸(UnderBody)의 획도 (오이당 앞발): 효과 층이 아니라 대장의 자식이라 막 아래 남아 어두웠다.
func test_the_paw_strokes_under_the_giant_rise_too() -> void:
	var e := _enemy("cc_frog")
	_strike(e, "앞발 후려치기")
	assert_bool(e.attack.last_hit).is_true()
	assert_object(_lift()).is_not_null()
	var under := e.get_node(^"UnderBody").get_children()
	assert_int(under.size()).is_greater(0)
	var up: Array = _lift()._was.map(func(w: Array) -> Node: return w[0])
	assert_bool(under.any(func(n: Node) -> bool: return up.has(n))).is_true()
	_lift().down()
	for n: Node2D in under:
		assert_int(StrikeLift.z_of(n)).is_less(cue.data.veil_z)


## 따로 그리는 쇠사슬도: 고리만 올라오고 막이 걷히면 제 층으로.
func test_the_chain_rises_and_returns() -> void:
	var e := _enemy("waegun_commander")
	_strike(e, "쇠사슬 끌기")
	assert_bool(e.attack.last_hit).is_true()
	var v := MetaRef.live(e, BossDebuff.VIEW) as CanvasItem
	assert_object(v).is_not_null()
	assert_int(StrikeLift.z_of(v)).is_equal(cue.data.hero_z)
	GameTime.film_ms += 1000
	cue._step()
	_lift()._process(DT)
	assert_int(StrikeLift.z_of(v)).is_less(cue.data.veil_z)


## 던지는 줄(쇠사슬·올가미·긴 혀)은 적의 메타와 이번 예고의 번호로 찾는다: 지난 예고의 것은 그대로.
func test_thrown_lines_rise_only_for_this_windup() -> void:
	for key: StringName in StrikeLift.OWN:
		for stale: bool in [false, true]:
			var e := _enemy("waegun_commander")
			e.attack.data = e.data.patterns[0]
			var n: ChainSnareFx = auto_free(ChainSnareFx.new())
			n._serial = e.attack.windup_serial - int(stale)
			n.set_process(false)
			add_child(n)
			e.set_meta(key, n)
			assert_array(StrikeLift._own(e)).override_failure_message("%s %s" % [key, stale]).is_equal([] if stale else [n])


## 맞는 틀에 처음 그어지는 획.
func test_the_stroke_drawn_on_the_hit_rises_too() -> void:
	_rises_then_returns("noryang_shimazu", "칼 베기")


func test_a_miss_raises_nothing() -> void:
	player.global_position = Vector2(0, 900)
	cue.show_hit(false)  # 다른 맞음의 막이 떠 있어도
	var e := _enemy("waegun_commander")
	_strike(e, "부채바람 세 자락")
	assert_bool(e.attack.last_hit).is_false()
	assert_int(_strokes().size()).is_greater(0)
	for n: Node2D in _strokes():
		assert_int(StrikeLift.z_of(n)).is_less(cue.data.veil_z)


## 큰 적에 가린 영웅은 올라오지 않으니 그림도 그대로 (영웅을 덮지 않게).
func test_covered_hero_keeps_everything_down() -> void:
	HeroOcclusion.hero_covered = true
	var e := _enemy("waegun_commander")
	_strike(e, "부채바람 세 자락")
	assert_bool(e.attack.last_hit).is_true()
	for n: Node2D in _strokes():
		assert_int(StrikeLift.z_of(n)).is_less(cue.data.veil_z)


## 나눠 쓰는 층은 제자리, 이 공격의 조각만 옮겨진다. 앞서 떠 있던 조각은 남는다.
func test_only_this_attacks_pieces_leave_the_shared_layer() -> void:
	var e := _enemy("waegun_commander")
	var l := EnemyAttackFx.layer()
	var v := SkillVfxData.new()
	v.decal = PlaceholderTexture2D.new()
	v.decal_time = 1.0
	l.burst(v, Vector2.ZERO)
	var old := l.count()
	assert_int(old).is_greater(0)
	var z := StrikeLift.z_of(l)
	cue.show_hit(false)
	var was := StrikeLift.before(e)
	l.burst(v, Vector2(50, 0))
	var n := StrikeLift.up([StrikeLift.after(e, was)])
	assert_object(n).is_not_null()
	assert_int(l.count()).is_equal(old)
	assert_int(StrikeLift.z_of(l)).is_equal(z)
	var top := StrikeLift.layer(l)
	assert_int(top.count()).is_equal(old)
	assert_int(StrikeLift.z_of(top)).is_equal(cue.data.hero_z)
	n.down()
	assert_int(StrikeLift.z_of(top)).is_equal(z)
	assert_int(top.count()).is_equal(old)  # 남은 조각은 거기서 마저 마른다


## 한 번 만들어 다시 쓰는 터짐(BossHitFx)도 둘째 맞음부터 빠지지 않고, 이어 맞아도 제 층을 잊지 않는다.
func test_reused_burst_rises_every_time_and_keeps_its_own_layer() -> void:
	var e := _enemy("waegun_commander")
	var d := BossHitData.new()
	d.palette = FlowPaletteData.new()
	d.crown = true
	var home := 0
	for i in 3:
		cue.show_hit(false)
		var was := StrikeLift.before(e)
		var n := BossHitFx.play(d, Vector2(0, 100), 80.0, 0.0, e)
		assert_object(n).is_not_null()
		if i == 0:
			home = StrikeLift.z_of(n)
		assert_object(StrikeLift.up([StrikeLift.after(e, was)])).override_failure_message("%d번째" % i).is_not_null()
		assert_int(StrikeLift.z_of(n)).is_equal(cue.data.hero_z)
		GameTime.film_ms += 100
	_lift().down()
	assert_int(StrikeLift.z_of(BossHitFx.seat(d, e))).is_equal(home)


## 나눠 쓰는 층이 꽉 차 묵은 조각이 밀려나도 이 공격의 조각은 옮겨진다.
func test_a_full_shared_layer_still_gives_up_the_new_piece() -> void:
	var e := _enemy("waegun_commander")
	var l := EnemyAttackFx.layer()
	var v := SkillVfxData.new()
	v.decal = PlaceholderTexture2D.new()
	v.decal_time = 1.0
	for i in 60:
		l.burst(v, Vector2(i, 0))
	var full := l.count()
	cue.show_hit(false)
	var was := StrikeLift.before(e)
	l.burst(v, Vector2(500, 0))
	assert_int(l.count()).is_equal(full)
	assert_object(StrikeLift.up([StrikeLift.after(e, was)])).is_not_null()
	assert_int(l.count()).is_equal(full - 1)
	assert_int(StrikeLift.layer(l).count()).is_equal(1)


## 앞서 터져 아직 떠 있는 그림은 다음 공격이 맞아도 올라오지 않는다.
func test_an_older_burst_stays_down() -> void:
	var e := _enemy("waegun_commander")
	var d := BossHitData.new()
	d.palette = FlowPaletteData.new()
	d.crown = true
	var old := BossHitFx.play(d, Vector2(0, 100), 80.0, 0.0, e)
	cue.show_hit(false)
	var was := StrikeLift.before(e)
	assert_object(StrikeLift.up([StrikeLift.after(e, was)])).is_null()
	assert_int(StrikeLift.z_of(old)).is_less(cue.data.veil_z)


## 이어 맞거나 한 틀에 둘이 때리면 앞 그림은 제 층으로 내려가고 마지막 것만 남는다. 때린 적이 죽어도 남는 것이 없다.
func test_next_hit_and_death_leave_nothing_raised() -> void:
	var a := _enemy("waegun_commander")
	var b := _enemy("noryang_shimazu")
	var seen: Array = []
	for e: Enemy in [a, b]:
		cue.show_hit(false)
		var was := StrikeLift.before(e)
		var n := Node2D.new()
		Feedback.instance.fx.add_child(n)
		seen.append([n, StrikeLift.z_of(n)])
		assert_object(StrikeLift.up([StrikeLift.after(e, was)])).is_not_null()
		assert_int(StrikeLift.z_of(n)).is_equal(cue.data.hero_z)
	assert_int(StrikeLift.z_of(seen[0][0])).is_equal(seen[0][1])
	remove_child(b)
	seen[1][0].free()
	GameTime.film_ms += 1000
	cue._step()
	_lift()._process(DT)
	assert_array(_lift()._was).is_empty()
	assert_bool(_lift().is_queued_for_deletion()).is_true()


## 올리는 시간은 막보다 길지 않다.
func test_lift_ends_with_the_veil() -> void:
	var d := HurtCueData.get_default()
	assert_float(d.art_up).is_less_equal(d.hold_big + d.fade + 0.001)


## 예고 때 어두워지는 바닥만으로는 '터진 것'이 아니다. 같은 칸으로 한 바퀴 돌아와도 터진 것은 안다.
func test_bursts_are_counted_not_compared() -> void:
	var e := _enemy("yodong_murongxi")
	var d := BossHitData.new()
	d.palette = FlowPaletteData.new()
	d.jets = true
	d.shade = true
	var n := BossHitFx.play(d, Vector2(0, 100), 60.0, 0.0, e)
	var was := StrikeLift._hits(e)
	n._shade.put(Transform2D.IDENTITY, 0.0, 0.0, 0, 3.0, 1.0, 1.0)
	assert_dict(StrikeLift._hits(e)).is_equal(was)
	for i in d.slots:
		BossHitFx.play(d, Vector2(0, 100), 60.0, 0.0, e)
	assert_int(StrikeLift._hits(e)[n]).is_greater(was[n])


## 곧은 내려베기의 끝은 붓끝처럼 가늘게, 시작의 굵기는 그대로 (시마즈 평타).
func test_the_straight_chop_ends_in_a_point() -> void:
	var d: FlowRibbonData = load("res://data/vfx/flow/shimazu_basic.tres")
	var fx := FlowLineFx.line(Feedback.instance.fx, d, Vector2.ZERO, Vector2.DOWN, 200.0, 100.0, 0, d.tip)
	var wide := func(s: float) -> float: return fx.at(s, 1.0).distance_to(fx.at(s, 0.0))
	assert_float(wide.call(0.2)).is_equal_approx(46.0, 0.01)
	assert_float(wide.call(1.0)).is_less(4.0)
	assert_float(fx.at(1.0, 0.5).x).is_equal_approx(200.0 * (1.0 + d.over), 0.01)


## 세 대장의 칼 획은 앞이 굵고 끝이 가늘다 (좌우가 같은 렌즈 꼴이 아니다).
func test_three_cuts_start_heavy_and_end_thin() -> void:
	for f: String in ["oshiwake_blade", "limanju_blade", "murongxi_cut"]:
		var d: BladeCutData = load("res://data/vfx/flow/%s.tres" % f)
		assert_float(BladeCutFx.thickness(d, 0.25, 100.0)).override_failure_message(f).is_greater(BladeCutFx.thickness(d, 0.8, 100.0) * 1.8)


## 층이 꽉 찬 채로 맞기 전부터 그은 조각도 안다: 묵은 조각이 밀려나 수가 그대로여도, 다른 적의 조각은 건드리지 않고.
func test_an_early_piece_in_a_full_layer_is_known_and_rises() -> void:
	var e := _enemy("waegun_commander")
	var l := EnemyAttackFx.layer()
	var item := func(at: float) -> Dictionary: return {"pos": Vector2(at, 0), "t": 0.0, "life": 1.0}
	for i in 24:
		l._items.append(item.call(i))
	var had := StrikeLift.mark()
	l._items.pop_front()
	var mine: Dictionary = item.call(99.0)
	l._items.append(mine)
	var lead: StrikeLead = auto_free(StrikeLead.new())
	lead._sort(l._items, had, func(_it: Dictionary) -> float: return 0.1)
	assert_int(lead._arts.size()).is_equal(1)
	assert_bool(is_same(lead._arts[0][1], mine)).is_true()
	e.set_meta(StrikeLead.META, lead)
	var items: Array = StrikeLift.after(e, StrikeLift.before(e))["items"]
	e.remove_meta(StrikeLead.META)
	assert_int(items.size()).is_equal(1)
	assert_bool(is_same(items[0][2], mine)).is_true()
	l._items.clear()
