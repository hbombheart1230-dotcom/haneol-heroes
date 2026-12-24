extends SceneTree
## 협공 촬영 (사용자 12-24 '몰고 기다렸다 치기' 시안): 진짜 게임의 적장 사냥 벌판에서 검객 둘.
## pair = 둘이 짝 (FoePairs), plain = 짝 없이 따로 싸움 (전). keys = 고비마다 큰 그림 넷 (외침·쓸기 예고·찌르기 예고·깨짐),
## clip = 0.12초마다 작은 그림 (움직이는 그림용). 영웅은 맞지 않게 서 있다.
## godot --path . --rendering-driver opengl3 --resolution 720x1280 -s res://tools/shots/foe_pair_shot.gd -- <출력 폴더> <pair|plain> <keys|clip>

const CAPTAIN := preload("res://data/enemies/waegun_captain.tres")

var dir := "user://"
var main: Node


func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	dir = args[0] if args.size() > 0 else "user://"
	var with_pair := (args[1] if args.size() > 1 else "pair") == "pair"
	var clip := (args[2] if args.size() > 2 else "keys") == "clip"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.opening_seen = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.stage_picked = false
	GameSettings.want_stage_list = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	SideMode.data(SideMode.HUNT).ready = true
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	current_scene = main
	for k in 120:
		await process_frame
	var sel: StageSelect = main.stage_select
	StageSelectSide.last = 1
	sel.press(StageSelectSide.WHAT)
	for k in 10:
		await process_frame
	var panel := StageSelectSide.panel(sel)
	for i in panel.modes.size():
		if panel.modes[i].id == SideMode.HUNT:
			panel.pick(i)
			break
	var p: Player
	var first: Enemy
	var t := 0.0
	while first == null and t < 40.0:  # 첫 정예 (검객)가 다 올라올 때까지
		await process_frame
		t += root.get_process_delta_time()
		main = current_scene if current_scene else main
		p = main.get_node_or_null("Player") as Player
		if p == null:
			continue
		_keep(p)
		for e: Enemy in main.get_tree().get_nodes_in_group(Enemy.GROUP):
			if e.data.id == CAPTAIN.id and not SpawnEntry.rising(e) and t > 4.0:
				first = e
	var sp: EnemySpawner = main.spawner
	var second := sp.spawn_at(load("res://data/enemies/%s.tres" % (args[3] if args.size() > 3 else "waegun_gunner_captain")) as EnemyData, p.global_position + Vector2(300, 120))
	first.global_position = p.global_position + Vector2(-120, -330)
	var pairs := FoePairs.of(sp)
	if with_pair:
		pairs.pair(first, second)
	print("[pair-shot] start %s %s pairs_node %s" % ["pair" if with_pair else "plain", "clip" if clip else "keys", pairs != null])
	var was := -1
	var shot_at := -1.0
	var shot_name := ""
	var n := 0
	var next_clip := 0.0
	var killed := false
	t = 0.0
	while t < 16.0:
		await process_frame
		_keep(p)
		t += root.get_process_delta_time()
		if clip and t >= next_clip:
			next_clip += 0.12
			await RenderingServer.frame_post_draw
			var im := root.get_texture().get_image()
			im.resize(360, 640, Image.INTERPOLATE_BILINEAR)
			im.save_png(dir.path_join("clip_%03d.png" % n))
			n += 1
		if with_pair and pairs.step != was:
			was = pairs.step
			print("[pair-shot] %.2fs step %s done %d broken %d" % [t, FoePairs.Step.keys()[was], pairs.done, pairs.broken])
			if not clip and pairs.done == 0 and was != FoePairs.Step.REST:
				shot_at = t + (0.3 if was == FoePairs.Step.CALL else 0.45)
				shot_name = "pair_%d_%s.png" % [was, String(FoePairs.Step.keys()[was]).to_lower()]
		if with_pair and not killed and pairs.done >= 1 and pairs.step == FoePairs.Step.HERD:  # 둘째 협공 때 하나를 쓰러뜨린다
			killed = true
			pairs.waiter.health.kill()
			print("[pair-shot] %.2fs waiter killed" % t)
			if not clip:
				shot_at = t + 0.45
				shot_name = "pair_9_broken.png"
		if not with_pair and not clip and shot_name == "" and t >= 4.0:
			shot_at = t
			shot_name = "plain_4s.png"
		if shot_at >= 0.0 and t >= shot_at:
			shot_at = -1.0
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(dir.path_join(shot_name))
			print("[pair-shot] %.2fs saved %s draws %d" % [t, shot_name, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))])
			if shot_name == "pair_9_broken.png" or shot_name == "plain_4s.png":
				break
	print("[pair-shot] end %.2fs done %d broken %d frames %d" % [t, pairs.done if pairs else -1, pairs.broken if pairs else -1, n])
	quit()


func _keep(p: Player) -> void:
	p.grant_invulnerability(9999.0)
	if main.is_choosing():
		main.seal_choice.pick(0)
