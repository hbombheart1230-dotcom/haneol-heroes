extends SceneTree
## 바닥 불(들불·불붙은 갑판) 영상: 그 전장의 풀밭 하나에 불을 놓고 6초. 영웅은 불 가장자리 → 불 속에 선다.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/grass_fire_clip.gd -- <out 폴더> <전장 id> <영웅 id> <풀밭 번호> [all = 풀밭 모두 태움 | ash = 재가 되는 때 | fight = 불 위의 적 넷과 예고]
## f_000.png. 줄: FIRE <칸> burning <칸 수> draws <n> prims <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(7)
	VfxRng.seed_for_test(7)
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 160:
		await process_frame
	if main.call("is_choosing"):
		(main.get("seal_choice") as SealChoice).pick(0)
	paused = false
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
	var fire: GrassFire = null
	for c in (main.get_node("Arena") as Arena).hazards.get_children():
		if c is GrassFire:
			fire = c
	if fire == null:
		print("FIRE none")
		quit(1)
		return
	var patch := fire.data.patches[int(a[3])]
	var mid := Vector2(patch.x, patch.y)
	p.global_position = mid + Vector2(150, 40)
	p.grant_invulnerability(9999.0)
	fire.clock.wait = 9999.0
	for i in 90:
		await process_frame
	if a.size() > 4 and a[4] == "ash":  # 거의 다 탄 불밭: 재가 되어 사라지는 때까지
		fire.grid.ignite(mid, 9999.0)
		fire.grid.step(fire.data.burn_time - 1.0)
	elif a.size() > 4:
		fire.grid.ignite(mid, 9999.0)
	else:
		fire.grid.ignite(mid + Vector2(-90, 0), 60.0)
	if a.size() > 4 and a[4] == "fight":
		p.global_position = mid + Vector2(60, 60)
		var kinds := ["elite_warrior", "heavy", "chaser", "archer"]
		for k in 4:
			var e := sp.spawn_at(load("res://data/enemies/%s.tres" % kinds[k]), mid + [Vector2(-60, -60), Vector2(150, -10), Vector2(-40, 120), Vector2(-150, -170)][k])
			if e:
				e.health.max = 99999
				e.health.current = 99999
	for f in 360:
		p.grant_invulnerability(9999.0)
		await RenderingServer.frame_post_draw
		if a.size() > 4 and a[4] == "fight" and f % 10 == 0:
			print("WARN %d %d quiet %.2f" % [f, fire.view.warnings(fire.host.view_rect()).size(), Array(fire.view.quiet).max()])
		print("FIRE %d burning %d draws %d prims %d" % [f, fire.grid.burning, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
		if f % 2 == 0:
			root.get_texture().get_image().save_png("%s/f_%03d.png" % [a[0], f / 2])
	quit()
