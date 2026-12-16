extends SceneTree
## 대장 압박 시험 영상 (소리 포함, 12-17 사용자 "와키 깃발은 그냥 녹아버려 … 피하면? 너무 쉽지 않나?"): 실제 main, 한산 와키자카.
## 시험판 스위치 값을 틀에 바로 넣고 (TestToggles는 headless·영상에서 꺼져 있다) 프레임 수로 굴린다 (--write-movie 고정 프레임).
##   flags            — 군기 멀리 셋 (far 380, 체력 ×3): 군기 꽂기 한 번, 영웅은 가운데, 카메라 조금 멀리.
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
	if mode == "flags":
		f.flag_far_px = 380.0
		f.flag_hp_mult = 3.0
	else:
		f.pilsal_groggy_need = int(a[1]) if a.size() > 1 else 0
	main = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	await _frames(120)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	for c in sp.breather.get_connections():  # 강화 고르기 화면이 뜨지 않게 (영상만)
		sp.breather.disconnect(c["callable"])
	var e := sp.spawn_boss()
	player.health.max = 99999
	player.health.current = 99999
	if mode == "flags":
		await _flags(sp, player, e)
	else:
		await _dodge(player, e, float(a[2]) if a.size() > 2 else 0.15, a.size() > 3 and a[3] == "1")
	quit()


func _flags(sp: EnemySpawner, player: Player, e: Enemy) -> void:
	var mid := BossFlagFar.center_of(sp, e)
	var cam: Camera2D = Feedback.instance.camera if Feedback.instance else null
	if cam:
		cam.zoom *= 0.62  # 둘레 380 군기가 다 보이게
	var atk := _find(e.data, "군기 꽂기")
	await _frames(60, func() -> void:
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
