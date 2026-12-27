extends GdUnitTestSuite
## 적장 사냥의 제어 두 조건 (FoeHuntControl, 메인 12-27): 한 대장이 제어를 잇따라 쓰지 않는다 · 한쪽 제어 동안 다른 대장은 제어·큰 기술을 시작하지 않는다.
## 처음 배우는 안내 띠도 사냥에서는 안 뜬다.

var player: Player
var sp: EnemySpawner
var a: Enemy
var b: Enemy


func before_test() -> void:
	BossSim.reset_globals()
	FoeHunt.stop()
	FoeHunt._active = true


func after_test() -> void:
	FoeHunt.stop()
	FirstTimeTip.instance = null
	EnemyAttack.active_windups = 0
	BossSim.reset_globals()


func _atk(control: bool, damage: int = 10, kind: EnemyAttackData.Kind = EnemyAttackData.Kind.SLAM) -> EnemyAttackData:
	var d := EnemyAttackData.new()
	d.kind = kind
	d.damage = damage
	d.trigger_range = 9999.0
	if control:
		d.push_distance = 100.0
	return d


func _two() -> void:
	player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	player.add_child(h)
	add_child(player)
	player.set_physics_process(false)
	sp = auto_free(EnemySpawner.new())
	sp.enemy_scene = load("res://scenes/enemy.tscn")
	sp.target = player
	sp.horde_enabled = false
	sp.difficulty_mode = 2
	add_child(sp)
	sp.set_physics_process(false)
	var ids: Array = FoeHuntIndex.get_default().stages.keys()
	a = _foe(ids[0], Vector2(0, -200))
	b = _foe(ids[1], Vector2(200, 0))


func _foe(stage: Variant, at: Vector2) -> Enemy:
	var e := sp.spawn_at(FoeHuntPlan.boss(StringName(str(stage))), at)
	e.set_physics_process(false)
	e.target = player
	e.attack.hold_left = 0.0
	return e


## 이 목록으로 n번 고르며 제어가 잇따른 수 (첫 타의 종류를 적는 것은 EnemyAttackPhase.begin과 같게).
func _in_a_row(pats: Array[EnemyAttackData], n: int) -> int:
	var atk := EnemyAttack.new(pats[0], 0.0)
	atk.set_patterns(pats)
	var row := 0
	var was := false
	for i in n:
		var now := FoeHuntControl.is_control(atk.data)
		row += int(was and now)
		was = now
		FoeHuntControl.note(atk)
		atk.set_meta(BossPatternPicker.HEAD, atk.data)
		var end := atk.data
		for k in 8:
			if end.follow_up == null:
				break
			end = end.follow_up
		atk.last_kind = BossPatternPicker.shape_of(end)
		atk.age += 3.0
		atk.data = atk.pick_next([80.0, 200.0, 420.0, 700.0][i % 4])
	return row


## 열두 대장 모두, 어려움·지옥·끝의 뽑는 수로, 바탕과 단계 목록마다. 사냥이 아니면 잇따르는 대장이 있다 (시험이 정말 본다는 뜻).
func test_no_commander_uses_two_controls_in_a_row() -> void:
	var loose := 0
	var ids: Array = FoeHuntIndex.get_default().stages.keys()
	assert_int(ids.size()).is_greater_equal(12)
	for id: Variant in ids:
		var base := FoeHuntPlan.boss(StringName(str(id)))
		for level: int in [0, 1, 2, 3]:
			for s in 4:
				var d := BossDraw.apply(base, 100 + s, level, mini(level, 2), mini(level, 2))
				var lists: Array = [d.patterns]
				for ph in d.phases:
					lists.append(ph.patterns)
				for l: Array[EnemyAttackData] in lists:
					if l.size() < 2:
						continue
					assert_bool(l.any(func(x: EnemyAttackData) -> bool: return not FoeHuntControl.is_control(x))).override_failure_message("%s: 제어뿐인 목록" % id).is_true()
					assert_int(_in_a_row(l, 60)).override_failure_message("%s 뽑기 %d 씨앗 %d" % [id, level, s]).is_equal(0)
					FoeHunt._active = false
					loose += _in_a_row(l, 60)
					FoeHunt._active = true
	assert_int(loose).is_greater(0)


## 칼질은 기술이 아니다: 제어 → 칼질 → 제어는 잇따른 것.
func test_a_basic_swing_does_not_count_as_another_skill() -> void:
	var atk := EnemyAttack.new(_atk(true), 0.0)
	FoeHuntControl.note(atk)
	assert_bool(FoeHuntControl.was_control(atk)).is_true()
	atk.data = _atk(false)
	atk.data.set_meta(CommanderBasic.MARK, true)
	FoeHuntControl.note(atk)
	assert_bool(FoeHuntControl.was_control(atk)).is_true()
	atk.data = _atk(false)
	FoeHuntControl.note(atk)
	assert_bool(FoeHuntControl.was_control(atk)).is_false()


## 고르기 밖에서 끼운 제어도 문에서 다른 기술로 바뀐다.
func test_a_swapped_in_control_is_changed_at_the_gate() -> void:
	_two()
	var push := _atk(true)
	var cut := _atk(false, 10, EnemyAttackData.Kind.THRUST)
	a.attack.set_patterns([push, cut])
	a.attack.data = push
	a.attack.set_meta(FoeHuntControl.WAS, true)
	assert_bool(bool(a.attack.big_defer.call())).is_true()
	assert_object(a.attack.data).is_same(cut)
	assert_bool(FoeHuntControl.defers(a)).is_false()


## 한쪽이 제어를 겨누는 동안: 다른 쪽의 제어·큰 기술은 미뤄지고, 가벼운 기술은 나간다. 제어가 끝나면 풀린다.
func test_the_other_commander_waits_during_a_control() -> void:
	_two()
	a.attack.data = _atk(true)
	a.attack.state = EnemyAttack.State.WINDUP
	for hard: EnemyAttackData in [_atk(true), _atk(false, 60)]:
		b.attack.set_patterns([hard])
		b.attack.data = hard
		assert_bool(FoeHuntControl.defers(b)).is_true()
	var light := _atk(false)
	b.attack.set_patterns([light])
	b.attack.data = light
	assert_bool(FoeHuntControl.defers(b)).is_false()
	var big := _atk(false, 60, EnemyAttackData.Kind.THRUST)
	b.attack.set_patterns([big, light])
	b.attack.data = big
	assert_bool(FoeHuntControl.defers(b)).is_true()
	assert_object(b.attack.data).is_same(light)  # 서 있지 않고 가벼운 기술로
	b.attack.set_patterns([big])
	b.attack.data = big
	a.attack.state = EnemyAttack.State.READY
	assert_bool(FoeHuntControl.defers(b)).is_false()
	player.cc_guard.pull(Vector2(50, 0), 0.5)  # 아직 끌리는 중
	assert_bool(FoeHuntControl.defers(b)).is_true()
	player.cc_guard.pull_step(1.0)
	assert_bool(FoeHuntControl.defers(b)).is_false()


## 거꾸로: 다른 대장이 큰 한 방을 겨누는 동안 제어는 미룬다. 큰 한 방끼리는 이 규칙이 안 막는다.
func test_no_control_into_a_big_hit_already_aimed() -> void:
	_two()
	a.attack.data = _atk(false, 60)
	a.attack.state = EnemyAttack.State.WINDUP
	for row: Array in [[_atk(true), true], [_atk(false, 60), false]]:
		b.attack.set_patterns([row[0]])
		b.attack.data = row[0]
		assert_bool(FoeHuntControl.defers(b)).is_equal(row[1])
	a.attack.state = EnemyAttack.State.RECOVER
	b.attack.set_patterns([_atk(true)])
	b.attack.data = b.attack.patterns[0]
	assert_bool(FoeHuntControl.defers(b)).is_false()
	a.attack.data.follow_up = _atk(false, 60)  # 큰 다음 타가 남은 회복
	assert_bool(FoeHuntControl.defers(b)).is_true()
	a.attack._skip_follow = true  # 맞혀서 다음 타를 버렸다: 기다릴 것 없음
	assert_bool(FoeHuntControl.defers(b)).is_false()
	a.attack._skip_follow = false
	a.attack.data.follow_up = _atk(false)
	assert_bool(FoeHuntControl.defers(b)).is_false()
	a.attack.data = _atk(false, 60)  # 회복이 끝나고 큰 다음 타의 예고 앞
	a.attack.state = EnemyAttack.State.READY
	a.attack._chained = true
	a.attack._since_strike = 3.1
	assert_bool(FoeHuntControl.defers(b)).is_true()
	a.attack._since_strike = FoeHuntControl.CHAIN_WAIT + 0.1
	assert_bool(FoeHuntControl.defers(b)).is_false()


## 끌어당기는 바람도 제어: 제어 뒤에 안 불고, 부는 동안 다른 대장이 기다리고, 분 뒤엔 제어가 안 나간다.
func test_the_pulling_wind_counts_as_a_control() -> void:
	_two()
	assert_bool(FoeHuntControl.wind_waits(a)).is_false()
	a.attack.set_meta(FoeHuntControl.WAS, true)
	assert_bool(FoeHuntControl.wind_waits(a)).is_true()
	a.attack.remove_meta(FoeHuntControl.WAS)
	FoeHuntControl.note_wind(a)
	assert_bool(FoeHuntControl.was_control(a.attack)).is_true()
	a.set_meta(BossFarWind.NOW, true)
	b.attack.set_patterns([_atk(true)])
	b.attack.data = b.attack.patterns[0]
	assert_bool(FoeHuntControl.defers(b)).is_true()
	assert_bool(FoeHuntControl.wind_waits(b)).is_true()
	FoeHunt._active = false
	assert_bool(FoeHuntControl.wind_waits(b)).is_false()


## 맞으면 묶는 반격으로 넘어가는 자세는 제어다 (죽림공).
func test_a_stance_with_a_control_counter_is_a_control() -> void:
	var stance := _atk(false)
	assert_bool(FoeHuntControl.is_control(stance)).is_false()
	stance.on_hit_counter = _atk(true)
	stance.on_hit_counter.on_hit_counter = stance.on_hit_counter  # 저를 다시 가리켜도 멈춘다
	assert_bool(FoeHuntControl.is_control(stance)).is_true()
	stance.on_hit_counter.on_hit_counter = null


## 예고가 실제로 시작되는 길 (begin_windup)에서도 적힌다.
func test_the_real_windup_writes_it_down() -> void:
	_two()
	var push := _atk(true)
	push.windup = 0.5
	a.attack.set_patterns([push, _atk(false, 10, EnemyAttackData.Kind.THRUST)])
	a.attack.data = push
	assert_bool(a.attack.begin_windup(a.global_position, player)).is_true()
	assert_bool(FoeHuntControl.was_control(a.attack)).is_true()


## 혼자인 대장과 본편은 그대로.
func test_alone_or_in_the_story_nothing_changes() -> void:
	_two()
	a.attack.data = _atk(true)
	a.attack.state = EnemyAttack.State.WINDUP
	b.attack.data = _atk(false, 60)
	FoeHunt._active = false
	assert_bool(FoeHuntControl.defers(b)).is_false()
	assert_array(FoeHuntControl.pool(b.attack)).is_equal(b.attack.patterns)
	FoeHunt._active = true
	a.health.kill()
	assert_bool(FoeHuntControl.defers(b)).is_false()


## 배우는 안내는 사냥에서 안 뜨고 본 것으로도 안 친다. 그 대장만의 답은 뜬다.
func test_learning_tips_stay_away_in_the_hunt() -> void:
	var seen := GameSettings.tips_seen
	var on := GameSettings.tips_enabled
	GameSettings.settings_path = GameSettings.test_path()
	GameSettings.tips_seen = PackedStringArray()
	GameSettings.tips_enabled = true
	var t: FirstTimeTip = auto_free(FirstTimeTip.new())
	add_child(t)
	for id: StringName in [&"summon_ready", &"boss_break", &"foe_pick"]:
		t.on_event(id)
	assert_int(t._queue.size()).is_equal(0)
	assert_int(GameSettings.tips_seen.size()).is_equal(0)
	t.on_event(&"boss_wall")
	assert_int(t._queue.size()).is_equal(1)
	t.current = t._queue[0]
	t._left = 3.0
	(auto_free(FoeHuntRun.new()) as FoeHuntRun).commander_down(null)  # 대장이 쓰러짐: 떠 있던 답도 걷는다
	assert_int(t._queue.size()).is_equal(0)
	assert_bool(t.is_showing()).is_false()
	FoeHunt._active = false
	t.on_event(&"summon_ready")
	assert_int(t._queue.size()).is_equal(1)
	GameSettings.tips_seen = seen
	GameSettings.tips_enabled = on


## 앞 적장의 효과 그림을 쥔 사본을 놓는다: 원본이 놓인 시트만 버리고, 아직 쓰는 시트 (영웅)는 남긴다.
func test_effect_copies_of_the_last_commander_are_let_go() -> void:
	var tex := ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8))
	var gone := ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8))
	VfxSheets.frames(tex, 2, 2)
	VfxSheets.frames(gone, 2, 2)
	var id := gone.get_instance_id()
	gone = null
	var v := SkillVfxData.new()
	BandMarkFx.light(v)
	EnemyAttackFx.boosted(v, 1.5)
	BossFxFrame._made["시험"] = v
	BossFxFrame.data()._marks[v] = v
	var held: WeakRef = weakref(v)
	v = null
	assert_bool(held.get_ref() != null).is_true()  # assert_object에 넘기면 시험 틀이 붙들고 있다
	FoeHuntSweep.art()
	FoeHuntSweep.cut_sheets()
	assert_bool(held.get_ref() == null).is_true()
	assert_bool(VfxSheets._cache.has(id)).is_false()
	assert_bool(VfxSheets._cache.has(tex.get_instance_id())).is_true()


## 싸움마다 새로 만든 적 자료의 재질과, 놓인 그림 조각의 번호도 쌓이지 않는다. 파일인 적과 살아 있는 조각은 그대로.
func test_per_fight_materials_and_paint_ids_do_not_pile_up() -> void:
	EnemyLook._cache.clear()
	var file: EnemyData = load("res://data/enemies/waegun_captain.tres")
	var copy := file.duplicate() as EnemyData
	copy.rim_color = Color.RED
	EnemyLook.material_for(file)
	EnemyLook.material_for(copy)
	var kept := EnemyLook._cache.keys().filter(func(k: String) -> bool: return k.begins_with("res://"))
	var live := SkillVfxData.new()
	var gone := SkillVfxData.new()
	var ids := [live.get_instance_id(), gone.get_instance_id()]
	StrokeReveal.adopt(live, "yi_sun_sin")
	StrokeReveal.adopt(gone, "yi_sun_sin")
	gone = null
	FoeHuntSweep.art()
	FoeHuntSweep.cut_sheets()
	assert_array(EnemyLook._cache.keys()).is_equal(kept)
	assert_bool(StrokeReveal._vfx.has(ids[0]) and StrokeReveal._adopted.has(ids[0])).is_true()
	assert_bool(StrokeReveal._vfx.has(ids[1]) or StrokeReveal._adopted.has(ids[1])).is_false()
	StrokeReveal.register(null)


## 끝없는 구간 (대장 둘 + 중장): 다른 대장의 제어 동안 협공은 기다리고, 협공이 도는 동안 짝 아닌 대장은 제어를 미룬다.
func test_a_pincer_and_another_commanders_control_never_overlap() -> void:
	_two()
	var c := _foe("tsushima_1419", Vector2(-200, 0))
	var pairs := FoePairs.attach(sp)
	pairs.set_physics_process(false)
	pairs.pair(a, c)
	pairs.left = 0.0
	b.attack.data = _atk(true)
	b.attack.state = EnemyAttack.State.WINDUP
	pairs.tick(0.1)
	assert_bool(pairs.live()).override_failure_message("다른 대장이 제어를 겨누는데 협공이 시작됐다").is_false()
	b.attack.state = EnemyAttack.State.READY
	assert_bool(FoeHuntControl.pincer_waits(a, c)).is_false()
	assert_bool(FoeHuntControl.mate_aims_big(b)).is_false()
	pairs.step = FoePairs.Step.HERD
	assert_bool(FoeHuntControl.mate_aims_big(b)).is_true()
	assert_bool(FoeHuntControl.mate_aims_big(a)).override_failure_message("짝인 대장은 제 협공에 막히지 않는다").is_false()
	b.attack.patterns = [_atk(true), _atk(false)] as Array[EnemyAttackData]
	assert_bool(FoeHuntControl.defers(b)).is_true()
	b.attack.data = _atk(false)
	assert_bool(FoeHuntControl.defers(b)).override_failure_message("제어 아닌 기술까지 막았다").is_false()
	FoeHunt._active = false
	assert_bool(FoeHuntControl.pincer_waits(a, c)).is_false()
