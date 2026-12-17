extends SceneTree
## 아군 부르기 단추 자리 확인 (사용자 20.11 순신 "아군 지원 버튼 … 내닫기랑 겹쳐", 12-17): 영웅 제 판에서 단추를 다 채워 띄우고
## 왼쪽 아래 내닫기 칸·오른쪽 아래 기술 표시 줄과 함께 찍는다. 단추 누름 영역(반지름 + 12px)은 하늘색 테로 덧그린다 (게임 그림 아님).
## godot --path . -s res://tools/shots/ally_call_layout_shot.gd -- <출력 png> <게임 폭>x<게임 높이> <영웅> <전장> [old]
## old = 예전 자리 (447, 91: 함께 싸우기 왼쪽 옆). 화면: S20 720x1600, 폴드7 겉 720x1730, 폴드7 안 1170x1280 (aspect expand 뒤 게임 좌표).

const OLD_CORNER := Vector2(447, 91)

var main: Node
var sv: SubViewport


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0] if args.size() > 0 else "user://ally_call_layout.png"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	var wh: PackedStringArray = (args[1] if args.size() > 1 else "720x1600").split("x")
	GameSettings.hero_id = StringName(args[2] if args.size() > 2 else "yi_sun_sin")
	GameSettings.stage_id = StringName(args[3] if args.size() > 3 else "hansan_1592")
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.want_stage_list = false
	GameSettings.skill_button_enabled = false
	GameSettings.save_settings()
	if args.size() > 4 and args[4] == "old":
		AllyCallData.get_default().from_corner = OLD_CORNER
	main = load("res://scenes/main.tscn").instantiate()
	sv = SubViewport.new()
	sv.size = Vector2i(int(wh[0]), int(wh[1]))
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	sv.add_child(main)
	for i in 40:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	spawner.active = false
	player.grant_invulnerability(9999.0)
	for i in 160:
		await process_frame
	if main.is_choosing():
		main.seal_choice.pick(0)
	paused = false
	var button: AllyCallButton = null
	for c in main.hud.get_children():
		if c is AllyCallButton:
			button = c
	if button == null:
		push_error("no ally call button")
		quit(1)
		return
	button.rules.fill_s = button.rules.need()  # 다 참: 테 고리·번쩍·안내 한 줄
	for i in 30:
		await process_frame
	if not button.shown():
		push_error("ally call button hidden (no set piece on this stage?)")
	var ring := _TouchRing.new()
	ring.button = button
	main.hud.add_child(ring)
	for i in 3:
		await process_frame
	await RenderingServer.frame_post_draw
	sv.get_texture().get_image().save_png(out)
	print("[ally-call-layout] vp %s center %s r %.0f shown %s dash %d" % [button.get_viewport_rect().size, button.center(),
		button.data.radius, button.shown(), player.dash.max_charges])
	quit()


class _TouchRing extends Control:
	var button: AllyCallButton

	func _ready() -> void:
		set_anchors_preset(Control.PRESET_FULL_RECT)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_arc(button.center(), button.data.radius + 12.0, 0.0, TAU, 48, Color(0.3, 0.9, 1.0, 0.9), 2.0)
