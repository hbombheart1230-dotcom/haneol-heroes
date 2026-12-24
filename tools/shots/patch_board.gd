extends SceneTree
## 바닥 장판 칸 그림 (27): 진짜 전장 바닥 위에 재질마다 두 장씩 겹쳐 깔고, 영웅이 밟고 걷는다. 퍼짐 · 밟음 · 마름 세 칸.
## godot --path . --resolution 810x1440 --fixed-fps 60 -s res://tools/shots/patch_board.gd -- <out 폴더> <전장 id> <영웅 id> <장판+장판…(data/enemies/patch/)>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 330:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for e in get_nodes_in_group(Enemy.GROUP):
		e.queue_free()
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(99.0)
	var home := p.global_position
	var names := a[3].split("+")
	for i in names.size():
		var d := (load("res://data/enemies/patch/%s.tres" % names[i]) as GroundPatchData).duplicate() as GroundPatchData
		d.duration = 3.0
		d.cap = 9
		d.hurt_frac = 0.0
		var at := home + Vector2(-125 if i % 2 == 0 else 125, -215 if i < 2 else 95)
		GroundPatch.lay(sp, d, at + Vector2(-22, -45), p, self)
		GroundPatch.lay(sp, d, at + Vector2(28, 45), p, self)
	for c in main.get_children():
		if c is CanvasLayer:
			(c as CanvasLayer).visible = false  # 바닥만 보이게 (물결 제목 띠)
	for f in 175:
		p.global_position = home + Vector2(-125.0 + 250.0 * clampf((f - 20) / 90.0, 0.0, 1.0), 95.0)
		p.velocity = Vector2(120, 0)
		await process_frame
		if f in [7, 60, 104, 162]:
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/p_%03d.png" % [a[0], f])
	quit()
