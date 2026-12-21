extends SceneTree
## 적장 붙기 차례 영상 (12-21, 스위치 '적장 행동' 새로 = HH_CMD_MOVES=1): 명량 보통에서 중장 하나 + 정예 둘이 순신을 둘러싼다.
## 순신은 체력을 늘 채움 (무적은 쓰지 않음 — 적장이 무적 끝을 기다림), 평타는 저절로, 3초마다 한 걸음 옮김 (멈춘 과녁이 아니게). 붙기 차례가 하는 일:
##   G 기술 준비 → 표 받고 파고듦 · S 예고 시작 → 놓고 빠짐 · T 못 닿고 놓음 · B 영웅이 붙어 물러남. 나머지는 영웅 칼 거리 + 둘레를 돈다.
## 프레임 <출력>/f_000.png… + times.txt ("<ms> <글자>"). 마지막 줄에 셈.
## godot --path . --resolution 330x587 -s res://tools/shots/commander_engage_gif.gd -- <출력 폴더> [초] [난이도 0~2]

const MID := "res://data/enemies/my_vice_admiral.tres"
const ELITE := "res://data/enemies/my_ronin_elite.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://commander_engage_gif"
	var secs := float(a[1]) if a.size() > 1 else 14.0
	var mode := int(a[2]) if a.size() > 2 else 0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.difficulty_mode = mode
	CommanderMoves.reset()
	var foes: Array[Enemy] = []
	var spots := [Vector2(0, -280), Vector2(-240, 120), Vector2(240, 120)]
	for i in 3:
		var e := sp.spawn_at(load(MID if i == 0 else ELITE) as EnemyData, player.global_position + spots[i])
		e.difficulty_mode = mode
		foes.append(e)
	for i in 60:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
		await process_frame
	var shots: Array[Image] = []
	var lines: Array[String] = []
	var seen := {}
	var n := 0
	var ticks := [0]
	Engine.max_physics_steps_per_frame = 1  # 느린 그리기에서도 틀마다 한 틱 = 고른 영상
	physics_frame.connect(func() -> void: ticks[0] += 1)  # 게임 시간 = 물리 틱 (소프트웨어 그리기는 느려 벽시계면 몇 초 못 찍는다)
	var last_dbg := -1
	var dirs := [Vector2.RIGHT, Vector2.UP, Vector2.LEFT, Vector2.DOWN]
	while true:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
			await process_frame
			continue
		var now := int(ticks[0] * 1000.0 / 60.0)
		if now > secs * 1000.0:
			break
		player.health.current = player.health.max  # 무적 대신 체력 채움 (무적이면 적장이 무적 끝을 기다려 안 친다, CommanderBeat.read_wait)
		var ph := now % 3000
		player.set_move_input(dirs[(now / 3000) % 4] if ph < 450 else Vector2.ZERO)  # 3초마다 한 걸음
		for e in foes:
			if is_instance_valid(e) and e.health.current < e.health.max / 3:
				e.health.current = e.health.max  # 끝까지 셋이 남게
		if ticks[0] % 30 == 0 and ticks[0] != last_dbg:
			last_dbg = ticks[0]
			var parts: Array[String] = []
			for e in foes:
				if is_instance_valid(e):
					var ea := e.attack
					parts.append("%s st%d cd%.2f hold%.2f d%.0f %s" % [e.data.resource_path.get_file().get_basename(), ea.state, ea._cooldown, ea.hold_left, e.global_position.distance_to(player.global_position), CommanderMovesTally.blocker(ea, e.global_position, player) if ea.state == EnemyAttack.State.READY else "-"])
			print("[eng-dbg] t%.1f holder %d | %s" % [now / 1000.0, CommanderEngage.holder(), " | ".join(parts)])
		var flags := ""
		for k: String in CommanderEngage.counts:
			if k != "ring" and int(CommanderEngage.counts[k]) != int(seen.get(k, 0)):
				flags += k.substr(0, 1)
				seen[k] = CommanderEngage.counts[k]
		await RenderingServer.frame_post_draw
		if n % 2 == 0 or flags != "":
			shots.append(root.get_texture().get_image())
			lines.append("%d %s" % [now, flags.to_upper()])
		n += 1
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var strikes := 0
	for e in foes:
		if is_instance_valid(e):
			strikes += int(e.attack.windup_serial)
	print("CMDENGAGEGIF frames %d on %s windups %d engage %s acts %s" % [shots.size(), str(CommanderMoves.on()), strikes, JSON.stringify(CommanderEngage.counts), JSON.stringify(CommanderMovesActs.counts)])
	quit()
