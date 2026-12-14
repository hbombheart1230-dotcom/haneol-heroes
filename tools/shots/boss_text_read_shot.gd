extends SceneTree
## 대장 글 읽힘 전후 촬영 (12-14): 간판 이름(대장이 화면 위쪽) · 필살 외침 · 셈 — 같은 장면을 가지마다 찍어 나란히 본다.
## 막힘 피하기: 평타 끔 + 이 영웅 셈 깎기 0 (셈이 안 깨짐), 70% 등장 대열 끔 (부르기 사본 entrance_hp 0), 영웅 무적, 필살부터 영웅 제자리.
## godot --path . --resolution 330x587 -s res://tools/shots/boss_text_read_shot.gd -- <출력 폴더> [무대 id]
## 결과: <출력>/1_sig.png 2_pilsal.png 3_count.png + 줄 READSHOT <순간> draws <n>

var main: Node
var boss: Enemy
var player: Player
var gap := 260.0
## 거짓이면 영웅을 제자리에 둔다 (필살 동안 따라 움직이면 칼 길에서 벗어남 = 피함 → 그로기로 셈이 저절로 끝나 보임, 12-14 탐침).
var follow := true


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(7)
	main = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "hansan_1592"), &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	boss = sp.spawn_boss()
	var f := BossFrame.of(boss)
	if f:
		if f.calls:
			f.calls = f.calls.duplicate()
			f.calls.entrance_hp = 0.0
		f.check_k = f.check_k.duplicate()
		f.check_k[&"yi_sun_sin"] = 0.0
	await _wait(4.5)
	boss.phase_invuln = 0.0
	var sig: EnemyAttackData = null
	for d: EnemyAttackData in boss.data.patterns:
		if sig == null and d.move_rank == EnemyAttackData.MoveRank.SIGNATURE:
			sig = d
	var keep := boss.attack.patterns.duplicate()
	if sig:
		boss.attack.set_patterns([sig])
		await _until(func() -> bool: return _has_label(sig.move_name), 20.0)
		await _wait(0.15)
		await _shot(out, "1_sig")
	boss.attack.set_patterns(keep)
	gap = 130.0
	await _wait(2.0)
	var line := f.pilsal_lines[0] if f and f.pilsal_lines.size() > 0 else 0.85
	boss.health.current = int(boss.health.max * (line - 0.01))
	var beat := BossBigBeat.of(boss)
	if beat and beat.clock:
		beat.clock.pending = true
	follow = false
	for i in 600:  # 10초: 필살 흐름 탐침
		await process_frame
		_hold()
		var d: EnemyAttackData = boss.attack.data
		print("P2 f%d hp %.3f beat %s pend %s atk %s st %s chk %s cue %s broken %s dist %.0f" % [i, float(boss.health.current) / boss.health.max, beat.state if beat else -1,
			beat.clock.pending if beat and beat.clock else false, d.resource_name if d else "-", boss.attack.state, BossBreakCheck.checking(boss),
			BigBeatCueView.of(boss) != null, BossBreak.broken(boss), player.global_position.distance_to(boss.global_position)])
		if BigBeatCueView.of(boss) != null and i > 30:
			break
	await _until(func() -> bool: return BigBeatCueView.of(boss) != null, 20.0)
	await _wait(0.6)
	await _shot(out, "2_pilsal")
	await _wait(1.0)
	await _shot(out, "3_count")
	print("READSHOT done ", out)
	quit()


func _shot(out: String, name: String) -> void:
	await RenderingServer.frame_post_draw
	var draws := int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	root.get_texture().get_image().save_png("%s/%s.png" % [out, name])
	print("READSHOT %s draws %d cue %s" % [name, draws, str(BigBeatCueView.of(boss) != null)])


func _has_label(t: String) -> bool:
	var fx = Feedback.instance.fx if Feedback.instance else null
	if fx == null:
		return false
	for f: Dictionary in fx.get("_fx"):
		if f["kind"] == "number" and String(f["text"]) == Loc.t(t):
			return true
	return false


func _until(cond: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not bool(cond.call()):
		await process_frame
		_hold()
		t += 1.0 / 60.0


func _wait(seconds: float) -> void:
	var t := 0.0
	while t < seconds:
		await process_frame
		_hold()
		t += 1.0 / 60.0


func _hold() -> void:
	if follow and is_instance_valid(boss):
		player.global_position = player.global_position.lerp(boss.global_position + Vector2(0, gap), 0.1)
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
