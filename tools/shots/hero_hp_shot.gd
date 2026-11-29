extends SceneTree
## 영웅 체력 표시 캡처 (F6): 맞은 직후·반 아래·회복 중·30% 아래 가장자리 (1080x2400).
## godot --path . -s res://tools/shots/hero_hp_shot.gd -- <출력 폴더> [영웅 id] [무대 id]

var sv: SubViewport


func _initialize() -> void:
	_run()


func _frames(n: int) -> void:
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw


## n프레임 동안 체력을 그 비율에 붙잡아 둔다 (적에게 맞아 죽지 않게). 마지막 프레임 값이 남는다.
func _hold(h: Health, n: int, ratio: float) -> void:
	for i in n:
		h.current = int(h.max * ratio)
		await process_frame
	await RenderingServer.frame_post_draw


func _shot(dir: String, name: String) -> void:
	await _frames(2)
	sv.get_texture().get_image().save_png("%s/%s.png" % [dir, name])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var dir: String = a[0] if a.size() > 0 else "user://hp"
	var hero: StringName = StringName(a[1]) if a.size() > 1 else &"yi_sun_sin"
	var stage: StringName = StringName(a[2]) if a.size() > 2 else &"hansan_1592"
	DirAccess.make_dir_recursive_absolute(dir)
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_picked = true
	GameSettings.hero_id = hero
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.story_enabled = false
	sv = SubViewport.new()
	sv.size = Vector2i(1080, 2400)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	await _frames(120)
	var h: Health = main.player.health
	var mx := h.max
	await _shot(dir, "1_full_hidden")
	h.current = int(mx * 0.8)
	await _frames(20)
	await _shot(dir, "2_just_hit_80")
	h.current = int(mx * 0.45)
	await _frames(20)
	await _shot(dir, "3_below_half_45")
	h.current = int(mx * 0.55)  # 물결 10% 회복: 차오르는 중
	await _frames(8)
	await _shot(dir, "4_healing_a")
	await _frames(14)
	await _shot(dir, "4_healing_b")
	for i in 6:  # 숨 쉬는 가장자리: 한 박자 안에서 여섯 장
		await _hold(h, 22, 0.2)
		await _shot(dir, "5_low_20_breath_%d" % i)
		var lv := main.get_node("Arena/LowHpVignette") as LowHpVignette
		print("edge ", i, " alpha=", lv.view.edge_alpha(), " ratio=", lv.view.ratio, " pos=", lv.global_position, " vis=", lv.is_visible_in_tree())
	quit()
