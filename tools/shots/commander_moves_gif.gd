extends SceneTree
## 적장 행동 gif (12-20, 스위치 '적장 행동' 새로 = HH_CMD_MOVES=1): 명량 중장(가토 요시아키) 어려움 앞에서 순신이
## 7초마다 [내닫기를 칸이 빌 때까지 (칸 0 → B 벌주기) → 붙어 탭 연타 (4타 고리 → A 피하기) → 제자리 기 모으기 2초 (D 끊기)]를 되풀이.
## 안내 글(TipList)은 본 것으로 (화면을 가리지 않게).
## 영웅은 무적 (끝까지 보이게). 프레임 <출력>/f_000.png… + times.txt ("<ms> <행동 글자>" — 그 칸에 새로 한 적장 행동).
## godot --path . --resolution 330x587 -s res://tools/shots/commander_moves_gif.gd -- <출력 폴더> [초] [난이도 0~2]

const MID := "res://data/enemies/my_vice_admiral.tres"
const FINGER := 7


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0] if a.size() > 0 else "user://commander_moves_gif"
	var secs := float(a[1]) if a.size() > 1 else 18.0
	var mode := int(a[2]) if a.size() > 2 else 1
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
	var caster := player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(99999.0)
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.difficulty_mode = mode
	var e := sp.spawn_at(load(MID) as EnemyData, player.global_position + Vector2(0, -260))
	e.difficulty_mode = mode
	for i in 60:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
		await process_frame
	var t0 := Time.get_ticks_msec()
	var shots: Array[Image] = []
	var lines: Array[String] = []
	var last_tap := -1000
	var holding := false
	var side := 1.0
	var seen := {}
	var n := 0
	while true:
		if main.is_choosing():
			main.seal_choice.pick(0)
			paused = false
			await process_frame
			continue
		var now := Time.get_ticks_msec() - t0
		if now > secs * 1000.0 or not is_instance_valid(e) or e.health.is_dead():
			break
		player.grant_invulnerability(99999.0)
		var to_b := e.global_position - player.global_position
		var ph := now % 7000
		var tsec := Time.get_ticks_msec() / 1000.0
		if ph < 1000:  # 칸이 빌 때까지 옆으로 내닫기 (순신 넷) → 칸 0
			if player.dash.charges > 0 and not player.is_dashing():
				side = -side
				player.request_dash(to_b.orthogonal().normalized() * side)
		elif ph < 3800:  # 붙어 탭 연타 (4타 고리)
			if to_b.length() > 130.0:
				player.set_move_input(to_b.normalized())
			else:
				player.set_move_input(Vector2.ZERO)
				player.facing = to_b.normalized()
				if now - last_tap > 260:
					last_tap = now
					caster.combo_tap()
		elif ph < 4200:
			player.set_move_input(-to_b.normalized())  # 조금 물러섬
		elif ph < 6400:  # 제자리 기 모으기 2초 (적장 D)
			player.set_move_input(Vector2.ZERO)
			if not holding:
				holding = caster.gesture_down(FINGER, Vector2.ZERO, tsec)
			else:
				caster.gesture_move(FINGER, Vector2.ZERO, tsec)
		elif holding:
			caster.gesture_up(FINGER, tsec)
			holding = false
		else:
			player.set_move_input(Vector2.ZERO)
		var flags := ""
		for k: String in CommanderMovesActs.counts:
			if int(CommanderMovesActs.counts[k]) != int(seen.get(k, 0)):
				flags += k.substr(0, 1)
				seen[k] = CommanderMovesActs.counts[k]
		FxLayer.numbers_hidden = false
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
	print("CMDMOVESGIF frames %d on %s acts %s" % [shots.size(), str(CommanderMoves.on()), JSON.stringify(CommanderMovesActs.counts)])
	quit()
