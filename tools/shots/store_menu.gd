extends SceneTree
## 스토어 화면 그림: 영웅 고르기·전장 고르기를 진짜 main 장면에서, 창 크기 그대로 (판 30, 12-27).
## godot --path . --resolution 1440x2560 --fixed-fps 30 -s res://tools/shots/store_menu.gd -- <출력 폴더> [ko|en]
## 진행: 네 영웅이 열린 저장 (이긴 전장은 영웅마다 아래 WON 칸 수). 기록 줄은 비워 둔다.

const Look := preload("res://tools/shots/store_look.gd")
const State := preload("res://tools/ui/menu_state.gd")
const WON := {"yi_sun_sin": 2, "gwanggaeto": 1, "sejong": 1, "shin_saimdang": 2}

var _out := ""
var _main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	State.begin()  # 전체판 규칙도 비우므로 먼저
	Look.apply()
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.story_enabled = false
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = false
	GameSettings.heroes_all_open = true
	for id: String in WON:
		State.clear_slots(id, WON[id], 0, false)
	Loc.apply(a[1] if a.size() > 1 else "ko")
	_main = load("res://scenes/main.tscn").instantiate()
	var main := _main
	root.add_child(main)
	await _frames(20)
	var hs: HeroSelect = main.hero_select
	if not hs.is_open():
		hs.open(main.heroes)
	for i in 5:
		await _frames(18)
		await _shot("hero_%d" % i)
	hs.hide()
	for bought in [true, false]:
		GameSettings.full_unlocked = bought
		for id: String in WON:
			var list: StageSelect = main.stage_select
			list.open(main.hero_by_id(StringName(id)), CampaignProgress.new(main.stages, GameSettings.hero_cleared), main.heroes)
			await _frames(12)
			await _shot("stage_%s_%s" % [id, "full" if bought else "free"])
	GameSettings.full_unlocked = true  # 원정: 다른 영웅들의 전장을 차례로
	main.stage_select.open(main.hero_by_id(&"yi_sun_sin"), CampaignProgress.new(main.stages, GameSettings.hero_cleared), main.heroes)
	await _frames(12)
	for i in 3:
		main.stage_select.press(-2 if i == 0 else -3)
		await _frames(24)
		await _shot("expedition_%d" % i)
	State.end()
	print("[store] menu done size %s" % str(root.size))
	quit()


func _frames(n: int) -> void:
	for i in n:
		await process_frame


## 고르기 화면 바탕(97%) 뒤로 옅게 비치는 싸움 글(시간·물결·전장 이름)만 끈다. 고르기 화면은 그대로.
func _hush() -> void:
	var hud := _main.get_node("HUD")
	for n in _main.find_children("*", "CanvasLayer", true, false):
		if n != hud:
			(n as CanvasLayer).hide()
	for c in hud.get_children():
		if c is Control and not (c is HeroSelect or c is StageSelect or c is SettingsButton):
			(c as Control).hide()


func _shot(name: String) -> void:
	_hush()
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out.path_join(name + ".png"))
	print("[store] ", name)
