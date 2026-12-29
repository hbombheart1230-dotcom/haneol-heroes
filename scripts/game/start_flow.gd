class_name StartFlow
extends RefCounted
## 판을 시작하기 전 화면들의 순서 (Main에서 분리):
## 입장(앱 켠 뒤 한 번) → 공통 이야기(입장 직후) → 영웅 고르기(필요할 때)
## → 그 영웅 이야기(고르기 화면에서 고른 직후) → 전장 고르기(StageSelect) → 판 시작 (Main.begin_run).
## 앱을 다시 켜면 입장 뒤 마지막 영웅(GameSettings.hero_id)의 전장 목록부터. 판이 끝나거나 "전장 나가기"면 전장 목록으로.
## 여는 영상·공통 이야기는 설치 뒤 처음 한 번 (사용자 12-07, 설정 "이야기 다시 보기"로 다시). 영웅 이야기는 매번
## (GameSettings.story_once를 켜면 한 번 본 것은 건너뜀). 다시 시작(같은 영웅)은 건너뜀.
## 처음 하는 사람 (12-24, 첫 싸움까지 덜 기다리게): 첫 영웅을 고르면 전장 목록 없이 바로 첫 전장 (열린 칸이 그 하나뿐이다),
## 공통 이야기를 "건너뛰기"로 넘긴 사람에게는 바로 이어지는 영웅 이야기도 한 번 건너뛴다 (다음에 영웅을 고르면 나온다).
## 화면이 떠 있는 동안 게임은 멈춘다 (Main.waiting_pick).

var main: Node
## 공통 이야기 (StoryIntro에 처음 붙어 있던 데이터). 영웅 이야기를 연 뒤에도 남게 따로 둔다.
var prologue: IntroData
## 입장 직후 공통 이야기, 영웅을 고른 직후 그 영웅 이야기를 보여 줄 차례인지.
var prologue_pending := false
var hero_story_pending := false
## 처음 하는 사람이 공통 이야기를 건너뛰었다: 첫 영웅 이야기 한 번을 건너뛴다.
var _skip_first_story := false


func _init(m: Node) -> void:
	main = m
	if main.story_intro:
		prologue = main.story_intro.data


func next() -> void:
	var player: Player = main.player
	HeroUnlock.settle(main.heroes)
	if _hero_shut():  # 환불됐거나 시험 줄을 바꿔 지금 영웅이 잠겼다: 영웅 고르기부터
		GameSettings.hero_picked = false
		GameSettings.replay_start = false  # 다시 하기의 덤 패가 새로 고른 영웅에게 가지 않게
	if main.opening_video and main.opening_video.stream and not GameSettings.opening_seen 			and not GameSettings.title_seen:
		_hold()  # 오프닝 영상 (소리 없음): 입장 곡(한얼 아리랑)이 처음부터 흐르고 입장 화면까지 이어진다
		main.menu_music()
		main.opening_video.finished.connect(_on_opening_finished, CONNECT_ONE_SHOT)
		main.opening_video.open()
		return
	if not ready_to_run():
		# 영웅 이야기·전장 목록 차례면 그 영웅 무대의 노래 (판이 시작돼도 끊기지 않고 이어진다), 아니면 입장 음악
		if (pending_hero_story() or wants_stage_list()) and not (main.title_screen and not GameSettings.title_seen) 				and not hero_select_next():  # 영웅 고르기 화면은 입장 곡 (고르기 전 영웅의 무대 노래가 아니라)
			main.hero_music(player.hero)
		else:
			main.menu_music()
	if main.title_screen and not GameSettings.title_seen:
		_hold()
		main.title_screen.entered.connect(_on_title_entered, CONNECT_ONE_SHOT)
		main.title_screen.open()
	elif prologue_pending and main.story_intro and prologue:
		prologue_pending = false
		_hold()
		main.story_intro.finished.connect(_on_prologue_finished, CONNECT_ONE_SHOT)
		main.story_intro.open(prologue)
	elif main.playable_heroes().size() > 1 and not GameSettings.hero_picked and main.hero_select:
		_hold()
		_watch_purchase()
		main.hero_select.picked.connect(_on_hero_picked, CONNECT_ONE_SHOT)
		var reveal := HeroUnlock.reveals(main.heroes)  # 새로 열린 영웅: 이 화면에서 한 번 색이 차오른다
		main.hero_select.open(main.heroes, HeroUnlock.locks(main.heroes, main.stages), reveal)
		if not reveal.is_empty():
			GameSettings.hero_unlock_seen.append_array(reveal)
			GameSettings.hero_unlock_pending = ""
			GameSettings.save_settings()
	elif main.story_intro and pending_hero_story():
		hero_story_pending = false
		_hold()
		main.story_intro.finished.connect(_on_hero_story_finished.bind(player.hero.id), CONNECT_ONE_SHOT)
		main.story_intro.open(player.hero.story)
	elif wants_stage_list():
		FoeHunt.stop()  # 목록으로 돌아오면 사냥은 끝
		_hold()
		var sel: StageSelect = main.stage_select
		sel.stage_picked.connect(_on_stage_picked, CONNECT_ONE_SHOT)
		sel.change_hero.connect(_on_change_hero, CONNECT_ONE_SHOT)
		var progress := CampaignProgress.new(main.stages, GameSettings.hero_cleared)
		sel.open(player.hero, progress, HeroUnlock.open_heroes(main.playable_heroes()))  # 잠긴 영웅의 전장은 원정에 없음
		_watch_purchase()
		HeroWarmAhead.begin(main, player.hero)  # 목록을 보는 동안 영웅 몫을 조금씩 미리 데운다 (첫 판 시작 멈칫, 끊김 37)
		StageShelf.request(RunPick.card_by_id(main, progress.current(player.hero)))  # 이어 갈 전장을 뒤에서 미리
	else:
		_run_or_list()


func _watch_purchase() -> void:
	var svc: PurchaseService = main.purchase_service
	if svc and not svc.changed.is_connected(_on_purchase_changed):
		svc.changed.connect(_on_purchase_changed)


## 고른 영웅이 지금은 잠긴 영웅인지 (산 채로 골랐다가 이기기 전에 환불).
func _hero_shut() -> bool:
	return GameSettings.hero_picked and main.hero_select != null and main.player != null and main.player.hero != null \
		and GameSettings.hero_menu_pick == main.player.hero.id and main.playable_heroes().size() > 1 \
		and not HeroUnlock.is_open(main.player.hero, main.heroes)


## 영웅 고르기·전장 목록이 떠 있는 사이 샀거나 되찾았거나 환불됐다: 잠긴 카드와 원정에서 돌아볼 영웅을 바로 다시 센다 (사면 네 영웅이 바로 열린다).
func _on_purchase_changed() -> void:
	if not is_instance_valid(main):
		return
	if main.hero_select and main.hero_select.is_open():
		main.hero_select.set_locks(HeroUnlock.locks(main.heroes, main.stages))
	var sel: StageSelect = main.stage_select
	if sel and sel.is_open():
		if _hero_shut() and not GameSettings.stage_picked:  # 전장을 고른 뒤 기다리는 중이면 이어지는 next()가 본다
			sel.hide()
			_on_change_hero()
			return
		var list := HeroUnlock.open_heroes(main.playable_heroes())
		if not sel.expedition or list.size() > 1:  # 원정 보기에서는 돌아볼 영웅이 하나는 남게
			sel.set_others(list)


## 판을 연다. 전장 자료를 끝내 못 읽으면 (StageShelf.full이 null) 빈 전장 대신 전장 목록으로 돌아가 까닭을 알린다.
## 고른 전장·원정·다시 하기·적장 사냥의 첫 전장이 모두 여기를 지난다.
func _run_or_list() -> void:
	var card := RunPick.card_by_id(main, main.run_stage_id())
	if card == null or StageShelf.full(card) != null:
		main.begin_run()
		return
	push_warning("[HH] 전장을 못 읽음: %s" % card.id)
	GameSettings.back_to_stage_list()
	if not wants_stage_list():  # 목록이 없는 판 (시험): 예전 그대로
		main.begin_run()
		return
	next()
	main.stage_select._say("전장을 열지 못했습니다. 다시 골라 주세요", 5.0)


## 다음에 띄울 화면이 영웅 고르기인지 (next()의 순서와 같게: 입장·공통 이야기 뒤).
func hero_select_next() -> bool:
	if main.title_screen and not GameSettings.title_seen:
		return false
	if prologue_pending and main.story_intro and prologue:
		return false
	return main.playable_heroes().size() > 1 and not GameSettings.hero_picked and main.hero_select != null


## 이번 호출에서 바로 판이 시작되는지 (띄울 화면이 하나도 없으면).
func ready_to_run() -> bool:
	if not GameSettings.title_seen or (prologue_pending and prologue):
		return false
	if main.playable_heroes().size() > 1 and not GameSettings.hero_picked:
		return false
	return not pending_hero_story() and not wants_stage_list()


## 전장 목록을 띄울 차례인지 (입장·영웅 고르기·판 끝·전장 나가기 뒤, 전장 목록이 있는 영웅이면).
func wants_stage_list() -> bool:
	var player: Player = main.player
	return GameSettings.want_stage_list and main.stage_select != null and player != null and player.hero != null 		and player.hero.campaign != null


## 방금 고른 영웅의 이야기를 보여 줄 차례면 true.
func pending_hero_story() -> bool:
	var player: Player = main.player
	if not hero_story_pending or player == null or player.hero == null or player.hero.story == null:
		return false
	return GameSettings.should_show_story(GameSettings.seen_stories.has(String(player.hero.id)))


func _hold() -> void:
	main.waiting_pick = true
	main.get_tree().paused = true


func _on_opening_finished() -> void:
	GameSettings.opening_seen = true
	GameSettings.save_settings()  # 설치 뒤 처음 한 번 (사용자 12-07)
	next()


func _on_title_entered() -> void:
	Feedback.ui()
	GameSettings.title_seen = true
	var last: HeroData = main.hero_by_id(GameSettings.hero_id)
	if last and HeroUnlock.is_open(last, main.heroes):  # 앱을 다시 켰으면 마지막 영웅의 전장 목록부터 (영웅 고르기 건너뜀)
		GameSettings.hero_picked = true
		GameSettings.hero_menu_pick = last.id
	GameSettings.want_stage_list = true
	# 공통 이야기는 처음 한 번 (사용자 12-07, prologue_once), 설정 "이야기 다시 보기" 뒤면 이야기를 꺼 뒀어도 한 번
	prologue_pending = GameSettings.story_replay or (GameSettings.story_enabled \
		and not (GameSettings.prologue_once and GameSettings.intro_seen))
	GameSettings.story_replay = false
	next()


func _on_prologue_finished() -> void:
	_skip_first_story = main.story_intro.skipped and GameSettings.hero_id == &""  # 아직 영웅을 고른 적 없는 사람만
	GameSettings.intro_seen = true
	GameSettings.save_settings()
	next()


func _on_hero_picked(h: HeroData) -> void:
	if not HeroUnlock.is_open(h, main.heroes):  # 고르는 연출 사이에 환불됨
		next()
		return
	# 단추 소리는 내지 않는다: 고를 때 소리는 HeroSelect가 낸다 (징·큰 국악 소리, HeroSelectFeel.pick_sounds)
	GameSettings.hero_id = h.id
	GameSettings.hero_picked = true
	GameSettings.hero_menu_pick = h.id
	GameSettings.hero_stages.erase(String(h.id))
	GameSettings.stage_picked = false
	GameSettings.want_stage_list = not first_fight()  # 영웅을 고르면 그 영웅의 전장 목록 (맨 처음 한 번은 바로 첫 전장)
	hero_story_pending = GameSettings.story_enabled and not _skip_first_story
	_skip_first_story = false
	GameSettings.save_settings()
	var player: Player = main.player
	if player and h != player.hero:
		player.change_hero(h)
	next()


## 맨 처음 싸움인지: 조작 안내를 아직 아무 영웅으로도 안 봤고, 이긴 전장도 없고, 이번 판에 안내가 뜬다.
func first_fight() -> bool:
	return main.tutorial != null and GameSettings.tutorial_enabled and not GameSettings.tutorial_done \
		and GameSettings.tutorial_seen_heroes.is_empty() and GameSettings.hero_cleared.is_empty()


func _on_stage_picked(id: StringName) -> void:
	Feedback.ui()
	_drop_select_signals()
	GameSettings.stage_id = id
	GameSettings.stage_picked = true
	GameSettings.want_stage_list = false
	GameSettings.save_settings()
	await _wait_for_stage(id)
	next()


## 고른 전장이 아직 안 읽혔으면 목록을 띄운 채 기다린다 (멈춘 화면 대신). 그동안의 누름·뒤로 가기는 StageWait가 모두 막는다. 다 읽혔거나 시험이면 바로 돌아온다.
func _wait_for_stage(id: StringName) -> void:
	var card := RunPick.card_by_id(main, id)
	StageShelf.request(card)
	if not StageShelf.busy():
		return
	var sel: StageSelect = main.stage_select
	sel.show()
	var wait := StageWait.begin(main)
	await StageShelf.arrive(main.get_tree(), card)
	wait.finish()
	sel.hide()


## 전장 목록의 "영웅 고르기": 영웅 고르기로 (고르면 그 영웅 이야기 → 전장 목록).
func _on_change_hero() -> void:
	HeroWarmAhead.stop(main)  # 앞 영웅 몫을 붙들지 않게
	Feedback.ui()
	_drop_select_signals()
	GameSettings.hero_picked = false
	next()


func _drop_select_signals() -> void:
	var sel: StageSelect = main.stage_select
	if sel.stage_picked.is_connected(_on_stage_picked):
		sel.stage_picked.disconnect(_on_stage_picked)
	if sel.change_hero.is_connected(_on_change_hero):
		sel.change_hero.disconnect(_on_change_hero)


func _on_hero_story_finished(hero_id: StringName) -> void:
	if not GameSettings.seen_stories.has(String(hero_id)):
		GameSettings.seen_stories.append(String(hero_id))
	GameSettings.save_settings()
	next()


## 설정 "나가기"가 할 일: 판 전 화면(첫 화면·이야기·영웅·전장 고르기)이면 앱 끝내기, 판 중·결과 화면이면 전장 목록으로.
func exit_mode() -> StringName:
	return &"quit" if main.waiting_pick else &"title"


func exit(mode: StringName) -> void:
	prepare_exit()
	if mode == &"quit":
		main.get_tree().quit()
		return
	if mode == &"replay":  # 설정 "이야기 다시 보기": 여는 영상 → 입장 → 공통 이야기 → 전장 목록
		GameSettings.replay_story()
		GameSettings.want_stage_list = true
		GameSettings.save_settings()
		main.restart()
		return
	GameSettings.back_to_stage_list()
	main.restart()  # 판을 버리고 장면을 새로 (그 영웅의 전장 목록부터)


## 앱이 뒤로 감 (전화·홈·화면 끔): 돌아오지 못하고 꺼질 수 있으니 곁 모드 기록을 먼저 남기고, 싸우던 판은 설정을 열어 멈춰 둔다
## (돌아오자마자 맞지 않게). 이미 멈춘 화면(패 고르기·안내 등) 위에는 열지 않는다.
func app_paused() -> void:
	SideMode.checkpoint(main)
	if main.settings and main.state and main.state.is_playing() and not main.waiting_pick and not main.get_tree().paused:
		main.settings.open()


## 나가기 전에 곁 모드 기록을 남기고, 떠 있는 강화 카드를 닫는다 (카드가 걸어 둔 멈춤을 되돌린다).
func prepare_exit() -> void:
	SideMode.checkpoint(main)
	if main.seal_choice and main.seal_choice.is_open():
		main.seal_choice.close()
