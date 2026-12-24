extends SceneTree
## 대장 발밑에 겹친 것 가려내기 (27 오이당): 같은 자리에서 하나씩 끄고 찍는다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/feet_ring_probe.gd -- <out 폴더> <전장 id> <영웅 id>


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 120:
		await process_frame
	for c in main.get_children():
		if c is ZoneHop:
			(c as ZoneHop).jump_last()
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	e.global_position = Vector2(0, -90)
	for i in 200:
		p.global_position = e.global_position + Vector2(0, 330)
		p.grant_invulnerability(0.1)
		e.attack.hold_left = 1.0
		for n in get_nodes_in_group(GroundPatch.GROUP):
			n.queue_free()
		for n in sp.get_children():
			if n is Enemy and n != e:
				n.queue_free()
		await process_frame
	paused = true
	await _shot(a[0], "0_all")
	var ink := BossInk.data().boss_ring_alpha
	BossInk.data().boss_ring_alpha = 0.0
	await _again(e, a[0], "1_no_ink_ring")
	BossInk.data().boss_ring_alpha = ink
	var aura := e.data.aura
	e.data.aura = null
	await _again(e, a[0], "2_no_aura")
	e.data.aura = aura
	var decks: Array[Node] = root.find_children("*", "GiantDeck", true, false)
	for n in e.get_children():
		if n is Sprite2D:
			print("RING 몸 자식 그림 %s %s a %.2f" % [n.name, (n as Sprite2D).texture.resource_path if (n as Sprite2D).texture else "", (n as Sprite2D).modulate.a])
	print("RING 뱃전 %d" % decks.size())
	var feel := Feedback.feel_data()
	var sh := feel.boss_shadow_alpha
	feel.boss_shadow_alpha = 0.0
	await _again(e, a[0], "3_no_shadow")
	feel.boss_shadow_alpha = sh
	BossInk.data().boss_ring_alpha = 0.0
	e.data.aura = null
	await _again(e, a[0], "4_shadow_only")
	quit()


func _again(e: Enemy, out: String, name: String) -> void:
	e.queue_redraw()
	await process_frame
	await process_frame
	await _shot(out, name)


func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
