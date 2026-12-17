extends SceneTree
## 아군 장면 부르기 단추 줄 (12-17 사용자 "아군 효과는 함께 싸우기 처럼 버튼으로"): 실제 판(원정 — 함께 싸우기 단추가 있는 판)을
## 세 화면 크기 (16:9, Fold 7 겉, Fold 7 안)로 띄워 오른쪽 아래 단추 줄을 찍는다. 윗줄 = 차는 중 (반), 아랫줄 = 다 참 (번쩍임 뒤).
## godot --path . --resolution 720x1280 -s res://tools/shots/ally_call_bar.gd -- <출력.png> [전장=hansan_1592] [영웅=sejong]

const SIZES: Array[Vector2i] = [Vector2i(720, 1280), Vector2i(720, 1680), Vector2i(1153, 1280)]
const GAP := 12


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[1]) if a.size() > 1 else &"hansan_1592"
	var hero := StringName(a[2]) if a.size() > 2 else &"sejong"
	var width := -GAP
	var tall := 0
	for s in SIZES:
		width += s.x / 2 + GAP
		tall = maxi(tall, s.y / 2)
	var sheet := Image.create(width, tall * 2 + GAP, false, Image.FORMAT_RGBA8)
	sheet.fill(Color.WHITE)
	var x := 0
	for s in SIZES:
		var shots := await _shots(s, stage, hero)
		for row in shots.size():
			var img: Image = shots[row]
			img.resize(s.x / 2, s.y / 2, Image.INTERPOLATE_LANCZOS)
			img.convert(Image.FORMAT_RGBA8)
			sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(x, row * (tall + GAP)))
		x += s.x / 2 + GAP
	sheet.save_png(a[0])
	quit()


func _shots(size: Vector2i, stage: StringName, hero: StringName) -> Array:
	GameSettings.settings_path = "user://ally_call_bar_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(stage, hero)
	GameSettings.skill_button_enabled = false
	paused = false
	var sv := SubViewport.new()
	sv.size = size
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
	var out := []
	for k: float in [0.5, 1.0]:
		if b:
			b.rules.fill_s = b.rules.need() * k - (0.05 if k >= 1.0 else 0.0)
		for i in 12:
			await process_frame
		if k >= 1.0:
			if main.hud.summon_button:  # 두 안내 줄이 같이 뜰 때 겹치지 않는지
				main.hud.summon_button._say_hint(main.hud.summon_button.data.hint_text)
			for i in 40:  # 번쩍임이 지나고 '눌러 부르기' 줄이 떠 있을 때
				await process_frame
		await RenderingServer.frame_post_draw
		print("[ally-call-bar] %s fill %.2f ready %s summon %s ev %s" % [size, k, b.rules.ready() if b else false,
			main.hud.summon_button.shown() if main.hud.summon_button else false, b.event() != null if b else false])
		out.append(sv.get_texture().get_image())
	sv.queue_free()
	await process_frame
	return out
