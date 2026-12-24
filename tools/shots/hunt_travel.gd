extends "res://tools/sim/game_autopilot.gd"
## 적장 사냥에서 칸을 넘는 진짜 길 (장면 새로 열기) 확인 + 낱장: 칸의 적장이 다 나옴 → 하나씩 쓰러뜨림 (남으면 안 끝남) →
## 모두 쓰러지면 패 → 먹 덮기 → 다음 칸. 싸움은 건너뛴다 (적장을 바로 쓰러뜨림). HH_AP_HERO, HH_HUNT_AT (몇째 칸부터, 0부터). → <출력>/hunt_*.png, [hunt-travel] 줄 (맞지 않으면 끝값 1).

var _out := ""
var _bad := 0


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var hero := OS.get_environment("HH_AP_HERO") if OS.get_environment("HH_AP_HERO") != "" else "yi_sun_sin"
	var path := "res://data/heroes/%s.tres" % hero
	var h := load(path) as HeroData
	_stage = String(h.campaign.slots[0].id)
	_settings(path)
	SceneBeat.enabled = true
	change_scene_to_packed(load(MAIN))
	await _wait(5)
	SideMode.start(SideMode.HUNT, h)
	FoeHunt.start(current_scene, h)
	var from := int(OS.get_environment("HH_HUNT_AT"))  # 몇째 칸부터 (0 중장 하나 · 3 대장 + 중장 · 4 대장 둘 · 5 대장 둘 + 중장)
	FoeHunt.stage_index = from
	current_scene.restart()
	await _wait(20)
	var m := current_scene
	var run := FoeHuntRun.of(m)
	var g := FoeHunt.rung(from)
	var want: int = (g["bosses"] as Array).size() + (g["mids"] as Array).size()
	print("[hunt-travel] 칸 %d 주인 %s 대장 %s 중장 %s" % [from, g["host"], g["bosses"], (g["mids"] as Array).map(func(e: EnemyData) -> StringName: return e.id)])
	_check("칸 하나 = 물결 하나", FoeHunt.on() and m.run_config.stage.waves.waves.size() == 1 and run != null)
	m.player.grant_invulnerability(600.0)
	await _until(func() -> bool: return FoeHunt.commanders_left(m.spawner) >= want and m.spawner._warnings == 0, 1800)
	_check("적장 %d이 다 나옴 (%d)" % [want, FoeHunt.commanders_left(m.spawner)], FoeHunt.commanders_left(m.spawner) == want)
	var grunts := 0
	for c in m.spawner.get_children():
		if c is Enemy and FoeHuntOnly.grunt((c as Enemy).data):
			grunts += 1
	_check("졸병 없음 (%d)" % grunts, grunts == 0)
	await _shot("1_rung", 60)
	await _until(func() -> bool: return m.hud.stage_title_alpha() <= 0.0, 600)
	await _shot("1b_banner", 30)
	m.player.health.current = roundi(m.player.health.max * 0.5)
	var foes: Array = m.spawner.get_children().filter(func(c: Node) -> bool: return c is Enemy and ((c as Enemy).data.is_boss or (c as Enemy).data.boss_feel != null))
	foes.sort_custom(func(x: Enemy, y: Enemy) -> bool: return x.data.is_boss and not y.data.is_boss)  # 대장부터 쓰러뜨린다: 남은 적장이 있으면 안 끝나야
	for i in foes.size():
		(foes[i] as Enemy).health.kill()
		await _wait(45)
		if i < foes.size() - 1:
			_check("적장이 남아 있으면 칸이 안 끝남 (%d 남음)" % (foes.size() - 1 - i), not run.won_stage and m.state.is_playing() and not m.is_choosing())
			await _shot("2_one_down_%d" % i, 10)
	await _until(func() -> bool: return run.won_stage and m.is_choosing(), 1800)
	_check("모두 쓰러지면 칸 끝", run.won_stage)
	await _shot("4_after_cards", 40)
	var id := m.get_instance_id()
	await _until(func() -> bool: return not is_instance_valid(m) or not m.is_choosing() or not _pick(m), 1)
	while is_instance_valid(m) and m.is_choosing():
		_pick(m)
		await _wait(5)
	var lv := int(m.progress.level) if is_instance_valid(m) else -1
	var cards := _sum(m.progress.stacks) if is_instance_valid(m) else -1
	var hp: float = float(m.player.health.current) / m.player.health.max if is_instance_valid(m) else -1.0
	await _wait(18)
	await _shot("5_cover", 0)
	await _until(func() -> bool: return is_instance_valid(current_scene) and current_scene.get_instance_id() != id and current_scene.get("state") != null, 600)
	await _wait(6)
	var n := current_scene
	await _shot("6_arrive", 6)
	_check("다음 전장 %s → %s" % [String(FoeHunt.rung(from).get("host", "")), n.run_config.stage.id], n.run_config.stage.id == String(FoeHunt.rung(from + 1).get("host", "")) and FoeHunt.stage_index == from + 1)
	_check("경지 %d → %d" % [lv, n.progress.level], n.progress.level == lv)
	_check("패 %d → %d" % [cards, _sum(n.progress.stacks)], _sum(n.progress.stacks) == cards)
	_check("체력 몫 %.2f → %.2f" % [hp, float(n.player.health.current) / n.player.health.max], absf(hp - float(n.player.health.current) / n.player.health.max) < 0.03)
	_check("판이 돈다", not paused and n.state.is_playing() and not n.waiting_pick)
	await _until(func() -> bool: return n.spawner.waves.phase != WaveRunner.Phase.GAP, 900)  # 중장 칸은 물결, 대장 칸은 바로 대장 기다림
	await _shot("7_fourth_step", 25)
	n.player.grant_invulnerability(600.0)
	await _until(func() -> bool: return n.hud.stage_title_alpha() <= 0.0, 600)
	await _shot("7b_step_banner", 30)
	_check("칸 셈", FoeHunt.steps_won(n.spawner.waves, false) == from + 1)
	n.player.health.current = 1
	n.state.player_died()
	await _wait(30)
	var res: Dictionary = n.hud.side_result.get("values", {})
	_check("결과 %s" % str(res), int(res.get("n", -1)) == from + 1)
	await _shot("8_result", 30)
	RunEnd.press(n, &"replay")
	await _wait(20)
	_check("다시 하기 = 첫 칸", FoeHunt.stage_index == 0 and current_scene.progress.level == 1 and FoeHunt.on())
	print("[hunt-travel] %s bad %d" % [hero, _bad])
	FoeHunt.stop()
	BossSim.reset_globals()
	quit(1 if _bad > 0 else 0)


func _check(what: String, ok: bool) -> void:
	_bad += 0 if ok else 1
	print("[hunt-travel] %s %s" % ["OK" if ok else "BAD", what])


func _until(f: Callable, frames: int) -> void:
	for i in frames:
		if f.call():
			return
		await process_frame
	_check("기다림 %d틀 넘음" % frames, frames <= 1)


## 고르는 중이면 첫 장. 고를 것이 없으면 true.
func _pick(m: Node) -> bool:
	if not is_instance_valid(m) or not m.is_choosing():
		return true
	if m.seal_choice.is_open():
		m.seal_choice.pick(0)
	return false


func _zone(m: Node) -> ZoneHop:
	for c in m.get_children():
		if c is ZoneHop:
			return c
	return null


func _clear(m: Node) -> void:
	m.player.grant_invulnerability(600.0)
	m.spawner.waves._queue = []
	for i in 40:
		for e in m.spawner.get_children():
			if e is Enemy or e is SpawnWarning:
				e.queue_free()
		m.spawner._warnings = 0
		await process_frame


func _sum(d: Dictionary) -> int:
	var n := 0
	for k in d:
		n += int(d[k])
	return n


func _shot(name: String, after: int) -> void:
	await _wait(after)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/hunt_%s.png" % [_out, name])
