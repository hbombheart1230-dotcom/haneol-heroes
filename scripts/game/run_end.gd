class_name RunEnd
extends RefCounted
## 판이 끝났을 때 (Main에서 나눔): 기록 남기기, 결과 화면 단추 ("다시 하기" · "전장 목록") 처리.
## 이기면 그 영웅의 이긴 전장(GameSettings.hero_cleared)에 넣어 다음 전장이 열리고, 처음 이긴 전장이면
## 깬 수(hero_clears)가 하나 오른다. 자기 전장이든 원정(다른 영웅의 전장)이든 처음 이긴 전장마다 +1
## (사용자 2026-11-24: 깰수록 성장). 같은 전장을 다시 이기면 오르지 않는다. 적 수치 단계는 이제 이 값이 아니라 지도 차례 (RunPick).


## 판 끝 기록: 이김·경지·시간. 저장까지.
static func record(main: Node, won: bool) -> void:
	var st: StageTheme = main.run_config.stage if main.run_config else null
	var hero: HeroData = main.player.hero if main.player else null
	if st == null or hero == null or (BossRush.on() and SideMode.of(main) == &""):  # 대장 바로 판 (시험판)은 기록·이김·연패에 넣지 않는다 (곁 모드는 대장 바로가 아니라 제 기록)
		return
	WinHold.put_back(main)  # 대장이 쓰러진 순간 남긴 도중 기록은 없던 것으로 하고 여기서 한 번만 적는다
	if not won and main.hud and RunRecords.recording and not guiding(main.tutorial_director) and SideMode.of(main) == &"":  # 진 판: 칭호 없이 다음 목표만
		var g := TitleBook.goal_text()
		if g != "":
			main.hud.run_record = {"goal": g}
	if SideMode.on_run_end(main):  # 곁 모드 (끝없는 싸움·적장 사냥): 제 기록만, 이긴 전장·연패·으뜸 다섯에는 넣지 않는다
		return
	var level: int = main.progress.level if main.progress else 0
	var difficulty: int = maxi(int(main.run_config.difficulty_level), 0) if main.run_config else 0
	var was_open := HeroUnlock.open_ids(main.heroes)
	var fresh := won and PackedStringArray(GameSettings.hero_cleared.get(String(hero.id), PackedStringArray())).find(String(st.id)) < 0
	var look_before := LookTier.of(hero.id)
	apply(hero, st.id, level, won, main.state.elapsed, difficulty)
	var look := LookTier.rise_line(hero, look_before) if won else ""
	if look != "" and main.hud:  # 기술 모습이 올랐다: 결과 한 줄 + 그 영웅 소리 한 번
		main.hud.look_line = look
		main.hud.look_at_ms = Time.get_ticks_msec()
		if Feedback.instance and hero.look_growth.sfx_layer != &"":
			Feedback.instance.play(hero.look_growth.sfx_layer, 0.0, hero.look_growth.sfx_pitch)
	var called := HeroUnlock.after_record(was_open, main.heroes)  # 순서대로 열기: 이 승리로 다음 영웅이 열렸나
	if called and main.hud:
		main.hud.unlock_line = HeroUnlock.call_line(called)
		if Feedback.instance:
			Feedback.instance.play(HeroUnlock.rules().call_sound, 0.0)
	if main.hud:  # 자기 전장을 처음 이겼고 다음 칸이 있으면
		main.hud.next_opened = fresh and CampaignProgress.next_of(hero, st.id) != &"" and CampaignProgress.new(main.stages, GameSettings.hero_cleared).state(hero, hero.campaign.ids().find(st.id) + 1) == CampaignProgress.State.OPEN
	_record_time(main, hero, st.id, difficulty, won)  # 깬 시간·쓰러짐·맞음 (연패를 지우기 전에 센다)
	DefeatLesson.record(DefeatLesson.key(hero.id, st.id, difficulty), won, guiding(main.tutorial_director),
		main.lesson_skipped)  # 지면 연패 +1 (다음 판 맨 처음 패), 이기면 0 (조작 안내 판은 빼고)
	if not won and main.hud:  # 다시 하면 패를 먼저 받는다는 것을 진 자리에서 알린다 (예전엔 다시 눌러 봐야 알았다)
		main.hud.lesson_line = DefeatHint.lesson_line(DefeatLesson.cards(DefeatLesson.key(hero.id, st.id, difficulty), false,
			main.run_config.lesson_cards if main.run_config else PackedInt32Array()))
	GameSettings.save_settings()


## 조작 안내가 아직 도는 중인가. 안내 판이어도 안내가 끝난 뒤 진 것은 진 판으로 센다
## (예전엔 director가 있으면 판 끝까지 안 세어, 영웅마다 첫 판에서 죽으면 다음 판에 패 물음이 안 떴다, 사용자 12-24).
static func guiding(d: TutorialDirector) -> bool:
	return d != null and d.running()


## 이긴 판: 으뜸 다섯·개인 기록 (RunRecords). 쓰러짐 = 이 전장·난이도에서 이기기 전 진 판 수 (DefeatLesson 연패),
## 맞음 = 이 판에 맞은 수. 조작 안내로 시작한 첫 판도 넣는다 (사용자·메인 12-24: 처음 바로 이긴 사람이 칭호·이름을 못 받던 것.
## 안내 동안은 시간이 안 가고 연습 상대는 피해가 없어 값이 섞이지 않는다). 결과 화면 기록 띠·이니셜 새기기(다섯 안이면)를 띄운다.
static func _record_time(main: Node, hero: HeroData, stage_id: StringName, difficulty: int, won: bool) -> void:
	var r := _time_record(main, hero, stage_id, difficulty) if won else {}
	if r.is_empty():
		return
	r["title_at"] = Time.get_ticks_msec()
	main.hud.run_record = r
	if int(r["rank"]) >= 0:
		main.hud.add_child(InitialsCarve.make(main.hud, r))


## 이긴 판의 시간·칭호를 적는다 (화면 없이). 적지 않는 판이면 {}.
static func _time_record(main: Node, hero: HeroData, stage_id: StringName, difficulty: int) -> Dictionary:
	if guiding(main.tutorial_director) or main.hud == null or not RunRecords.recording:
		return {}
	var falls := DefeatLesson.streak(DefeatLesson.key(hero.id, stage_id, difficulty))
	var prev := RunRecords.best(hero.id, stage_id, difficulty)  # 앞 개인 기록 (칭호 '첫 승전'·'한 번 더')
	var r := RunRecords.submit(hero.id, stage_id, difficulty, main.state.elapsed, falls, main.player.hit_log.total)
	r["stage"] = stage_id
	r["level"] = difficulty
	TitleBook.award(TitleBook.ctx_for(hero, difficulty, r, prev), r)  # 판 끝 칭호 한 줄·다음 목표
	if r.has("title") and int(r["rank"]) >= 0:
		RunRecords.tag_entry(stage_id, difficulty, int(r["rank"]), String(r["title"]))
	return r


## 이긴 것을 기록에만 적는다 (화면·소리·저장 없이, WinHold): record의 이긴 판과 같은 차례.
static func mark_win(main: Node, hero: HeroData, stage_id: StringName) -> void:
	var difficulty: int = maxi(int(main.run_config.difficulty_level), 0)
	var was_open := HeroUnlock.open_ids(main.heroes)
	apply(hero, stage_id, main.progress.level if main.progress else 0, true, main.state.elapsed, difficulty)
	HeroUnlock.after_record(was_open, main.heroes)
	_time_record(main, hero, stage_id, difficulty)
	DefeatLesson.record(DefeatLesson.key(hero.id, stage_id, difficulty), true, guiding(main.tutorial_director), main.lesson_skipped)


## 기록만 (저장 없이): 이긴 전장·난이도 단계·경지와 시간. difficulty = 이번 판 난이도 (0 보통·1 어려움·2 지옥):
## 이기면 그 난이도로 이긴 무대에 넣는다 (어려움·지옥 열림, DifficultyUnlock).
static func apply(hero: HeroData, stage_id: StringName, level: int, won: bool, elapsed: float, difficulty: int = 0) -> void:
	if won:
		DifficultyUnlock.mark(hero.id, difficulty, stage_id)
		GameSettings.mark_cleared(stage_id)
		if GameSettings.mark_hero_cleared(hero.id, stage_id):  # 처음 이긴 전장 (원정 포함): 다음 전장이 열리고 단계 +1
			var hid := String(hero.id)
			GameSettings.hero_clears[hid] = int(GameSettings.hero_clears.get(hid, 0)) + 1
	GameSettings.record_run(hero.id, stage_id, level, won, elapsed)


## 결과 화면에서 누른 곳: &"replay" (같은 전장 다시), &"list" (전장 목록), &"" (아무것도 아님).
static func action_at(view: Vector2, pos: Vector2, hud: Hud = null) -> StringName:
	if SideResult.locked(hud) and SideResult.buy_rect(view).has_point(pos):
		return &"buy"  # 곁 모드가 잠긴 칸에서 멈춤: 전장 목록으로 가 구매 창을 연다
	if ResultDrawer.path_shown(hud) and ResultDrawer.path_rect(view).has_point(pos):
		return &"path"  # 대장 바로 판(시험판): 패 길 바꾸기
	if ResultDrawer.replay_rect(view, ResultDrawer.down(hud)).has_point(pos):
		return &"replay"
	if ResultDrawer.list_rect(view, ResultDrawer.down(hud)).has_point(pos):
		return &"list"
	return &""


## 결과 화면 단추 처리. 무언가 했으면 true.
static func press(main: Node, action: StringName) -> bool:
	if action == &"replay" and SideMode.locked(SideMode.of(main)):  # 곁 모드 판 도중에 환불됐다: 다시 하기로 잠긴 모드에 못 들어간다 → 목록과 구매 창
		action = &"buy"
	elif action == &"replay" and SideMode.of(main) == &"" and _paid_now(main):  # 판 도중에 환불돼 잠긴 전장 (끝난 판의 기록은 그대로) → 목록
		action = &"list"
	match action:
		&"path":  # 다음 길로 (다시 하기가 그 길로 연다). 판은 그대로
			if main.player and main.player.hero:
				RushPath.picked = RushPath.next_way(main.player.hero)
				Feedback.ui()
				if main.hud:
					main.hud.queue_redraw()
			return true
		&"replay":
			if main.run_config and main.run_config.stage:
				GameSettings.stage_id = main.run_config.stage.id
				GameSettings.stage_picked = true
				GameSettings.save_settings()  # 새 장면이 저장을 다시 읽어도 이 전장 그대로 (첫 싸움은 전장을 고른 적이 없어 저장에 없다)
			GameSettings.want_stage_list = false
			GameSettings.replay_start = true  # 다시 하기로 시작한 판: 첫 물결 전에 패를 고른다 (RunConfig.replay_picks)
			SideMode.replay(main)  # 곁 모드 판: 덤 패 없이, 제 흐름은 처음부터
		&"list", &"buy":
			GameSettings.replay_start = false
			var buy := SideMode.of(main) if action == &"buy" else &""
			GameSettings.back_to_stage_list()
			SideMode.ask_buy = buy
		_:
			return false
	Feedback.ui_leaving()  # 장면을 다시 읽어도 끊기지 않게
	main.restart()
	return true


static func _paid_now(main: Node) -> bool:
	return main.player != null and main.run_config != null and main.run_config.stage != null \
		and FullUnlock.stage_locked(main.player.hero, main.run_config.stage.id)
