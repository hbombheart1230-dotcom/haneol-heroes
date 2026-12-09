extends SceneTree
## 중간 우두머리 소개 카드 확인 (12-09 사용자 "중장들 소개가 안 나오는 것 같은데"): 실제 무대 물결로 3물결 중간 셋이 나올 때
## 카드가 뜨는지 찍는다. 영웅 무적, 잡몹은 빨리 쓰러뜨려 물결을 넘긴다 (중간 우두머리·우두머리는 건드리지 않음).
## godot --path . --resolution 330x587 -s res://tools/shots/mid_card_probe.gd -- <무대 id> <영웅 id> [출력 png]
## 줄: MIDCARD <무대> spawn <id> intro <0|1> at <초> card <0|1> entries <n>

const LIMIT := 150.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var stage := StringName(a[0]) if a.size() > 0 else &"hansan_1592"
	var hero := StringName(a[1]) if a.size() > 1 else &"yi_sun_sin"
	var png: String = a[2] if a.size() > 2 else ""
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var banner := main.get_node("HUD/BossBanner") as BossBanner
	player.grant_invulnerability(99999.0)
	sp.active = true
	var t0 := Time.get_ticks_msec()
	var seen := {}
	var shot := false
	sp.elite_spawned.connect(func(e: Enemy) -> void:
		var id := String(e.data.id) if e and e.data else "?"
		seen[id] = Time.get_ticks_msec())
	var checked := {}
	var zh: ZoneHop = null
	for c in main.get_children():
		if c is ZoneHop:
			zh = c
	var await_t := 0.0
	while (Time.get_ticks_msec() - t0) / 1000.0 < LIMIT:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
		if zh and zh.state == ZoneHop.State.AWAIT:  # 구역 넘기 (자동 조작과 같이): 난간 쪽으로 걷다가 내닫기
			await_t += 1.0 / 60.0
			var pp := player.global_position
			var ex: Vector2 = zh.plan.nearest_exit(pp)
			var dir: Vector2 = zh._exit_dir(pp)
			var reach: float = zh.plan.zone().exit_reach if zh.plan.zone() else 480.0
			if ex == Vector2.INF or pp.distance_to(ex) < reach * 0.8 or await_t > 3.0:
				if not player.is_dashing():
					player.request_dash(dir)
			else:
				player.set_move_input(dir)
		else:
			await_t = 0.0
			player.set_move_input(Vector2.ZERO)
		for c in sp.get_children():
			var en := c as Enemy
			if en and en.data and en.data.boss_feel == null and not en.data.is_boss and en.health and not en.health.is_dead():
				en.health.damage(99999)
		for id in seen.keys():
			if not checked.has(id) and Time.get_ticks_msec() - int(seen[id]) > 400:
				checked[id] = true
				var d: EnemyData = null
				for c in sp.get_children():
					if c is Enemy and String((c as Enemy).data.id) == id:
						d = (c as Enemy).data
				print("MIDCARD %s spawn %s intro %d at %.1f card %d entries %d banner %d" % [stage, id, int(d != null and d.intro != null),
					(int(seen[id]) - t0) / 1000.0, int(banner.card.showing()), banner.card.entries.size(), int(banner.banner_visible())])
				if png != "" and not shot and banner.card.showing():
					shot = true
					await RenderingServer.frame_post_draw
					root.get_texture().get_image().save_png(png)
		if Engine.get_process_frames() % 300 == 0:
			print("MIDCARD tick t %.1f wave %d phase %d alive %d" % [(Time.get_ticks_msec() - t0) / 1000.0, sp.waves.index if sp.waves else -1, int(sp.waves.phase) if sp.waves else -1, sp.alive_count()])
		if sp.waves and sp.waves.phase == WaveRunner.Phase.BOSS:
			break
		await process_frame
	print("MIDCARD %s done seen %d" % [stage, seen.size()])
	quit()
