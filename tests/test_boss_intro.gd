extends GdUnitTestSuite
## 우두머리 등장 소개 카드 (BossIntroCard·BossIntroPlan): 만날 때마다 전체 카드 (다시 만나도 같음), 무리는 한 카드에 셋까지,
## 소개가 없는 적·시뮬(판 시각 시계)·headless는 예전 이름 띠 그대로, 카드가 맡으면 이름 띠는 그리지 않는다.

var _saved_tips: PackedStringArray


func before_test() -> void:
	_saved_tips = GameSettings.tips_seen.duplicate()
	GameSettings.tips_seen = PackedStringArray()


func after_test() -> void:
	GameSettings.tips_seen = _saved_tips
	GameTime.clock = Callable()


func _boss(id: StringName, line: String = "대사", boss := true) -> EnemyData:
	var d := EnemyData.new()
	d.id = id
	d.display_name = "장수 %s" % id
	d.is_boss = boss
	d.boss_feel = BossFeelData.new()
	d.intro = BossIntroData.new()
	d.intro.title = "칭호"
	d.intro.line = line
	return d


func _enemy(d: EnemyData) -> Enemy:
	var e := Enemy.new()
	e.data = d
	return auto_free(e)


func _card() -> BossIntroCard:
	var c: BossIntroCard = auto_free(BossIntroCard.new())
	c.apply_effects = false  # 느림·무적 없이 (headless에서도 카드 상태만 본다)
	add_child(c)
	return c


func test_slow_window_fits_user_range() -> void:
	var f := BossIntroFeel.get_default()
	assert_float(f.total()).is_greater_equal(3.0)  # 사용자 12-08 "3초 이상"
	assert_float(f.read_time).is_greater_equal(2.4)  # 칭호·이름·대사가 다 보이는 동안
	assert_float(f.slow_scale).is_equal_approx(0.15, 0.001)
	assert_float(BossIntroPlan.invuln(f.total(), f)).is_greater(f.total() * f.slow_scale)  # 느린 동안 다 덮는다


## 두 번째 만남도 처음과 같은 전체 카드 (길이 total() — 짧은 이름 카드 없음).
func test_second_meeting_shows_full_card_again() -> void:
	var c := _card()
	var d := _boss(&"wakizaka")
	assert_bool(c.offer(_enemy(d))).is_true()
	assert_float(c._len).is_equal(c.feel.total())
	c._start_ms = -1  # 첫 카드 끝남
	assert_bool(c.offer(_enemy(d))).is_true()
	assert_bool(c.showing()).is_true()
	assert_float(c._len).is_equal(c.feel.total())


func test_banner_hands_seen_boss_to_full_card() -> void:
	var banner: BossBanner = auto_free(BossBanner.new())
	add_child(banner)
	banner.card.apply_effects = false
	GameSettings.tips_seen = PackedStringArray([BossIntroPlan.seen_key(&"chief2")])
	banner.show_boss(_enemy(_boss(&"chief2")))
	assert_bool(banner._card_on).is_true()
	assert_bool(banner.card.showing()).is_true()


func test_group_joins_one_card_up_to_three() -> void:
	var c := _card()
	assert_bool(c.offer(_enemy(_boss(&"m1", "", false)))).is_true()
	for id in [&"m2", &"m3", &"m4"]:
		c.offer(_enemy(_boss(id, "무리 대사", false)), true)
	assert_int(c.entries.size()).is_equal(3)
	var intros: Array = c.entries.map(func(x: EnemyData) -> BossIntroData: return x.intro)
	assert_str(BossIntroPlan.group_line(intros)).is_equal("무리 대사")  # 대사가 있는 첫 것


func test_no_intro_keeps_old_banner() -> void:
	var c := _card()
	var d := _boss(&"plain")
	d.intro = null
	assert_bool(c.offer(_enemy(d))).is_false()


func test_sim_and_headless_skip() -> void:
	GameTime.clock = func() -> int: return 0
	assert_bool(BossIntroPlan.live()).is_false()
	var c: BossIntroCard = auto_free(BossIntroCard.new())  # 효과 켠 실제 카드: 시뮬이면 안 뜬다
	add_child(c)
	assert_bool(c.offer(_enemy(_boss(&"sim")))).is_false()


func test_banner_hands_entry_to_card() -> void:
	var banner: BossBanner = auto_free(BossBanner.new())
	add_child(banner)
	banner.card.apply_effects = false
	banner.show_boss(_enemy(_boss(&"chief")))
	assert_bool(banner._card_on).is_true()
	assert_bool(banner.card.showing()).is_true()


func test_every_stage_boss_and_trio_has_intro_text() -> void:
	for st_id in ["hansan_1592", "myeongnyang_1597", "noryang_1598", "manchuria_395", "yodong_402", "silla_relief_400",
			"gyeongbokgung_1433", "tsushima_1419", "four_garrisons_1443", "chochungdo", "chochungdo2_garden", "mukpodo_garden"]:
		var st := load("res://data/stages/%s.tres" % st_id) as StageTheme
		for d in TextWarm.bosses(st):
			if d.intro == null:
				continue
			assert_str(d.intro.title).override_failure_message("%s %s 칭호 없음" % [st_id, d.id]).is_not_empty()
			assert_object(d.intro.art).override_failure_message("%s %s 원화 없음" % [st_id, d.id]).is_not_null()


func test_stage_guest_elite_gets_card_without_boss_feel() -> void:
	var banner: BossBanner = auto_free(BossBanner.new())
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	banner.spawner = sp
	add_child(sp)
	add_child(banner)
	banner.card.apply_effects = false
	var d := _boss(&"guest", "", false)
	d.boss_feel = null  # 손님 정예: 중간 우두머리 박자 없음
	var e := _enemy(d)
	e.set_meta(&"stage_guest", true)
	sp.elite_spawned.emit(e)
	assert_bool(banner.card.showing()).is_true()
	assert_bool(banner._card_on).is_false()  # 이름 띠는 안 뜸 (띠를 맡은 적 없음)


func test_guest_title_gets_gaekgwi_mark() -> void:
	var c := _card()
	var e := _enemy(_boss(&"guest2", "", false))
	e.set_meta(&"stage_guest", true)
	c.offer(e)
	assert_str(c.title_of(e.data)).is_equal("객귀 · 칭호")
	var plain := _boss(&"plain2")
	assert_str(c.title_of(plain)).is_equal("칭호")
	var named := _boss(&"guest3", "", false)  # 이름이 이미 "객귀 …"면 칭호 줄에 또 붙이지 않음 (이름 세션 12-10)
	named.display_name = "객귀 거란 명궁 · 우니"
	var ge := _enemy(named)
	ge.set_meta(&"stage_guest", true)
	c.offer(ge)
	assert_str(c.title_of(named)).is_equal("칭호")


## 처음 카드가 떠 있으면 본 적 있는 이웃도 같은 무리 카드에 (새 카드 아님).
func test_seen_neighbour_joins_open_first_card() -> void:
	var c := _card()
	GameSettings.tips_seen = PackedStringArray([BossIntroPlan.seen_key(&"m_b")])
	assert_bool(c.offer(_enemy(_boss(&"m_a", "", false)))).is_true()
	assert_bool(c.offer(_enemy(_boss(&"m_b", "", false)), true)).is_true()
	assert_int(c.entries.size()).is_equal(2)


## 카드가 끝난 뒤 무리 모으기 안에 늦게 온 이웃: 새 카드(느려짐·무적 두 번)를 열지 않는다.
func test_late_neighbour_after_card_opens_no_second_card() -> void:
	var c := _card()
	assert_bool(c.offer(_enemy(_boss(&"m_x", "", false)))).is_true()
	c._start_ms = -1  # 카드 끝남
	assert_bool(c.offer(_enemy(_boss(&"m_y", "", false)), true)).is_true()
	assert_bool(c.showing()).is_false()
	assert_int(c.entries.size()).is_equal(1)


## 대사는 한 글자씩 나오다 끝까지 보인다.
func test_line_types_out_then_stays() -> void:
	assert_str(BossIntroCard.typed_text("적장이 왔다", 0.0)).is_empty()
	assert_str(BossIntroCard.typed_text("적장이 왔다", 0.5)).is_equal("적장이")
	assert_str(BossIntroCard.typed_text("적장이 왔다", 1.0)).is_equal("적장이 왔다")


## 카드 동안 적은 새 공격을 시작하지 않는다 (끝나자마자 한꺼번에 터지지 않게).
func test_card_holds_enemy_attacks() -> void:
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	sp.enemy_scene = preload("res://scenes/enemy.tscn")
	sp.horde_enabled = false
	var p: Player = auto_free(Player.new())
	var h := Health.new()
	h.name = "Health"
	p.add_child(h)
	add_child(p)
	p.set_physics_process(false)
	sp.target = p
	add_child(sp)
	sp.set_physics_process(false)
	var foe: Enemy = sp.spawn_at(preload("res://data/enemies/chaser.tres"), Vector2(300, 0))
	foe.set_physics_process(false)
	var c := _card()
	c.spawner = sp
	assert_bool(c.offer(_enemy(_boss(&"hold_chief")))).is_true()
	assert_float(foe.attack.hold_left).is_greater_equal(c.feel.hold_pad - 0.001)
	var late: Enemy = sp.spawn_at(preload("res://data/enemies/chaser.tres"), Vector2(-300, 0))  # 카드 동안 새로 나온 적
	late.set_physics_process(false)
	foe.attack.hold_left = 0.0  # 끝의 속도 복귀 구간처럼 줄어든 뒤
	c._process(0.016)  # 카드가 뜬 틀마다 다시 채움
	assert_float(late.attack.hold_left).is_greater_equal(c.feel.hold_pad - 0.001)
	assert_float(foe.attack.hold_left).is_greater_equal(c.feel.hold_pad - 0.001)


## 카드 시계는 _process가 센 실제 초 (멈춤 화면 동안은 안 흐름), 적이 다 쓰러지면 접힘으로 건너뛴다 (19.0 Codex).
func test_card_clock_and_dead_foe_fold() -> void:
	var c := _card()
	var e := _enemy(_boss(&"fold_chief"))
	var h := Health.new()
	e.health = h
	e.add_child(h)
	assert_bool(c.offer(e)).is_true()
	assert_float(c.progress()).is_equal(0.0)
	c._process(0.5)
	assert_float(c._elapsed).is_equal_approx(0.5, 0.001)  # 틀 시간 합만 (실제 시계 차이 아님)
	var ts := Engine.time_scale
	Engine.time_scale = 0.25  # 카드의 느린 시간: delta가 줄어도 실제 초로 센다
	c._process(0.05)
	Engine.time_scale = ts
	assert_float(c._elapsed).is_equal_approx(0.7, 0.001)
	h.current = 0
	c._process(0.0)
	assert_float(c._elapsed).is_greater_equal(c._len - c.feel.fold_time - 0.001)


## 붉은 분위기는 카드가 떠 있는 동안 빠지고, 카드가 접힌 뒤 깜박인다 (빨강은 예고에만, 사용자 12-09).
func test_red_mood_waits_for_card() -> void:
	var banner: BossBanner = auto_free(BossBanner.new())
	add_child(banner)
	banner.card.apply_effects = false
	var e := _enemy(_boss(&"mood_chief"))
	var h := Health.new()
	e.health = h
	e.add_child(h)
	banner.show_boss(e)
	assert_bool(banner.card.showing()).is_true()
	for i in 20:
		banner.step(0.05)
	assert_float(banner.mood).is_equal(0.0)
	banner.card._elapsed = banner.card._len  # 카드 끝
	banner.card._process(0.0)
	assert_bool(banner.card.showing()).is_false()
	banner.mood_hold = true  # 영웅 등장 대사 컷인 동안도 멈춤 (Codex 12-09)
	banner.step(banner.pulse_time / (2.0 * banner.pulses))
	assert_float(banner.mood).is_equal(0.0)
	banner.mood_hold = false
	banner.step(banner.pulse_time / (2.0 * banner.pulses))
	assert_float(banner.mood).is_greater(0.5)


## "칭호 · 이름"은 이름을 큰 줄, 칭호를 작은 줄로 (이름 세션 12-09). " · "가 없으면 통째.
func test_split_title_and_name() -> void:
	assert_array(Array(BossIntroDraw.split_name("거란 부족장 · 갈로한"))).is_equal(["거란 부족장", "갈로한"])
	assert_array(Array(BossIntroDraw.split_name("와키자카 야스하루"))).is_equal(["", "와키자카 야스하루"])


## 느려짐은 0.15초에 걸쳐 들어간다 (사용자 12-09 "서서히"), 무적은 그 구간에 더 흐르는 게임 시간까지 덮는다.
func test_slow_eases_in() -> void:
	var f := BossIntroFeel.new()
	assert_float(f.slow_in).is_equal_approx(0.15, 0.001)
	assert_float(BossIntroPlan.invuln(f.total(), f)).is_greater(f.total() * f.slow_scale + f.slow_in * (1.0 - f.slow_scale) * 0.5)


## 사용자 12-09 "중장들 소개가 안 나오는 것 같은데" (19.0 노량: 무리 첫째 다치바나가 소개 자료가 없어 무리 카드가 통째로 빠짐):
## 모든 무대 물결의 중간 우두머리 무리(boss_feel 있는 elite_group)는 하나하나 소개 자료가 있다.
func test_every_stage_mid_group_member_has_intro() -> void:
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null or st.waves == null:
			continue
		for w: WaveData in st.waves.waves:
			for d: EnemyData in w.elite_group:
				if d and d.boss_feel:
					assert_object(d.intro).override_failure_message("%s %s 소개 없음" % [f, d.id]).is_not_null()


## 무리 첫째에 소개 자료가 없어도 (이름 띠만 열림) 뒤따른 이웃에게 있으면 무리 카드가 뜬다.
func test_group_card_opens_when_first_member_has_no_intro() -> void:
	var banner: BossBanner = auto_free(BossBanner.new())
	var sp: EnemySpawner = auto_free(EnemySpawner.new())
	banner.spawner = sp
	add_child(sp)
	add_child(banner)
	banner.card.apply_effects = false
	var plain := _boss(&"plain", "", false)
	plain.intro = null
	sp.elite_spawned.emit(_enemy(plain))
	assert_bool(banner.card.showing()).is_false()
	sp.elite_spawned.emit(_enemy(_boss(&"second", "대사", false)))
	assert_bool(banner.card.showing()).is_true()
	assert_bool(banner._card_on).is_true()


## 무리 카드 가운데는 이름 난·계급 높은 중장 (사용자 12-09 "한산 가운데가 조총 명수, 와타나베가 옆"): 모든 무대 셋이 가운데에 intro.lead·최대 체력이 가장 큰 것.
func test_trio_centre_is_the_named_lead() -> void:
	var want := {"hansan_1592": &"waegun_elite", "myeongnyang_1597": &"myeong_inferno", "noryang_1598": &"ny_flagship_captain",
		"four_garrisons_1443": &"fg_clan_chief", "chochungdo2_garden": &"cc2_old_frog"}
	for f in DirAccess.get_files_at("res://data/stages"):
		var st := load("res://data/stages/" + f) as StageTheme if f.ends_with(".tres") else null
		if st == null or st.waves == null:
			continue
		for w: WaveData in st.waves.waves:
			var group: Array = w.elite_group.filter(func(d: EnemyData) -> bool: return d and d.intro)
			if group.size() != 3:
				continue
			for perm in [[0, 1, 2], [2, 1, 0], [1, 2, 0]]:  # 나온 차례와 상관없이
				var order: Array = BossIntroCard.lead_order([group[perm[0]], group[perm[1]], group[perm[2]]])
				var id := String(f.get_basename())
				if want.has(id):
					assert_str(String(order[1].id)).override_failure_message("%s 가운데" % id).is_equal(String(want[id]))
				for d: EnemyData in group:
					var lc: int = order[1].intro.lead
					assert_bool(lc > d.intro.lead or (lc == d.intro.lead and order[1].max_hp >= d.max_hp)).override_failure_message(id).is_true()
