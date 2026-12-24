extends SceneTree
## 꺾을 수 있는 필살과 그냥 필살이 시작부터 갈리는지 (메인 12-24, 사용자 "어떻게 구분하는거야?"): 한 대장에게 큰 것 하나·작은 것 하나를
## 걸어 시작 뒤 0.3초·1초를 찍는다 (big_03 · big_10 · small_03 · small_10),
## 큰 것을 푼 바로 뒤 (big_won) · 큰 것을 놓친 바로 뒤 (lost_out)도. 영웅은 무적·제자리. 그 칸의 그리기 수도 적는다.
## godot --path . --fixed-fps 60 --resolution 720x1280 -s res://tools/shots/pilsal_tell_shot.gd -- <out 폴더> [전장 id] [영웅 id]

const AT: Array = [[0.3, "03"], [1.0, "10"]]  # 흐른 초 (러너는 틀이 느려 틀 수로 세면 어긋난다)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "noryang_1598"), StringName(a[2] if a.size() > 2 else "yi_sun_sin"))
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var home := p.global_position
	var d := BossPilsalAnswer.data_of(e)
	print("[tell-shot] %s kind %s big_count %s" % [e.data.id, d.kind if d else -1, d.big_count if d else -1])
	for which: String in ["big", "small", "lost"]:
		for i in 420:  # 이름 띠·그로기·앞 필살이 걷힐 때까지 붙잡아 둔다
			await process_frame
			if e.attack:
				e.attack.hold_left = 9.0
			p.global_position = home
			e.global_position = home + Vector2(0, -300)
		e.set_meta(BossBigBeat.COUNT, 0 if which != "small" or d == null else d.big_count)
		e.attack.hold_left = 0.0
		e.attack._cooldown = 0.0
		var bb := BossBigBeat.of(e)
		bb.state = BossBigBeat.State.WAIT
		bb.clock.pending = true
		bb.clock.gap_left = 0.0
		bb.left = 0.0
		var t := -1.0
		var took := 0
		for i in 600:
			await process_frame
			p.global_position = home
			if t < 0.0 and bb.state == BossBigBeat.State.RUN:
				t = 0.0
				print("[tell-shot] %s armed small %s" % [which, e.has_meta(BossPilsalAnswer.SMALL)])
			elif t >= 0.0:
				t += root.get_process_delta_time()
			if took < AT.size() and t >= float(AT[took][0]):
				var tag: String = AT[took][1]
				took += 1
				await RenderingServer.frame_post_draw
				var img := root.get_texture().get_image()
				img.resize(540, 960, Image.INTERPOLATE_BILINEAR)
				img.save_png("%s/%s_%s.png" % [out, which, tag])
				var v := BigBeatCueView.of(e)
				var m: Object = MetaRef.live(e, &"pilsal_body_gold")
				print("[tell-shot] %s %s draws %d word '%s' left %.2f mark %s end %s plain %s scale %.2f" % [which, tag, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
					v.stagger_word.replace("\n", "/") if v else "-", v._done if v else 0.0, m != null, m.get(&"_end") if m else "-", e.has_meta(&"pilsal_plain"), Engine.time_scale])
			if took >= AT.size() and which != "lost":
				break
			if which == "lost" and t >= 0.0 and not BossPilsalAnswer.unjudged(e):
				await _snap(out, "lost_out", p, home, 0.1)
				break
		if which == "big" and BossPilsalAnswer.unjudged(e):
			if PilsalCounterAnswer.on(e):
				PilsalCounterAnswer.blocked(e, d)  # 받아쳤다
			else:
				for key: StringName in [&"pilsal_lob", &"pilsal_vine", &"pilsal_lure", &"pilsal_trap"]:
					if e.has_meta(key):
						(e.get_meta(key) as RefCounted).set(&"won", true)
				if BossPilsalAnswer.left(e) > 0:
					e.remove_meta(BossPilsalAnswer.UNTIL)
					BossPilsalAnswer.break_now(e)
			await _snap(out, "big_won", p, home, 0.15)
		bb.fold()
	quit()


func _snap(out: String, name: String, p: Player, home: Vector2, wait: float) -> void:
	var t := 0.0
	while t < wait:
		await process_frame
		p.global_position = home
		t += root.get_process_delta_time()
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(540, 960, Image.INTERPOLATE_BILINEAR)
	img.save_png("%s/%s.png" % [out, name])
	print("[tell-shot] %s draws %d" % [name, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
