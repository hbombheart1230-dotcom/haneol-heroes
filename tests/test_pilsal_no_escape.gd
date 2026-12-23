extends PilsalWindowRig
## 죽림공 (사용자 12-23 "대나무 좀 크고, 못 피하면 100퍼 맞게") · 멀리 가는 답의 긴 창 ("멀리 기꺾 걸리는 애들은 시간 좀 더 주고").

const DIR := "res://data/combat/pilsal_answer/"


func _mantis() -> EnemyData:
	return load("res://data/enemies/chochungdo2_mantis.tres") as EnemyData


## 필살 하나를 끝까지: 답 창을 그냥 보내고 마지막 타를 전장 끝만큼 멀리서 내닫는 중에 맞는다. 반환 = 마지막 타에 깎인 몫.
func _miss_far_away(small: bool) -> float:
	var b := _open(_mantis(), false, false)
	if small:
		b.set_meta(BossBigBeat.COUNT, BossPilsalAnswer.data_of(b).big_count)  # 큰 것(답 창)을 다 쓴 뒤
	_arm(b)
	assert_bool(b.has_meta(BossPilsalAnswer.SMALL)).is_equal(small)
	var last: EnemyAttackData = b.data.boss_feel.big_beat.attack
	while last.follow_up:
		last = last.follow_up
	var seen := b.attack.strikes
	var cut := -1.0  # 안 치고 끝나면 -1
	for i in 60 * 16:
		if b.attack.data == last and b.attack.state == EnemyAttack.State.WINDUP and b.attack._timer < 0.1:
			player.global_position = b.global_position + Vector2(0, 900)
			player._dash_time_left = 0.1  # 내닫는 중 (무적)
		var hp := player.health.current
		seen = b.attack.strikes
		_step(b)
		if b.attack.strikes > seen and b.attack.last_struck and b.attack.last_struck.resource_name == last.resource_name:
			cut = float(hp - player.health.current) / player.health.max
			break
		player.health.current = player.health.max
	_drop()
	return cut


func test_missing_the_bamboo_always_hits_even_far_away_and_dashing() -> void:
	assert_float(_miss_far_away(false)).is_equal_approx(0.34, 0.01)


## 작은 필살은 지금처럼 범위 밖으로 내달으면 산다.
func test_the_small_one_is_still_dodged() -> void:
	assert_float(_miss_far_away(true)).is_equal(0.0)


## 못 숨고 걸어 멀리 도망가 필살이 접혀도 마지막 낫 피해 그대로 맞는다 (되돌아간 평소 공격의 피해가 아니라).
func test_running_away_after_missing_still_takes_the_last_blow() -> void:
	var b := _open(_mantis())
	for i in 60 * 7:
		if b.has_meta(BossPilsalAnswer.SURE):
			break
		_step(b)
		player.health.current = player.health.max
	assert_bool(b.has_meta(BossPilsalAnswer.SURE)).is_true()
	player.global_position = b.global_position + Vector2(0, 2000)
	assert_int(PilsalLateBlow.last_damage(b, player)).is_equal(roundi(player.health.max * 0.34))
	BossBigBeat.of(b)._abort(b.attack, true, true)
	assert_int(PilsalLateBlow.last_damage(b, player)).is_equal(roundi(player.health.max * 0.34))
	PilsalLateBlow._land(weakref(b), PilsalLateBlow.last_damage(b, player), true)
	assert_int(player.health.max - player.health.current).is_equal(roundi(player.health.max * 0.34))
	_drop()


## 창 끝 바로 앞에 숨었으면 다 셀 때까지 기다려 준다 (막힌 것으로 보이는데 맞지 않게). 나가면 바로 끝난다.
func test_hiding_at_the_last_moment_counts() -> void:
	for stay: bool in [true, false]:
		var b := _open(_mantis())
		var a := PilsalLureAnswer.of(b)
		var end := float(b.get_meta(BossPilsalAnswer.UNTIL))
		player.global_position = a.home + Vector2(0, -60)
		while now < end - 0.3:
			_step(b)
		player.global_position = PilsalLureAnswer.hide_at(a.home, a.spots[0], a.data)
		_step(b, 24)
		assert_bool(BossPilsalAnswer.answering(b)).override_failure_message("숨은 채 %s: 창이 기다림" % stay).is_true()
		if not stay:
			player.global_position = a.home + Vector2(0, -60)
		_step(b, 30)
		assert_bool(a.caught >= 0).override_failure_message("숨은 채 %s" % stay).is_equal(stay)
		assert_bool(b.has_meta(BossPilsalAnswer.SURE)).is_equal(not stay)
		_drop()


## 화면이나 전장이 아무리 좁아도 대숲은 선다 (없으면 피할 길이 없는 필살).
func test_there_is_always_bamboo() -> void:
	var d := load(DIR + "jungnim_bamboo.tres") as PilsalAnswerData
	var tiny := PackedVector2Array([Vector2(-60, -60), Vector2(60, -60), Vector2(60, 60), Vector2(-60, 60)])
	for r: Rect2 in [Rect2(), Rect2(-20, -20, 40, 40)]:
		for walk: PackedVector2Array in [PackedVector2Array(), tiny]:
			assert_int(PilsalLureAnswer.place(Vector2.ZERO, Vector2(0, 120), d, r, walk).size()).is_greater_equal(1)


## 숨을 자리가 전장 밖인 대숲은 고르지 않는다.
func test_hide_spots_are_walkable() -> void:
	var d := BossPilsalAnswer.data_of(_open(_mantis(), false, false))
	_drop()
	var wall := PackedVector2Array([Vector2(-900, -900), Vector2(900, -900), Vector2(900, 200), Vector2(-900, 200)])  # 아래가 막힘
	var pts := PilsalLureAnswer.choose(Vector2.ZERO, Vector2(0, 120), d, Rect2(), wall)
	assert_int(pts.size()).is_equal(2)
	for q in pts:
		assert_bool(WalkArea.contains(wall, PilsalLureAnswer.hide_at(Vector2.ZERO, q, d))).is_true()


## 한 번에 죽일 만큼은 아니다: 마지막 낫 몫 (보통·어려움·지옥).
func test_it_does_not_kill_from_full_health() -> void:
	var f := _mantis().boss_feel.frame
	var last: EnemyAttackData = _mantis().boss_feel.big_beat.attack
	while last.follow_up:
		last = last.follow_up
	for mode in 3:
		var part := BossFrame.chain_frac(f, last) * BossFrame.level_mult(f, mode)
		print("[no-escape] 난이도%d 마지막 낫 %.0f%%" % [mode, part * 100.0])
		assert_float(part).is_less(0.6)


## 그림과 막는 폭이 함께 커졌다 (1.5배), 다른 대장은 못 나가는 필살이 아니다.
func test_bamboo_size_and_who_has_no_escape() -> void:
	var d := load(DIR + "jungnim_bamboo.tres") as PilsalAnswerData
	var old := PilsalAnswerData.new()
	assert_float(d.lure_art_px / old.lure_art_px).is_equal_approx(1.5, 0.01)
	assert_float(d.lure_px / old.lure_px).is_equal_approx(1.5, 0.01)
	assert_float(d.lure_px * 2.0).is_less(d.lure_art_px)  # 막아 주는 폭이 그림 안
	assert_float(d.lure_stand).is_equal_approx(0.6, 0.001)
	for f in DirAccess.get_files_at(DIR):
		if f.ends_with(".tres"):
			assert_bool((load(DIR + f) as PilsalAnswerData).no_escape).override_failure_message(f).is_equal(f == "jungnim_bamboo.tres")


func test_far_answers_have_longer_windows() -> void:
	var want := {"limanju_horns": [7.0, 6.2, 5.4], "murongxi_seals": [7.5, 6.7, 6.0], "soda_keg": [6.0, 5.2, 4.4], "jungnim_bamboo": [5.0, 5.0, 5.0]}
	for id: String in want:
		var d := load(DIR + id + ".tres") as PilsalAnswerData
		for lv in 3:
			assert_float(d.time_for(lv)).override_failure_message("%s %d" % [id, lv]).is_equal_approx(want[id][lv], 0.001)
	assert_float((load(DIR + "jungnim_bamboo.tres") as PilsalAnswerData).time_for(0, 2)).is_equal_approx(4.5, 0.001)


## 안내 글은 답 창이 끝날 때까지 떠 있다 (네 대장).
func test_the_hint_stays_for_the_whole_window() -> void:
	for id: String in ["jurchen_chieftain", "yodong_murongxi", "chochungdo2_mantis", "tsushima_pirate_chief"]:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var b := _open(d, false, false)
		var a := BossPilsalAnswer.data_of(b)
		var list: Array[Enemy] = []
		var win := BossPilsalAnswer.open_window(b, a, "필살", list)
		var v := BigBeatCueView.of(b)
		assert_str(v.stagger_word).override_failure_message(id).contains(a.hint)
		assert_float(v._done).override_failure_message(id).is_greater_equal(win - 0.05)
		_drop()
