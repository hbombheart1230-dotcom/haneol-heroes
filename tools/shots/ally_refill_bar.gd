extends SceneTree
## 아군 지원 단추 세 모습 (12-23): 찬 단추 → 쓴 뒤 흐린 단추 (사라지지 않음) → 대장 앞에서 다시 참 + 한 줄. 오른쪽 아래 조각 셋을 한 장으로.
## godot --path . --resolution 720x1280 -s res://tools/shots/ally_refill_bar.gd -- <출력.png> [전장=hansan_1592] [영웅=sejong]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[1]) if a.size() > 1 else &"hansan_1592"
	var hero := StringName(a[2]) if a.size() > 2 else &"sejong"
	GameSettings.settings_path = "user://ally_refill_bar_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(stage, hero)
	GameSettings.skill_button_enabled = false
	paused = false
	var sv := SubViewport.new()
	sv.size = Vector2i(720, 1280)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	for i in 60:
		await process_frame
	var b: AllyCallButton = null
	for n in main.hud.get_children():
		if n is AllyCallButton:
			b = n
	var crops: Array[Image] = []
	crops.append(await _crop(sv, b, "ready"))
	b.rules.use()  # 썼다: 사라지지 않고 흐려진다
	crops.append(await _crop(sv, b, "spent"))
	b.on_boss()  # 대장 등장: 다시 차고, 잠시 뒤 번쩍임 + 한 줄
	b._refill_wait = 0.05
	for i in 6:
		await process_frame
	crops.append(await _crop(sv, b, "refilled"))
	var w := 400
	var h := 300
	var sheet := Image.create(w * 3 + 24, h, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.WHITE)
	for i in 3:
		sheet.blit_rect(crops[i], Rect2i(Vector2i.ZERO, Vector2i(w, h)), Vector2i(i * (w + 12), 0))
	sheet.save_png(a[0])
	quit()


func _crop(sv: SubViewport, b: AllyCallButton, tag: String) -> Image:
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := sv.get_texture().get_image()
	img.convert(Image.FORMAT_RGBA8)
	print("[ally-refill-bar] %s ready %s spent %s left %d" % [tag, b.rules.ready(), b.rules.spent(), b.rules.left()])
	return img.get_region(Rect2i(320, 980, 400, 300))
