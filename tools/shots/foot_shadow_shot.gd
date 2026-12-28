extends SceneTree
## 대장 발밑 그늘 (Ink.pool, 35): 그 전장 마지막 구역 바닥에 대장을 멈춰 세우고 발밑을 찍는다. 전·후 커밋에서 한 번씩 돌려 나란히 놓는다.
## godot --path . --resolution 756x840 --fixed-fps 60 -s res://tools/shots/foot_shadow_shot.gd -- <출력 폴더> <무대 id>…  → <무대>.png (화면 전체), 줄: FOOT <무대> <대장> <발 자리 px> draws <n>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	for id in a.slice(1):
		seed(5)
		var main: Node = await ShotStage.open(self, StringName(id), &"yi_sun_sin")
		for i in 200:
			await process_frame
		var st := load("res://data/stages/%s.tres" % id) as StageTheme
		var sp := main.get_node("EnemySpawner") as EnemySpawner
		var p := main.get_node("Player") as Player
		p.grant_invulnerability(9999.0)
		for e in sp.get_children():
			if e is Enemy:
				e.free()
		var z: ZoneData = st.zones[-1]
		ZoneLook.apply(main.get_node("Arena") as Arena, z, st)
		ShotStage.move_hero(main, Vector2(0.0, z.entry.y))
		var b := sp.spawn_at(st.boss, p.global_position + Vector2(0, -110))
		b.set_physics_process(false)
		b.target = null
		p.visible = false
		for i in 240:  # 등장 알림이 지나가게
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [a[0], id])
		var at := b.get_global_transform_with_canvas().origin * Vector2(root.size) / root.get_visible_rect().size
		print("FOOT %s %s %s draws %d" % [id, b.data.display_name, at.round(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		main.queue_free()
		for i in 5:
			await process_frame
	quit()
