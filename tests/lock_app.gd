extends GdUnitTestSuite
## 잠금 이야기 시험의 바탕 (test_lock_story·test_release_shape, 12-25): 진짜 main.tscn의 메뉴를 눌러 가며, 가게만 가짜
## (FakePurchaseBackend에 Play 쪽 기록을 더한 것).
## 앱 껐다 켬 = 장면과 구매 서비스를 버리고, 메모리를 처음 값으로 돌린 뒤 저장 파일을 다시 읽는다.

const YI := 0
const GW := 1
const SA := 2
const SE := 3


## 가게: 산 기록은 Play 쪽(server)에 있고, 앱은 물어서 안다. online = 인터넷, slow = 결제가 보류로 남는다.
class Shop extends FakePurchaseBackend:
	var server := false
	var online := true
	var slow := false
	var asked_to_pay := 0

	func start(_id: String) -> void:
		if not online:
			connect_failed.emit("인터넷에 연결되지 않았습니다")
			return
		connected.emit("₩4,900")
		restore()

	func buy() -> void:
		asked_to_pay += 1
		if slow:
			pending.emit(true)
			buy_failed.emit(PurchaseService.PENDING)
			return
		server = true
		bought.emit()

	func restore() -> void:
		if online:
			ownership.emit(server)
		else:
			query_failed.emit("인터넷에 연결되지 않았습니다")

	func reachable() -> bool:
		return online


var rig := LockRig.new()
var shop: Shop
var main: Node
var _recording := true


func before_test() -> void:
	rig.begin()
	_recording = RunRecords.recording
	shop = Shop.new()


func after_test() -> void:
	await _quit()
	RunRecords.recording = _recording
	rig.end()


func _quit() -> void:
	get_tree().paused = false
	if is_instance_valid(main):
		if main.tutorial_director and main.tutorial_director.run:
			main.tutorial_director.run.skip()
		main.queue_free()
	main = null
	if is_instance_valid(PurchaseService._shared):
		PurchaseService._shared.queue_free()
	PurchaseService._shared = null
	await get_tree().process_frame


## 장면을 연다 (판이 끝나고 다시 열릴 때도 이것: restart는 장면만 새로).
func _scene() -> void:
	main = load("res://scenes/main.tscn").instantiate()
	add_child(main)
	main.purchase_service.backend = shop  # 서비스가 다음 틀에 시작하기 전에
	await get_tree().process_frame
	await get_tree().process_frame


## 앱을 켠다: 저장만 남고 메모리는 처음 값. 여는 영상은 본 것으로.
func _launch() -> void:
	await _quit()
	LockRig.fresh_memory()
	GameSettings.load_settings()
	GameSettings.language = "ko" if not Loc.english else "en"
	GameSettings.opening_seen = true
	await _scene()
	main.title_screen._process(0.5)
	_tap(main.title_screen, main.title_screen.button_rect().get_center())
	await get_tree().process_frame


func _tap(screen: Node, at: Vector2) -> void:
	screen.handle_touch(0, at, true)
	screen.handle_touch(0, at, false)


## 떠 있는 이야기를 넘긴다.
func _stories() -> void:
	for i in 4:
		if main.story_intro.is_open():
			main.story_intro.finish()


func _pick_hero(i: int) -> void:
	assert_bool(main.hero_select.is_open()).is_true()
	main.hero_select._process(3.0)  # 새 영웅 열림 연출이 끝난 뒤
	_tap(main.hero_select, main.hero_select.slot_rect(i).get_center())
	_stories()
	await get_tree().process_frame


func _card(i: int) -> void:
	_tap(main.stage_select, main.stage_select.card_rect(i).position + Vector2(100, 60))
	for k in 3:
		await get_tree().process_frame


## 지금 판을 이긴 뒤 "전장 목록" (장면을 새로 연다).
func _win_to_list() -> void:
	assert_bool(main.waiting_pick).is_false()
	if main.tutorial_director and main.tutorial_director.running():
		main.tutorial_director.run.skip()
	main.state.boss_defeated()
	assert_int(main.state.result).is_equal(GameState.Result.VICTORY)
	GameSettings.back_to_stage_list()  # RunEnd.press(&"list")와 같은 값, 장면은 아래에서 새로
	get_tree().paused = false
	main.queue_free()
	await get_tree().process_frame
	await _scene()
	assert_bool(main.stage_select.is_open()).is_true()


func _to_heroes() -> void:
	_tap(main.stage_select, main.stage_select.change_rect().get_center())


func _panel() -> PurchasePanel:
	return main.stage_select.purchase_panel


func _press_panel(which: int) -> void:
	_tap(main.stage_select, _panel().button_rect(which).get_center())


func _sel() -> StageSelect:
	return main.stage_select


## 이미 다 깬 저장으로 바로 시작 (이야기 2~).
func _save_all_free() -> void:
	for h in LockRig.heroes():
		for i in (3 if h.id == &"yi_sun_sin" else 1):
			LockRig.win(h, h.campaign.ids()[i])
	GameSettings.heroes_all_open = true
	GameSettings.hero_id = &"sejong"
	GameSettings.intro_seen = true
	GameSettings.tutorial_seen_heroes = PackedStringArray(LockRig.HEROES)
	GameSettings.save_settings()
