extends SceneTree
## 대장 압박 시험 영상 (소리 포함, 12-17 사용자 "와키 깃발은 그냥 녹아버려 … 피하면? 너무 쉽지 않나?"): 실제 main, 한산 와키자카.
## 시험판 스위치 값을 틀에 바로 넣고 (TestToggles는 headless·영상에서 꺼져 있다) 프레임 수로 굴린다 (--write-movie 고정 프레임).
##   flags [before|after] — 군기 멀리 셋 (far 380, 체력 ×3): 군기 꽂기 한 번, 영웅은 가운데, 카메라 조금 멀리.
##                      before·after면 영웅이 군기마다 붙어 평타로 다 꺾는다 (after = flag_all_break: 다 꺾으면 기꺾, 12-17 '나').
##   answer <stage> <hero> <mode> <do> — 필살 답 (12-17): HH_BOSS_MODE=<mode>(seal·drum)로 그 무대 우두머리, do=1이면 영웅이 답 물체마다 붙어 평타, 0이면 서 있다가 피할 수 없는 일격.
##   dodge <need> <left> <hit>  — 필살: 영웅은 잡기에 맞고 던져진 뒤, 마지막 칼 예고가 left초 남았을 때 옆으로 내닫는다.
##                       need 0 지금 / 1 가 받아치기 / 2 나 딱 맞춰. hit=1이면 피한 뒤 우두머리 곁으로 붙어 평타 (받아치기).
## godot --path . --resolution 405x720 --write-movie <out.avi> --fixed-fps 60 -s res://tools/shots/boss_press_movie.gd -- flags
## godot ... -- dodge 1 0.15 1

var main: Node


func _initialize() -> void:
	_run()


func _frames(n: int, each: Callable = Callable()) -> void:
	for i in n:
		await process_frame
		if each.is_valid():
			each.call()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var mode := a[0] if a.size() > 0 else "flags"
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var f := load("res://data/combat/boss_frame_vfast.tres") as BossFrameData
	var stage := &"hansan_1592"
	var hero := &"yi_sun_sin"
	if mode == "answer":
		stage = StringName(a[1])
		hero = StringName(a[2])
		OS.set_environment("HH_BOSS_MODE", a[3])
	elif mode == "natural":
		f.flag_far_px = float(a[1]) if a.size() > 1 else 560.0
		if a.size() > 3:  # 군기 안내 겉 안 (0 지금 · 1 먹실 · 2 바람)
			(f.flag as BossFlagData).guide_style = int(a[3])
	elif mode == "flags":
		f.flag_far_px = 560.0
		f.flag_all_break = not (a.size() > 1 and a[1] == "before")  # before = 20.10 (다 꺾어도 기꺾 없음, 체력 ×3)
		f.flag_hp_mult = 1.0 if f.flag_all_break else 3.0
	else:
		f.pilsal_groggy_need = int(a[1]) if a.size() > 1 else 0
	main = await ShotStage.open(self, stage, hero)
	await _frames(120)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():  # 강화 고르기 화면이 뜨지 않게 (영상만)
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	if mode != "answer":  # 답 영상은 실제 체력 (피할 수 없는 일격이 얼마나 깎는지 보이게)
		player.health.max = 99999
		player.health.current = 99999
	if mode == "answer":
		await _answer(player, e, a.size() > 4 and a[4] == "1")
	elif mode == "natural":
		await _natural(sp, player, e, float(a[2]) if a.size() > 2 else 120.0)
	elif mode == "flags":
		await _flags(sp, player, e, a.size() > 1)
	else:
		await _dodge(player, e, float(a[2]) if a.size() > 2 else 0.15, a.size() > 3 and a[3] == "1")
	quit()


func _flags(sp: EnemySpawner, player: Player, e: Enemy, breakit := false) -> void:
	var mid := BossFlagFar.center_of(sp, e)
	var cam: Camera2D = Feedback.instance.camera if Feedback.instance else null
	if cam:
		cam.zoom *= 0.62  # 둘레 380 군기가 다 보이게
	var atk := _find(e.data, "군기 꽂기")
	await _frames(330, func() -> void:  # 우두머리 등장 글이 걷힐 때까지 (영상에서만 우두머리를 붙잡는다)
		player.global_position = mid + Vector2(0, 60)
		e.global_position = mid + Vector2(0, -180)
		e.attack.hold_left = 9.0)
	if atk:
		e.attack.set_patterns([atk])
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	e.attack.state = EnemyAttack.State.READY
	await _frames(420, func() -> void:
		player.health.current = 99999
		player.global_position = mid + Vector2(0, 60))
	var n := 0
	for w in sp.get_children():
		if w is Enemy and (w as Enemy).data and (w as Enemy).data.id == &"waegun_flag":
			n += 1
			print("[press-movie] flag hp %d at %s" % [(w as Enemy).health.max, (w as Enemy).global_position.round()])
	print("[press-movie] flags %d" % n)
	if breakit:
		await _break_flags(sp, player, e)


## 영웅이 남은 군기 곁으로 차례로 가서 평타로 꺾는다 (손 입력 대신). 다 꺾이면 3초 더.
func _break_flags(sp: EnemySpawner, player: Player, e: Enemy) -> void:
	e.attack.hold_left = 99.0  # 우두머리는 서 있게 (영상만)
	var t := 0.0
	var end_at := -1.0
	var groggy := false
	while t < 40.0:
		await process_frame
		t += 1.0 / 60.0
		player.health.current = 99999
		groggy = groggy or BossBreak.broken(e)
		var next: Enemy = null
		for w in sp.get_children():
			if w is Enemy and (w as Enemy).data and (w as Enemy).data.id == &"waegun_flag" and not (w as Enemy).health.is_dead():
				next = w
				break
		if next:
			player.global_position = player.global_position.move_toward(next.global_position + Vector2(0, 50), 5.0)
		elif end_at < 0.0:
			end_at = t
		if end_at > 0.0 and t - end_at > 3.0:
			break
	print("[press-movie] flags broken %d all_break %s groggy %s" % [int(e.get_meta(BossFlag.BROKEN, 0)), BossFrame.of(e).flag_all_break, groggy])


func _dodge(player: Player, e: Enemy, left: float, hit: bool) -> void:
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	await _frames(90, func() -> void:
		player.global_position = Vector2(0, 120)
		e.global_position = Vector2(0, -80))
	e.health.current = int(e.health.max * 0.72)
	e.health.damage(int(e.health.max * 0.03))  # 필살 줄(0.7) 아래로: 필살이 걸린다
	var bb := BossBigBeat.of(e)
	if bb:
		bb.left = 0.0  # 첫 필살 기다림 없이 (영상만)
		if bb.clock:
			bb.clock.pending = true  # pilsal_fx_shot과 같은 방법
	var dashed := false
	var t := 0.0
	var done_at := -1.0
	var was_broken := false
	while t < 12.0:
		await process_frame
		t += 1.0 / 60.0
		player.health.current = 99999
		was_broken = was_broken or BossBreak.broken(e)
		var at := e.attack
		if OS.has_environment("HH_PRESS_DEBUG") and int(t * 60) % 30 == 0 and at:
			print("[press-dbg] t %.1f st %d name %s started %s final %s timer %.2f d %.0f" % [t, at.state, at.data.move_name if at.data else "-", BossBigBeat.started(e), BossPilsalDodge.final(e, at.data), at._timer, e.global_position.distance_to(player.global_position)])
		if not dashed and at and at.state == EnemyAttack.State.WINDUP and BossPilsalDodge.final(e, at.data) and at._timer <= left:
			dashed = player.request_dash(Vector2.RIGHT if player.global_position.x < e.global_position.x else Vector2.LEFT)
			if dashed:
				print("[press-movie] dash at left %.2f" % at._timer)
		if dashed and done_at < 0.0 and at and at.state != EnemyAttack.State.WINDUP:
			done_at = t
		if hit and done_at > 0.0 and t - done_at > 0.12 and t - done_at < 0.2 and aa:
			player.global_position = e.global_position + Vector2(0, 70)  # 받아치러 붙는다 (손 입력 대신)
			aa.process_mode = Node.PROCESS_MODE_INHERIT
		if done_at > 0.0 and t - done_at > 3.6:
			break
	print("[press-movie] need %d oks %d answers %d justs %d survives %d groggy %s" % [
		BossFrame.of(e).pilsal_groggy_need, int(e.get_meta(BossPilsalDodge.OKS, 0)), int(e.get_meta(BossPilsalDodge.ANSWERS, 0)),
		int(e.get_meta(BossPilsalDodge.JUSTS, 0)), int(e.get_meta(BossPilsalDodge.SURVIVES, 0)), was_broken])


static func _find(d: EnemyData, nm: String) -> EnemyAttackData:
	var lists: Array = [d.patterns]
	for ph: BossPhaseData in d.phases:
		if ph:
			lists.append(ph.patterns)
	for l: Array in lists:
		for p: EnemyAttackData in l:
			if p and (p.move_name == nm or p.draw_name == nm):
				return p
	return null


func _answer(player: Player, e: Enemy, do_it: bool) -> void:
	await _frames(330, func() -> void:  # 우두머리 등장 글이 걷힐 때까지
		player.global_position = Vector2(0, 160)
		e.global_position = Vector2(0, -60))
	var bb := BossBigBeat.of(e)
	if bb:
		bb.left = 0.0  # 첫 필살 기다림 없이 (영상만)
		if bb.clock:
			bb.clock.pending = true
	player.health.current = player.health.max  # 등장 동안 졸개에게 깎인 것 채움 (일격 몫이 보이게)
	var t := 0.0
	var hp0 := player.health.current
	var lowest := hp0
	var forced := false
	var end_at := -1.0
	while t < 16.0:
		await process_frame
		t += 1.0 / 60.0
		lowest = mini(lowest, player.health.current)
		forced = forced or e.has_meta(BossPilsalAnswer.MUST_HIT)
		if not do_it:  # 안 함: 그 자리에 서 있다 (밀려 화면 밖으로 가지 않게)
			player.global_position = Vector2(0, 160)
		if bb and bb.state == BossBigBeat.State.WAIT and e.attack:  # 영상만: 같은 종류 연속 막기가 필살 시작을 계속 미루지 않게 (구루시마)
			e.attack.last_kind = -1
		if OS.has_environment("HH_PRESS_DEBUG") and int(t * 60) % 20 == 0 and BossPilsalAnswer.answering(e):
			var hs := []
			for w: Variant in e.get_meta(BossPilsalAnswer.TARGETS, []):
				hs.append("%d@%s" % [(w as Enemy).health.current, (w as Enemy).global_position.round()] if is_instance_valid(w) else "x")
			print("[press-dbg] t %.2f p %s %s" % [t, player.global_position.round(), " ".join(hs)])
		if do_it and BossPilsalAnswer.answering(e) and e.has_meta(BossPilsalAnswer.SHOTS_LEFT):  # 되받기: 다가오는 불화살에 내닫는다
			for n in get_nodes_in_group(BossPilsalAnswer.GROUP):
				if n is EnemyArrow and (n as EnemyArrow).global_position.distance_to(player.global_position) < 110.0:
					player.request_dash(((n as EnemyArrow).global_position - player.global_position).normalized())
		elif do_it and BossPilsalAnswer.answering(e) and e.has_meta(PilsalHookAnswer.WHIRLS):  # 갈고리: 소용돌이 뒤로 (우두머리 → 소용돌이 → 영웅)
			var wl: Array = e.get_meta(PilsalHookAnswer.WHIRLS)
			if not wl.is_empty() and is_instance_valid(wl[0]):
				var wp: Vector2 = (wl[0] as Node2D).global_position
				player.global_position = player.global_position.move_toward(wp + (wp - e.global_position).normalized() * 120.0, 4.0)
		elif do_it and BossPilsalAnswer.answering(e):
			for w: Variant in e.get_meta(BossPilsalAnswer.TARGETS, []):  # 남은 첫 답 물체 곁으로 (손 입력 대신)
				if is_instance_valid(w) and not (w as Enemy).health.is_dead():
					player.global_position = player.global_position.move_toward((w as Enemy).global_position + Vector2(0, 50), 4.0)
					break
		if end_at < 0.0 and bb and bb.state == BossBigBeat.State.DOWN:
			end_at = t
		if end_at > 0.0 and t - end_at > 3.0:
			break
	print("[press-movie] boss %s" % e.data.id)
	print("[press-movie] answer do %s ok %d fail %d forced %s hp %d -> lowest %d (max %d) groggy %s" % [do_it,
		int(e.get_meta(BossPilsalAnswer.OK, 0)), int(e.get_meta(BossPilsalAnswer.FAIL, 0)), forced, hp0, lowest, player.health.max, BossBreak.broken(e)])



## 실제 싸움 그대로 (기술 고르기 손대지 않음): 영웅은 무적으로 우두머리 곁 200px에서 평타. 기술 시작 수·군기 꽂은 수를 센다.
func _natural(sp: EnemySpawner, player: Player, e: Enemy, secs: float) -> void:
	var t := 0.0
	var last_state := -1
	var used := {}
	var plants := 0
	var last_planted := 0
	var first_plant := -1.0
	while t < secs:
		await process_frame
		t += 1.0 / 60.0
		player.health.current = player.health.max
		if player.global_position.distance_to(e.global_position) > 220.0:
			player.global_position = e.global_position + (player.global_position - e.global_position).normalized() * 200.0
		var at := e.attack
		if at and at.state != last_state and at.state == EnemyAttack.State.WINDUP and at.data:
			var nm := at.data.move_name if at.data.move_name != "" else String(at.data.resource_name)
			used[nm] = int(used.get(nm, 0)) + 1
		last_state = at.state if at else -1
		var pl := int(e.get_meta(BossFlag.PLANTED, 0))
		if pl > last_planted:
			plants += 1
			if first_plant < 0.0:
				first_plant = t
			print("[press-movie] plant at %.1f s banners %d" % [t, pl - last_planted])
			last_planted = pl
	print("[press-movie] natural far %.0f secs %.0f plants %d first %.1f used %s" % [BossFrame.of(e).flag_far_px, secs, plants, first_plant, used])
