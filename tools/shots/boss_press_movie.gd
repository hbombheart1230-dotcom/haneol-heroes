extends SceneTree
## 대장 압박 시험 영상 (소리 포함, 12-17 사용자 "와키 깃발은 그냥 녹아버려 … 피하면? 너무 쉽지 않나?"): 실제 main, 한산 와키자카.
## 시험판 스위치 값을 틀에 바로 넣고 (TestToggles는 headless·영상에서 꺼져 있다) 프레임 수로 굴린다 (--write-movie 고정 프레임).
##   flags [before|after] — 군기 멀리 셋 (far 380, 체력 ×3): 군기 꽂기 한 번, 영웅은 가운데, 카메라 조금 멀리.
##                      before·after면 영웅이 군기마다 붙어 평타로 다 꺾는다 (12-17 '오키': 미리 다 꺾으면 필살 막힘).
##   answer <stage> <hero> <mode> <do> — 필살 답 (12-17): HH_BOSS_MODE=<mode>(seal·drum)로 그 무대 우두머리, do=1이면 영웅이 답 물체마다 붙어 평타, 0이면 서 있다가 피할 수 없는 일격.
##   dodge <need> <left> <hit>  — 필살: 영웅은 잡기에 맞고 던져진 뒤, 마지막 칼 예고가 left초 남았을 때 옆으로 내닫는다.
##                       need 0 지금 / 1 가 받아치기 / 2 나 딱 맞춰. hit=1이면 피한 뒤 우두머리 곁으로 붙어 평타 (받아치기).
## HH_FLIPBOOK=0 = 여러 장 효과 끔 ('지금', 구루시마 갈고리 박힘).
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
	if OS.get_environment("HH_FLIPBOOK") == "0":  # 여러 장 효과 '지금' (스위치는 영상에서 꺼져 있어 자원에 바로)
		FlipbookSwitch._d = load(FlipbookSwitch.PATH) as FlipbookSwitch  # 붙잡아 둠 (안 쥐면 풀려 다음 load가 파일 값)
		FlipbookSwitch._d.on = false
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
		f.flag_hp_mult = 1.0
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
	if OS.has_environment("HH_PRESS_LEVEL"):  # 고른 난이도 (0 보통·1 어려움·2 지옥): 답 물체 규칙 (소다 화약통 불·두 타)
		sp.difficulty_mode = int(OS.get_environment("HH_PRESS_LEVEL"))
	var e := sp.spawn_boss()
	if mode != "answer":  # 답 영상은 실제 체력 (피할 수 없는 일격이 얼마나 깎는지 보이게)
		player.health.max = 99999
		player.health.current = 99999
	if mode == "answer":
		await _answer(player, e, a.size() > 4 and a[4] == "1", a.size() > 4 and a[4] == "2", a.size() > 4 and a[4] == "3", int(a[4]) if a.size() > 4 and int(a[4]) >= 4 else 0)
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
	print("[press-movie] flags broken %d powers %s groggy %s" % [int(e.get_meta(BossFlag.BROKEN, 0)), BossFrame.of(e).flag_powers_pilsal, groggy])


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


## walk_away (do=2): 답 대신 멀리 걸어 나간다 — 그래도 마지막 타는 반드시 맞아야 한다 (12-17).
## dash_out (do=3): 답은 안 하고, 범위가 굳으면 바깥쪽으로 내닫는다 → '피했다' (12-17 범위 규칙).
## counter 4 (시마즈 반격 12-20): 반격 창이 열리면 반격 기술 · 5: 어려움 페인트에 반격 → 속음 → 진짜 길이 굳으면 옆으로 내닫기.
func _answer(player: Player, e: Enemy, do_it: bool, walk_away: bool = false, dash_out: bool = false, counter := 0) -> void:
	var dashed := false
	await _frames(330, func() -> void:  # 우두머리 등장 글이 걷힐 때까지
		player.global_position = Vector2(0, 160)
		e.global_position = Vector2(0, -60))
	var bb := BossBigBeat.of(e)
	if bb:
		bb.left = 0.0  # 첫 필살 기다림 없이 (영상만)
		if bb.clock:
			bb.clock.pending = true
	player.health.current = player.health.max  # 등장 동안 졸개에게 깎인 것 채움 (일격 몫이 보이게)
	if OS.has_environment("HH_CHAIN_OLD"):
		TestToggles.force(&"kur_chain_links", 1)
	if OS.has_environment("HH_CHAIN_MANY"):  # 고리 여러 장 (12-17)
		TestToggles.force(&"kur_chain_links", 2)
	var t := 0.0
	var hp0 := player.health.current
	var lowest := hp0
	var forced := false
	var end_at := -1.0
	while t < (48.0 if BossFrame.of(e) and BossFrame.of(e).flag_powers_pilsal else 16.0):  # 와키: 군기 꽂힌 뒤 필살
		await process_frame
		t += 1.0 / 60.0
		lowest = mini(lowest, player.health.current)
		forced = forced or e.has_meta(BossPilsalAnswer.MUST_HIT)
		if BossBigBeat.active(e):
			player.set_meta(&"press_started", true)
		var fighting := BossPilsalAnswer.answering(e) and not e.has_meta(PilsalRange.LOCKED) and not e.has_meta(BossPilsalAnswer.MUST_HIT)
		if not player.has_meta(&"press_started") or fighting:  # 필살 전·답 창 동안 평소 타는 채움 (와키는 창 동안도 싸움 12-17) — 필살 마지막 타만 보이게
			player.health.current = player.health.max
			lowest = player.health.max
		if walk_away and BossPilsalAnswer.answering(e):  # 멀리 걸어 나감 (아래로, 화면 안에서)
			player.global_position = player.global_position.move_toward(Vector2(0, 560), 3.0)
		elif dash_out and e.has_meta(PilsalRange.LOCKED):
			if not dashed:  # 굳는 북 뒤 0.25초 반응하고 한 번 내닫기 + 같은 쪽으로 걷기
				dashed = true
				await _frames(15)
				var dir: Vector2 = e.get_meta(PilsalRange.DIR, Vector2.DOWN)
				var out := dir if PilsalRange.kind_of(e) == PilsalRange.Kind.SWEEP else dir.orthogonal()
				player.set_meta(&"press_out", out)
				player.request_dash(out)
			player.global_position += (player.get_meta(&"press_out", Vector2.ZERO) as Vector2) * float(player.hero.move_speed) / 60.0 if not player.is_dashing() else Vector2.ZERO
		elif counter > 0 and _counter_step(player, e, counter):
			dashed = true
		elif not do_it and not walk_away and not dashed:  # 안 함: 그 자리에 서 있다 (밀려 화면 밖으로 가지 않게)
			player.global_position = Vector2(0, 160)
		if bb and bb.state == BossBigBeat.State.WAIT and e.attack:  # 영상만: 같은 종류 연속 막기가 필살 시작을 계속 미루지 않게 (구루시마)
			e.attack.last_kind = -1
		if OS.has_environment("HH_PRESS_DEBUG") and int(t * 60) % 20 == 0 and BossPilsalAnswer.answering(e):
			var hs := []
			for w: Variant in e.get_meta(BossPilsalAnswer.TARGETS, []):
				hs.append("%d@%s" % [(w as Enemy).health.current, (w as Enemy).global_position.round()] if is_instance_valid(w) else "x")
			print("[press-dbg] t %.2f p %s boss %s %s" % [t, player.global_position.round(), e.global_position.round(), " ".join(hs)])
		if do_it and BossPilsalAnswer.answering(e) and e.has_meta(BossPilsalAnswer.SHOTS_LEFT):  # 되받기: 다가오는 불화살에 내닫는다
			for n in get_nodes_in_group(BossPilsalAnswer.GROUP):
				if n is EnemyArrow and (n as EnemyArrow).global_position.distance_to(player.global_position) < 110.0:
					player.request_dash(((n as EnemyArrow).global_position - player.global_position).normalized())
		elif do_it and BossPilsalAnswer.answering(e):
			for w: Variant in e.get_meta(BossPilsalAnswer.TARGETS, []):  # 남은 첫 답 물체 곁으로 (손 입력 대신)
				if is_instance_valid(w) and not (w as Enemy).health.is_dead():
					var goal := (w as Enemy).global_position + Vector2(0, 50)
					if OS.has_environment("HH_PRESS_HIT_GAP") and int((w as Enemy).get_meta(PilsalTargetRules.HITS, 0)) == 1:  # 두 타 사이를 벌려 금 간 표시가 보이게 (지옥 화약통)
						if not player.has_meta(&"press_gap"):
							player.set_meta(&"press_gap", t + float(OS.get_environment("HH_PRESS_HIT_GAP")))
						if t < float(player.get_meta(&"press_gap")):
							goal = (w as Enemy).global_position + Vector2(0, 190)
					player.global_position = player.global_position.move_toward(goal, float(player.hero.move_speed) / 60.0)
					break
		if OS.has_environment("HH_PRESS_DRAWS") and int(t * 60) % 15 == 0:  # 그리기 호출 (사슬 그림 고리/지금 비교, 12-02 규칙)
			print("[press-draws] t %.2f draws %d chain %s links %s many %s" % [t, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), not get_root().find_children("*", "PilsalChainView", true, false).is_empty(), ChainLinksData and (load("res://data/fx/kur_chain_links.tres") as ChainLinksData).enabled, (load("res://data/fx/kur_chain_links.tres") as ChainLinksData).many])
		if OS.has_environment("HH_PRESS_DEBUG") and int(t * 60) % 60 == 0:
			print("[press-dbg] t %.0f bb %s ans %s must %s banners %d targets %d" % [t, bb.state if bb else -1, BossPilsalAnswer.answering(e), e.has_meta(BossPilsalAnswer.MUST_HIT), BossFlag.live(e).size(), BossPilsalAnswer.left(e) if BossPilsalAnswer.answering(e) else -1])
		if end_at < 0.0 and bb and bb.state == BossBigBeat.State.DOWN:
			end_at = t
		if end_at > 0.0 and t - end_at > 3.0:
			break
	print("[press-movie] boss %s" % e.data.id)
	print("[press-movie] range dodged %d" % int(e.get_meta(PilsalRange.DODGED, 0)))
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


## 시마즈 반격 영상 (12-20): 창이 열리면 진짜 단추 길로 반격 (SkillCaster.cast). 속은 뒤 진짜 길이 굳으면 0.2초 뒤 옆으로 내닫기. 내닫았으면 true.
func _counter_step(player: Player, e: Enemy, counter: int) -> bool:
	var c := player.get_node_or_null("SkillCaster") as SkillCaster
	var leg := int(e.get_meta(PilsalCounterAnswer.LEG, 0))
	if OS.has_environment("HH_PRESS_DEBUG") and e.attack and e.attack.state == EnemyAttack.State.WINDUP and Engine.get_process_frames() % 6 == 0:
		print("[press-dbg] leg %d timer %.2f locked %s fooled %s p %s dash %s hp %d" % [leg, e.attack._timer, e.has_meta(PilsalRange.LOCKED), e.has_meta(PilsalCounterAnswer.FOOLED), player.global_position.round(), player.is_dashing(), player.health.current])
	if c and c.is_counter_open() and int(e.get_meta(PilsalCounterAnswer.WIN_LEG, -1)) == leg and not e.has_meta(PilsalCounterAnswer.MOVE_UNTIL):
		if EnemyAttack.now_sec() >= float(e.get_meta(PilsalCounterAnswer.WIN_TO, 0.0)) - 0.2:  # 창 가운데쯤 누름
			c.cast(SkillCaster.Slot.COUNTER)
			print("[press-movie] counter at leg %d fooled %s ok %d frame %d" % [leg, e.has_meta(PilsalCounterAnswer.FOOLED), int(e.get_meta(PilsalCounterAnswer.OKS, 0)), Engine.get_frames_drawn()])
	if counter == 5 and e.has_meta(PilsalCounterAnswer.FOOLED) and leg > 0 and e.has_meta(PilsalRange.LOCKED) and not player.has_meta(&"press_out"):  # 진짜 길이 그려진 뒤
		if not player.has_meta(&"press_wait"):
			player.set_meta(&"press_wait", EnemyAttack.now_sec() + 0.2)
		elif EnemyAttack.now_sec() >= float(player.get_meta(&"press_wait")):
			var dir: Vector2 = e.get_meta(PilsalRange.DIR, Vector2.DOWN)
			player.set_meta(&"press_out", dir.orthogonal())
			player.request_dash(dir.orthogonal())
	if player.has_meta(&"press_out"):
		if not player.is_dashing():
			player.global_position += (player.get_meta(&"press_out") as Vector2) * float(player.hero.move_speed) / 60.0
		return true
	player.global_position = Vector2(0, 160)
	return false
