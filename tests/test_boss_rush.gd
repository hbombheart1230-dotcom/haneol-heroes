extends GdUnitTestSuite
## 대장 바로 (시험판, BossRush): 표 요약·원정이 빌려 입는 줄, 경지·패 입히기, 물결 건너 우두머리 기다림, 릴리스 숨김.


func after_test() -> void:
	BossRush.armed = false
	SkillGrowthData.mode = -1
	HitRecordLog.force = false


func test_summarize_average_level_and_typical_seed_picks() -> void:
	var row := BossRushTable.summarize([[6, {&"a": 1}], [8, {&"b": 2}], [9, {&"c": 1}]])
	assert_int(row["level"]).is_equal(8)  # 23/3 = 7.67 → 8
	assert_dict(row["stacks"]).is_equal({"c": 1})  # 패 거리: a 1.67·b 2.0·c 1.67 → 같으면 경지가 평균에 가까운 9
	assert_int(row["seeds"]).is_equal(3)
	# 경지가 다 같으면 가장 흔한 한 벌 (예전: 첫 씨앗). 막기·짝 패가 대부분 씨앗에 있으면 그것을 가진 씨앗.
	var typical := BossRushTable.summarize([[15, {&"rare": 3}], [15, {&"vitality": 1, &"wide": 2}], [15, {&"vitality": 1, &"wide": 2}], [15, {&"vitality": 2, &"wide": 1}]])
	assert_dict(typical["stacks"]).is_equal({"vitality": 1, "wide": 2})
	assert_dict(BossRushTable.summarize([])).is_empty()


func test_row_falls_back_to_stage_level_for_expedition() -> void:
	var t := BossRushTable.new()
	t.rows = {"yi_sun_sin/hansan_1592": {"level": 7, "stacks": {"x": 1}}}
	assert_int(t.row(&"yi_sun_sin", &"hansan_1592")["level"]).is_equal(7)
	var other := t.row(&"sejong", &"hansan_1592")
	assert_int(other["level"]).is_equal(7)
	assert_dict(other["stacks"]).is_empty()  # 그 영웅 줄이 하나도 없으면 빌릴 패도 없다
	assert_dict(t.row(&"sejong", &"tsushima_1419")).is_empty()
	t.rows["sejong/gyeongbokgung_1433"] = {"level": 12, "stacks": {"far": 1}}
	t.rows["sejong/tsushima_1419"] = {"level": 8, "stacks": {"near": 2}}
	other = t.row(&"sejong", &"hansan_1592")
	assert_int(other["level"]).is_equal(7)  # 경지는 그 전장
	assert_dict(other["stacks"]).is_equal({"near": 2})  # 패는 제 줄 가운데 경지가 가장 가까운 것
	(other["stacks"] as Dictionary).clear()
	assert_dict(t.row(&"sejong", &"tsushima_1419")["stacks"]).is_equal({"near": 2})  # 빌린 벌을 바꿔도 표는 그대로


## 네 영웅 × 열두 대장: 게임이 입히는 길(BossRush.dress) 그대로, 모두 표의 패를 다 입고 시작한다 (원정이 빈 패였던 것, 12-26).
func test_every_hero_meets_every_boss_with_cards() -> void:
	var stages := {}
	for k: String in BossRush.table().rows:
		stages[k.get_slice("/", 1)] = true
	assert_int(stages.size()).is_equal(12)
	RushPath.ask = false
	for hero in ["yi_sun_sin", "gwanggaeto", "sejong", "shin_saimdang"]:
		for stage: String in stages:
			var label := "%s/%s" % [hero, stage]
			var row := BossRush.table().row(StringName(hero), StringName(stage))
			var want := 0
			for id in row["stacks"]:
				want += int(row["stacks"][id])
			assert_int(want).override_failure_message("%s: 표의 패 %d장" % [label, want]).is_greater_equal(9)
			SynergyState.reset()
			var p: Player = auto_free(Player.new())
			p.hero = load("res://data/heroes/%s.tres" % hero)
			add_child(p)
			var build := RunBuild.new()
			build.begin(p, null, null)
			var progress := RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
			BossRush.grow(progress, build, row)
			var worn := 0
			for id in progress.stacks:
				worn += int(progress.stacks[id])
			assert_int(progress.level).override_failure_message(label).is_equal(int(row["level"]))
			assert_int(worn).override_failure_message("%s: %d장 가운데 %d장만 입음" % [label, want, worn]).is_equal(want)
	SynergyState.reset()


func test_shipped_table_loads() -> void:
	var t := BossRush.table()
	assert_int(t.rows.size()).is_equal(12)  # 네 영웅 × 자기 전장 셋
	for k: String in t.rows:  # 표의 패 id가 모두 그 영웅 패 더미에 있다
		var h := load("res://data/heroes/%s.tres" % k.get_slice("/", 0)) as HeroData
		for id in (t.rows[k] as Dictionary)["stacks"]:
			assert_object(BossRush.find(h, StringName(id))).override_failure_message("%s %s" % [k, id]).is_not_null()


## 표의 한 벌이 진짜 판만큼인가 (12-26). 새 패로 바꾸며 없어진 패를 표에서 지우기만 하면 장 수가 비어 그 영웅만 약해진다
## (세종 19 → 12장). 빨개지면 지운 자리를 손으로 채우지 말고 표를 다시 만든다: tools/sim/rush_table_from_ap.py.
func test_table_cards_match_real_runs() -> void:
	var t := BossRush.table()
	var by_chapter := {}
	for k: String in t.rows:
		var row: Dictionary = t.rows[k]
		var h := load("res://data/heroes/%s.tres" % k.get_slice("/", 0)) as HeroData
		var stacks: Dictionary = row["stacks"]
		var n := 0
		var want := {}  # StringName 열쇠 (갈래 잠금 셈)
		for id: String in stacks:
			n += int(stacks[id])
			want[StringName(id)] = int(stacks[id])
		for id: String in stacks:
			var u := BossRush.find(h, StringName(id))
			assert_object(u).override_failure_message("%s: 없어진 패 %s" % [k, id]).is_not_null()
			if u:
				assert_int(int(stacks[id])).override_failure_message("%s: %s %d장 (최대 %d)" % [k, id, stacks[id], BranchLock.top(h.upgrade_pool, u, want)]) \
					.is_less_equal(BranchLock.top(h.upgrade_pool, u, want))
		assert_int(absi(n - int(row.get("cards", 0)))).override_failure_message("%s: 표 %d장, 진짜 판 평균 %d장" % [k, n, row.get("cards", 0)]).is_less_equal(2)
		var chapter := h.campaign.ids().find(StringName(k.get_slice("/", 1)))
		by_chapter[chapter] = by_chapter.get(chapter, []) + [n]
	for c: int in by_chapter:  # 같은 장이면 영웅끼리도 비슷하게
		var list: Array = by_chapter[c]
		assert_int(int(list.max()) - int(list.min())).override_failure_message("%d장: 영웅마다 장 수 %s" % [c + 1, str(list)]).is_less_equal(5)


func test_grow_reaches_level_and_applies_picks() -> void:
	var p: Player = auto_free(Player.new())
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	var build := RunBuild.new()
	build.begin(p, null, null)
	var progress := RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
	var u: UpgradeDef = build.hero.upgrade_pool.upgrades[0]
	BossRush.grow(progress, build, {"level": 6, "stacks": {String(u.id): 1, "no_such_card": 3}})
	assert_int(progress.level).is_equal(6)
	assert_int(progress.pending).is_equal(0)  # 남은 고르기는 버린다
	assert_int(int(progress.stacks.get(u.id, 0))).is_equal(1)
	assert_bool(progress.stacks.has(&"no_such_card")).is_false()
	assert_object(BossRush.find(build.hero, u.id)).is_same(u)


func test_wave_runner_jumps_to_boss_wait() -> void:
	var d := WaveSetData.new()
	d.waves = [WaveData.new(), WaveData.new()] as Array[WaveData]
	d.boss_delay = 0.5
	var w := WaveRunner.new(d)
	w.jump_to_boss()
	assert_int(w.phase).is_equal(WaveRunner.Phase.BOSS_WAIT)
	assert_bool(w.is_last()).is_true()
	assert_int(w.tick(0.3, 0, false)).is_equal(WaveRunner.Event.NONE)
	assert_int(w.tick(0.3, 0, false)).is_equal(WaveRunner.Event.BOSS)


func test_release_hides_button_and_rush() -> void:
	BossRush.armed = true
	assert_bool(StageSelectRush.shown()).is_false()  # 헤드리스 = 릴리스처럼 꺼짐
	assert_bool(BossRush.on()).is_false()
	HitRecordLog.force = true  # 시험판
	assert_bool(StageSelectRush.shown()).is_true()
	assert_bool(BossRush.on()).is_true()
	StageSelectRush.press()
	assert_bool(BossRush.armed).is_false()
	assert_str(StageSelectRush.label()).is_equal("대장 바로: 끔")


## 표의 차례(이름 차례)와 상관없이 실제 판에서 입을 수 있던 패는 다 입는다 (12-15: 형·잠긴 갈래 패가 빠져 대장 바로가 약했다).
func test_grow_applies_every_table_card_in_any_order() -> void:
	var p: Player = auto_free(Player.new())
	p.hero = load("res://data/heroes/yi_sun_sin.tres")
	add_child(p)
	var build := RunBuild.new()
	build.begin(p, null, null)
	var progress := RunProgress.new(load("res://data/runs/default_run.tres") as RunConfig)
	SkillGrowthData.mode = 0  # 보통 (기술당 3장 상한)
	# 이름 차례로는 칼 패 넷이 먼저 와 칼로 잠기고, 물결 패(파도격 = dash)는 셋째 장부터 상한(보통 기술당 3장)에 막힌다.
	# 한 벌 전체는 물결 5 > 칼 4라 실제 판은 물결로 잠긴 뒤 파도격 패를 넷째·다섯째로 골랐다 → 다 입어야 한다.
	var row := {"level": 12, "stacks": {"counter_window": 1, "haeryong_deep": 1, "haeryong_wide": 1, "major_tide": 1,
		"major_radial": 1, "major_triple": 1, "major_whirl": 1, "pado_long": 2, "pado_more": 3}}
	BossRush.grow(progress, build, row)
	print("[rush-grow] ", progress.stacks)
	var worn := 0
	for id in progress.stacks:  # 두 줄 셈 (30): 큰 변형 몫과 꺼 둔 패는 자리가 있는 줄로 옮겨 입는다 → 장 수는 그대로
		worn += int(progress.stacks[id])
	assert_int(worn).is_equal(12)
