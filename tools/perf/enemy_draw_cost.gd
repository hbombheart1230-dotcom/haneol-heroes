extends SceneTree
## '적 한 마리당 draw call' 기준 숫자: 적 0·10·20마리를 세워 두고(움직임 없음) 그리기 호출 수를 읽고, 묶음(그림·체력 막대·그림자 따위)을
## 하나씩 숨겨 적 때문에 늘어난 몫이 어디서 오는지 가른다. 기기와 상관없는 수라 클라우드에서 잰다.
## godot --path . --resolution 720x1280 -s res://tools/perf/enemy_draw_cost.gd -- [무대 id] [영웅 id] [적 id|-] [20마리 장면 png]
## 줄: ENEMYCOST <적 수> hp_bars=<on|off> draws=<호출> / ENEMYPART <묶음> n=<노드 수> draws=<줄어든 호출>

var main: Node


func _initialize() -> void:
	_run()


func _draws() -> int:
	return int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))


func _frames(n: int) -> void:
	for i in n:
		await process_frame


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var stage := StringName(args[0] if args.size() > 0 else "chochungdo")
	var hero := StringName(args[1] if args.size() > 1 else "shin_saimdang")
	var eid := args[2] if args.size() > 2 and args[2] != "-" else ""
	var shot := args[3] if args.size() > 3 else ""
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for bars in [true, false]:
		GameSettings.enemy_hp_bars = bars
		main = await ShotStage.open(self, stage, hero)
		await _frames(200)
		var player := main.get_node("Player") as Player
		player.grant_invulnerability(9999.0)
		player.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅이 치지 않게: 장면이 전·후 똑같아 겹쳐 볼 수 있다
		var sp := main.get_node("EnemySpawner") as EnemySpawner
		sp.max_alive = 99
		var st: StageTheme = load("res://data/stages/%s.tres" % stage)
		var d: EnemyData = load("res://data/enemies/%s.tres" % eid) if eid != "" else (st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0])
		var enemies: Array = []
		for count in [0, 10, 20]:
			while enemies.size() < count:
				var i := enemies.size()
				var at := player.global_position + Vector2((i % 5 - 2) * 90.0, -240.0 - (i / 5) * 90.0)
				var e := sp.spawn_at(d, at)
				if e == null:
					break
				e.speed_mult = 0.0
				e.health.max = 1000000
				e.health.current = 600000  # 체력 막대가 보이게 (가득 찬 적은 안 그릴 수 있어서)
				enemies.append(e)
			await _frames(90)
			paused = true
			await _frames(3)
			print("ENEMYCOST %d hp_bars=%s enemy=%s draws=%d" % [enemies.size(), "on" if bars else "off", d.resource_path.get_file(), _draws()])
			if enemies.size() == 20 and bars and shot != "":
				root.get_texture().get_image().save_png(shot)
			if enemies.size() == 20 and bars:
				await _parts()
				await _group_probe(enemies, player, shot)
			paused = false
		main.queue_free()
		await _frames(30)
	quit()


## 적이 달고 있는 노드 묶음(이름·클래스)을 숨겨 줄어드는 호출 수.
func _parts() -> void:
	var full := _draws()
	var groups := {}
	for n in main.find_children("*", "CanvasItem", true, false):
		var sc: Script = n.get_script()
		var k: String = String(sc.get_global_name()) if sc else ""
		if k == "":
			k = "%s/%s" % [n.get_parent().get_class() if n.get_parent() else "?", n.get_class()]
		if (n as CanvasItem).visible:
			if not groups.has(k):
				groups[k] = []
			groups[k].append(n)
	for k in groups:
		var arr: Array = groups[k]
		for n in arr:
			(n as CanvasItem).visible = false
		await _frames(2)
		var diff := full - _draws()
		for n in arr:
			(n as CanvasItem).visible = true
		await _frames(1)
		if diff >= 4:
			print("ENEMYPART %s n=%d draws=%d" % [k, arr.size(), diff])


## 적 안의 노드 차례를 적고, 그림만 z를 올려 같은 그림끼리 이어 그리게 했을 때(묶이는지) 호출 수를 비교한다.
func _group_probe(enemies: Array, player: Node2D, shot: String) -> void:
	for i in mini(8, enemies.size()):  # 겹침 차례를 보려고 여덟은 영웅 둘레에 겹쳐 세운다
		(enemies[i] as Node2D).global_position = player.global_position + Vector2.from_angle(TAU * i / 8.0) * 55.0
	await _frames(3)
	if shot != "":
		root.get_texture().get_image().save_png(shot.get_basename() + "_before.png")
	var e: Node = enemies[0]
	var names: Array[String] = []
	for c in e.get_children():
		names.append("%s:%s" % [c.name, c.get_class()])
	print("ENEMYTREE " + " ".join(names))
	var base := _draws()
	var sprites: Array = []
	for en in enemies:
		var sp := (en as Enemy).sprite as CanvasItem
		if sp:
			sprites.append(sp)
	for sp in sprites:
		(sp as CanvasItem).z_index = 1
	await _frames(3)
	if shot != "":
		root.get_texture().get_image().save_png(shot.get_basename() + "_after.png")
	print("ENEMYZ n=%d base=%d sprite_z1=%d" % [sprites.size(), base, _draws()])
	for sp in sprites:
		(sp as CanvasItem).z_index = 0
	await _frames(2)
	for en in enemies:
		for c in (en as Node).get_children():
			if c is CanvasItem and c != (en as Enemy).sprite:
				(c as CanvasItem).visible = false
	await _frames(3)
	print("ENEMYONLYSPRITE draws=%d (base=%d)" % [_draws(), base])
