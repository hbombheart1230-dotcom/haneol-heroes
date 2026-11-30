extends SceneTree
## 내닫기 흔적 연속 캡처 (F3): 영웅을 오른쪽으로 한 번 내닫게 하고 2장마다 화면 가운데를 잘라 PNG.
## godot --path . --resolution 720x1280 -s res://tools/shots/dash_trail_shot.gd -- <영웅 id> <무대 id> <out 폴더> [접두어]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var hero := StringName(a[0])
	var out: String = a[2]
	var tag: String = a[3] if a.size() > 3 else "dash"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[1])
	GameSettings.hero_id = hero
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	(main.get_node("EnemySpawner") as EnemySpawner).active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	for n in ["TouchController"]:
		var tc := main.get_node_or_null(n)
		if tc:
			tc.process_mode = Node.PROCESS_MODE_DISABLED
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 260:  # 무대 이름 띠가 빠질 때까지
		await physics_frame
	var gfx := main.get_node_or_null("PlayerGroundFx")
	print("[dash-shot] ground fx ", gfx, " step ", gfx.get("step") if gfx else null, " trail ", player.hero.dash_trail)
	player.global_position += Vector2(-200, 0)
	for i in 10:
		await physics_frame
	player.request_dash(Vector2.RIGHT)
	for f in 36:
		await physics_frame
		if f % 2 == 0:
			root.get_texture().get_image().get_region(Rect2i(60, 260, 600, 420)).save_png("%s/%s_%s_%02d.png" % [out, tag, String(hero), f / 2])
	print("[dash-shot] done ", hero)
	quit()
