extends SceneTree
## 전장 사건(눈보라·눈사태·소용돌이) 영상: 제 전장의 진짜 main에서 사건 하나를 부르고 5초. 적 셋은 서 있고 하나는 친다 (예고와 겹친 모습).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/event_clip.gd -- <out 폴더> <전장 id> <영웅 id> <사건 자료 이름> <적>…
## 사건 이름 뒤 :각도 = 바람 방향 (도). HH_EVENT_AT=69.200.392 = 이 틀만 f_069.png로 (예고는 30틀부터), 비면 모두.
## f_000.png (30분의 1초마다). 줄: EV <틀> <때> draws <n> prims <n>, 사건 자리는 EVAT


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
	var p := main.get_node("Player") as Player
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var host := (main.get_node("Arena") as Arena).hazards
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 200:
		await process_frame
	if main.call("is_choosing"):
		(main.get("seal_choice") as SealChoice).pick(0)
	paused = false
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
	var list: Array[StageHazardData] = []
	var fire := a[3].ends_with("+fire")  # 들불도 함께: 불과 불씨 예고가 위에 보이는지
	if fire:
		list.append(load("res://data/stages/hazards/manchuria_fire.tres"))
	var id := a[3].trim_suffix("+fire").split(":")
	var d := load("res://data/stages/hazards/%s.tres" % id[0]) as BattleEventData
	if id.size() > 1:
		d.angle_deg = float(id[1])
		d.angle_jitter_deg = 0.0
	list.append(d)
	host.setup(list)
	for i in 4:
		await process_frame
	var ev := host.get_child(host.get_child_count() - 1) as BattleEvent
	if fire:
		p.global_position = Vector2(-300, -600)
	for k in range(4, a.size()):
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % a[k]), p.global_position + [Vector2(-90, -120), Vector2(150, -170), Vector2(-200, -40), Vector2(60, -260)][(k - 4) % 4])
		if e:
			e.health.max = 99999
			e.health.current = 99999
			if k > 4:
				e.speed_mult = 0.0
				e.attack.hold(9999.0)
	for i in 50:
		await process_frame
	var at := OS.get_environment("HH_EVENT_AT").split(".", false)
	for f in (int(at[-1]) + 1 if at else 330):
		p.grant_invulnerability(9999.0)
		if fire and f == 60:
			var g := host.get_child(0) as GrassFire
			g.grid.ignite(Vector2(-450, -700), 60.0)
			g.ember = g.grid.cell_at(Vector2(-330, -620))
			g.clock.warn = 1.5
		if f == 30:
			if ev.data.aim == BattleEventData.Aim.VIEW:
				ev.data.aim = BattleEventData.Aim.HERO
			ev.begin_warn()
			ev.clock.warn = ev.data.warn_time
			print("EVAT %s hero %s" % [ev.spots[0], p.global_position])
		await RenderingServer.frame_post_draw
		print("EV %d %s draws %d prims %d" % [f, "warn" if ev.clock.warning() else ("on" if ev.strikes > 0 else "idle"),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
		if at:
			if at.has(str(f)):
				root.get_texture().get_image().save_png("%s/f_%03d.png" % [a[0], f])
		elif f % 2 == 0 and OS.get_environment("HH_JPG") == "1":  # 받기 가볍게
			root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [a[0], f / 2], 0.92)
		elif f % 2 == 0:
			root.get_texture().get_image().save_png("%s/f_%03d.png" % [a[0], f / 2])
	quit()
