extends PilsalWindowRig
## 앞이 좁아지는 눈보라 (Whiteout, 모용희 광폭 "눈보라 장막" 27): 맞지 않아도 오고, 바람을 등지면 넓어지고, 미끄럽지 않고, 필살이 시작되면 걷힌다.
## 예고 자리는 늘 뚫린다.

const MURONG := "res://data/enemies/yodong_murongxi.tres"


func _veil(b: Enemy) -> Whiteout:
	b.attack.data = BossFrenzySkill.built(b.data.boss_feel.frenzy_skill, b)
	b.attack.aim_origin = b.global_position
	b.attack.aim_dir = Vector2.DOWN
	BossDebuff.on_result(b, false)
	var f := BossDebuff.floor_of(b) as Whiteout
	if f:
		f.set_physics_process(false)
	return f


func test_narrows_and_opens_with_the_back_to_the_wind() -> void:
	var b := _open(load(MURONG), false, false)
	var f := _veil(b)
	assert_object(f).is_not_null()
	player.facing = Vector2.UP  # 대장(바람 오는 쪽)을 본다
	for i in 80:
		f._physics_process(DT)
	assert_float(f.clear).is_equal_approx(BossDebuffData.at(f.data.clear_px, 0), 12.0)
	assert_bool(player.hinder.slipping()).is_false()
	player.facing = Vector2.DOWN  # 등진다
	var shut := f.clear
	for i in 9:  # 확 걷힌다 (open_ease): 0.15초에 반 넘게. 다 걷힌 넓이는 그대로
		f._physics_process(DT)
	assert_float(f.clear).is_between(shut + f.data.back_px * 0.5, shut + f.data.back_px + 13.0)
	assert_float(BossDebuffData.new().open_ease).is_equal(0.0)
	for i in 40:
		f._physics_process(DT)
	assert_float(f.clear).is_greater(BossDebuffData.at(f.data.clear_px, 0) + f.data.back_px * 0.8)
	assert_bool(BossDebuff.busy(b)).is_true()  # 큰 것 하나만
	f.free()
	assert_bool(BossDebuff.busy(b)).is_false()
	_drop()


func test_tell_areas_stay_open_and_the_pilsal_clears_it() -> void:
	var b := _open(load(MURONG), false, false)
	var f := _veil(b)
	var e := sp.spawn_at(load("res://data/enemies/waegun_elite.tres"), Vector2(300, 0))
	e.set_physics_process(false)
	assert_array(f.tells()).is_empty()
	e.attack.state = EnemyAttack.State.WINDUP
	assert_int(f.tells().size()).is_equal(1)
	assert_float(f.tells()[0].z).is_greater_equal(60.0)
	e.attack.state = EnemyAttack.State.READY
	BossBigBeat.of(b).state = BossBigBeat.State.FIGHT
	f._physics_process(DT)
	assert_float(f.left).is_less_equal(SlipField.DRY * 0.5)
	f.free()
	_drop()


func test_difficulty_steps() -> void:
	var s := (load(MURONG) as EnemyData).boss_feel.frenzy_skill
	for mode in 3:
		var a := BossDebuff.fit_chain(s.attack_for(mode), mode)
		assert_float(a.windup).is_greater_equal(0.9)
		assert_object(a.follow_up).is_equal(a.debuff.hell_follow if mode == 2 else null)
	var d := s.attack.debuff
	assert_float(BossDebuffData.at(d.seconds, 0)).is_less_equal(2.5)
	assert_float(BossDebuffData.at(d.clear_px, 0)).is_greater(BossDebuffData.at(d.clear_px, 2))


## 지옥에서 바닥 예고를 숨기는 규칙도 눈보라 속에서는 풀린다. 한 번 보인 예고는 끝까지, 다음 예고부터 다시 원래 규칙.
func test_every_tell_shows_inside_the_blizzard() -> void:
	var b := _open(load(MURONG), false, false)
	var a := b.attack
	assert_bool(Whiteout.keeps_tell(a)).is_false()
	var f := _veil(b)
	assert_bool(Whiteout.keeps_tell(a)).is_true()
	f.free()
	assert_bool(Whiteout.keeps_tell(a)).is_true()
	a.windup_serial += 1
	assert_bool(Whiteout.keeps_tell(a)).is_false()
	_drop()


## 둘이 겹쳤다 하나만 걷혀도 켜져 있고, 장면에서 빠지면 (판이 바뀜) 풀지 않아도 꺼진다 (통합 검토 12-24).
func test_tell_rule_counts_every_blizzard_and_ends_with_the_scene() -> void:
	var b := _open(load(MURONG), false, false)
	var a := b.attack
	var one := _veil(b)
	var two := _veil(b)
	one.free()
	a.windup_serial += 1
	assert_bool(Whiteout.keeps_tell(a)).is_true()
	two.get_parent().remove_child(two)
	a.windup_serial += 1
	assert_bool(Whiteout.keeps_tell(a)).is_false()
	two.free()
	assert_int(Whiteout._up).is_equal(0)
	_drop()


## 걸린 표시와 나갈 쪽 (33): 바람 가는 쪽으로 길이 걷히고, 등지면 길어진다. 눈은 바람 불어오는 쪽 몸에만 붙고 가운데부터 차오른다.
func test_lane_downwind_and_snow_on_the_windward_half() -> void:
	var b := _open(load(MURONG), false, false)
	var f := _veil(b)
	player.facing = Vector2.UP
	for i in 80:
		f._physics_process(DT)
	assert_float(f.lane).is_equal_approx(f.data.lane_px.x, 12.0)
	assert_bool(DashCue.walks(f)).is_true()  # 걷기 화살촉 (붓줄 없음): 맞서 있는 동안만
	assert_int(DashCue.count(f)).is_equal(1)
	player.facing = Vector2.DOWN
	for i in 80:
		f._physics_process(DT)
	assert_float(f.lane).is_equal_approx(f.data.lane_px.y, 20.0)
	assert_int(DashCue.count(f)).is_equal(0)
	f.free()
	_drop()
	for wind: Vector2 in [Vector2.DOWN, Vector2.LEFT, Vector2(1, 1).normalized()]:
		for i in SnowCling.CLUMPS:
			assert_float(SnowCling.spot(i, wind).dot(wind)).is_less(0.0)
	var mid := SnowCling.CLUMPS / 2
	assert_float(SnowCling.grown(mid, 0.0)).is_equal(0.0)
	assert_float(SnowCling.grown(mid, 0.4)).is_greater(SnowCling.grown(0, 0.4))
	assert_float(SnowCling.grown(0, 1.0)).is_greater(0.3)


## 걷힌 길은 앞이 더 보여 쉬워진다: 보통과 처음 만난 때에만. 어려움·지옥은 두 번째부터 예전 그대로 (검토 12-28).
func test_the_open_lane_does_not_ease_hard_modes() -> void:
	for c: Array in [[0, false, true], [1, false, false], [2, false, false], [2, true, true]]:
		var b := _open(load(MURONG), false, false)
		var f := _veil(b)
		b.set_meta(BossDebuff.HINT, HintRule.new(c[0], c[1]))
		player.facing = Vector2.UP
		for i in 8:
			f._physics_process(DT)
		b.set_meta(BossDebuff.HINT, HintRule.new(c[0], c[1]))  # 그 사이 글이 뜨며 새로 적힌다
		for i in 80:
			f._physics_process(DT)
		assert_bool(f.lane > 100.0).override_failure_message(str(c)).is_equal(c[2])
		f.free()
		_drop()


## 벗어나는 법 글(위 띠)이 가장 좁은 화면(720)에서 한 줄에 다 들어간다 (12-28 "눈보라! 화살 쪽으로 걸어라!"가 '걸'에서 잘림. 한국어는 글을 줄이지 않는다).
func test_every_debuff_word_fits_the_band() -> void:
	var seen := 0
	for f in DirAccess.get_files_at("res://data/enemies/frenzy_skill"):
		var s := load("res://data/enemies/frenzy_skill/" + f.trim_suffix(".remap")) as BossFrenzySkillData
		var b := s.attack.debuff if s and s.attack else null
		if b == null or b.word == "":
			continue
		seen += 1
		var w := UiStyle.TITLE_FONT.get_string_size(b.word, HORIZONTAL_ALIGNMENT_LEFT, -1, b.word_px).x
		assert_float(w).override_failure_message("%s '%s' %.0fpx" % [f, b.word, w]).is_less(700.0)
	assert_int(seen).is_greater(6)
