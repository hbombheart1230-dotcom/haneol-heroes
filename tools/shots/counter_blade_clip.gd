extends SceneTree
## 반격 사방 검기 그림 (사용자 12-22 '물방울 덩어리 별로'): 노량 판 + 순신, 검기 패 둘(칼물결 +2·사방 검기 +8)을 가진 반격 한 번.
## godot --fixed-fps 60 -s res://tools/shots/counter_blade_clip.gd -- <출력 폴더>  → <폴더>/clip/f_000.png …, [cbc] 줄에 그리기 호출 최대·평균


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := (a[0] if a.size() > 0 else "user://counter_blade") + "/clip"
	DirAccess.make_dir_recursive_absolute(out)
	await process_frame
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_cbc_%d.cfg" % OS.get_process_id()
	seed(5)
	var main := await ShotStage.open(self, &"noryang_1598", &"yi_sun_sin")
	for i in 300:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for n in get_nodes_in_group("enemies"):
		n.queue_free()
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var caster := player.get_node("SkillCaster") as SkillCaster
	var def := caster.def_of(SkillCaster.Slot.COUNTER)
	def.set("radial_blades", 10)
	for i in 5:
		var e := sp.spawn_at(load("res://data/enemies/chaser.tres") as EnemyData, player.global_position + Vector2(-160 + i * 80, -200 - (i % 2) * 40))
		if e:
			e.set_physics_process(false)
			e.health.max = 9999
			e.health.current = 9999
	for i in 20:
		await process_frame
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	var mx := 0.0
	var sum := 0.0
	for f in 90:
		if f == 12:
			caster.reset_cooldown(SkillCaster.Slot.COUNTER)
			caster.cast(SkillCaster.Slot.COUNTER, 1.0)
		await RenderingServer.frame_post_draw
		var dc := Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		if f >= 12:
			mx = maxf(mx, dc)
			sum += dc
		root.get_viewport().get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
		await process_frame
	print("[cbc] draws max=%d mean=%.0f" % [mx, sum / 78.0])
	quit()
