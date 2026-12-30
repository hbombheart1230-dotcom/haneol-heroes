extends SceneTree
## 구루시마 화포 (39): 한 기술만 쥐여 주고 예고부터 친 뒤까지 틀마다 찍는다. 맞는 원의 화면 자리도 적는다.
## -- <out> <이름> <장면+장면> : c3h 어려움 세 발 · c3x 지옥 세 발 · c1n 보통 한 방 · frx 지옥 광폭의 화포


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 3:
		_one(a)
		return
	DirAccess.make_dir_recursive_absolute(a[0])
	for k in a[2].split("+"):
		var said: Array = []
		OS.execute(OS.get_executable_path(), ["--path", ".", "--rendering-driver", "opengl3", "--resolution", "720x1680", "--fixed-fps", "60", "-s", "res://tools/shots/kc_board.gd", "--", a[0], a[1], k, "one"], said, true)
		for l in "\n".join(said).split("\n"):
			if l.contains("SCRIPT ERROR") or l.contains("SHADER ERROR") or l.contains("Parse Error") or l.begins_with("[판]"):
				print(l if l.begins_with("[판]") else "[판] " + l)
	quit()


func _one(a: PackedStringArray) -> void:
	var what := a[2]
	var mode: int = {"n": 0, "h": 1, "x": 2}[what.right(1)]
	SkillGrowthData.mode = mode
	GameSettings.settings_path = OS.get_user_data_dir() + "/kc_%s.cfg" % what
	GameSettings.tips_enabled = false
	seed(5)
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	_clear(sp, null)
	var d := load("res://data/enemies/myeongnyang_kurushima.tres").duplicate() as EnemyData
	var skill: EnemyAttackData
	if what.begins_with("c3"):
		for s in d.boss_feel.draw_pool.skills:
			if s.resource_name == "cannon_draw":
				skill = s
	elif what.begins_with("fr"):
		skill = load("res://data/enemies/frenzy_skill/kurushima.tres").attack.debuff.hell_follow
	else:
		for s in d.patterns:
			if s.resource_name == "cannon":
				skill = s
	d.attack = skill
	d.patterns = [skill] as Array[EnemyAttackData]
	d.phases = [] as Array[BossPhaseData]
	sp.boss_data = d
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.difficulty_mode = mode
	e.attack.hold(9999.0)
	for i in 150:
		await process_frame
	sp.active = false
	_clear(sp, e)
	(player.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	FxLayer.numbers_hidden = true
	var at: Vector2 = e.global_position + Vector2(60, 560)
	var bn := main.get_node_or_null("HUD/BossBanner") as BossBanner
	for i in 420:
		if bn == null or (bn.mood <= 0.0 and bn._pulse_t >= bn.pulse_time and not bn.banner_visible()):
			break
		player.global_position = at
		await process_frame
	e.attack.hold_left = 0.0
	VfxRng.seed_for_test(5)
	var n := 0
	var hit := -1
	var draws := PackedInt32Array()
	var spots: Array = []
	for f in 500:
		player.global_position = at
		player.move_input = Vector2.ZERO
		await process_frame
		await RenderingServer.frame_post_draw
		if n == 0 and e.attack.state != EnemyAttack.State.WINDUP:
			continue
		if n == 6:
			var xf := main.get_viewport().get_canvas_transform()
			spots.append(["가운데", xf * e.attack.target_point, e.attack.data.radius * xf.get_scale().x])
			for c in sp.get_children():
				if c is BossMark:
					spots.append(["둘레", xf * (c as BossMark).global_position, (c as BossMark).data.radius * xf.get_scale().x])
			print("[판] %s %s 이름 %s/%s 예고 %.2f 자리 %s" % [a[1], what, e.attack.data.draw_name, e.attack.data.move_name, e.attack._windup_total, spots])
		if hit < 0 and n > 6 and e.attack.state != EnemyAttack.State.WINDUP:
			hit = n
			print("[판] %s %s 맞는 틀 %d" % [a[1], what, hit])
		draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if (hit < 0 and n % 6 == 0) or n >= 80:
			root.get_texture().get_image().save_jpg("%s/%s_%03d.jpg" % [a[0], what, n], 0.92)
		n += 1
		if hit >= 0 and n > hit + 50:
			break
	var from := maxi(hit - 6, 0)
	var part := Array(draws.slice(from, mini(hit + 50, draws.size())))
	part.sort()
	print("[판] %s %s 그리기 (맞기 6틀 앞 ~ 50틀 뒤) 가운데 %d 최대 %d" % [a[1], what, part[part.size() / 2], part[-1]])
	quit()


func _clear(sp: EnemySpawner, keep: Enemy) -> void:
	for c in sp.get_children():
		if c is Enemy and c != keep:
			c.free()
