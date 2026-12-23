extends "res://tools/sim/game_autopilot.gd"
## 적장 사냥에서 전장을 넘는 진짜 길 (장면 새로 열기) 확인 + 낱장: 첫 칸 알림 → 중장 칸 → 대장 뒤 패 → 먹 덮기 → 둘째 전장.
## 싸움은 건너뛴다 (적을 치우고 물결을 넘김). HH_AP_HERO, HH_HUNT_AT. → <출력>/hunt_*.png, [hunt-travel] 줄 (맞지 않으면 끝값 1).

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
	var from := int(OS.get_environment("HH_HUNT_AT"))  # 몇 번째 전장부터 (2 = 제 전장 끝 → 섞인 전장으로)
	FoeHunt.stage_index = from
	current_scene.restart()
	await _wait(20)
	var m := current_scene
	_check("첫 전장", FoeHunt.on() and m.run_config.stage.waves.waves.size() == 2 and FoeHuntRun.of(m) != null)
	await _until(func() -> bool: return m.spawner.waves.phase == WaveRunner.Phase.RUN, 600)
	await _shot("1_first_step", 25)
	m.player.grant_invulnerability(600.0)
	await _until(func() -> bool: return m.hud.stage_title_alpha() <= 0.0, 600)
	await _shot("1b_first_banner", 30)
	await _until(func() -> bool: return not m.hud.wave_banner_busy(), 300)
	await _clear(m)
	await _until(func() -> bool: return _pick(m) and _zone(m).state == ZoneHop.State.AWAIT, 900)
	await _shot("2_next_prompt", 40)
	_zone(m)._hop()
	await _until(func() -> bool: return m.spawner.waves.index == 1, 900)
	await _shot("3_second_step", 25)
	await _clear(m)
	await _until(func() -> bool: return _pick(m) and _zone(m).state == ZoneHop.State.AWAIT, 900)
	_zone(m)._hop()
	await _until(func() -> bool: return m.spawner.boss_spawned_once, 1200)
	await _wait(90)
	m.player.health.current = roundi(m.player.health.max * 0.5)
	for e in m.spawner.get_children():
		if e is Enemy and (e as Enemy).data.is_boss:
			RunOffers.on_enemy_killed(m, e)
			break
	await _until(func() -> bool: return m.is_choosing(), 900)
	await _shot("4_after_boss_cards", 40)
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
	_check("다음 전장 %s → %s" % [FoeHunt.stage_id_at(from), n.run_config.stage.id], n.run_config.stage.id == FoeHunt.stage_id_at(from + 1) and FoeHunt.stage_index == from + 1)
	_check("경지 %d → %d" % [lv, n.progress.level], n.progress.level == lv)
	_check("패 %d → %d" % [cards, _sum(n.progress.stacks)], _sum(n.progress.stacks) == cards)
	_check("체력 몫 %.2f → %.2f" % [hp, float(n.player.health.current) / n.player.health.max], absf(hp - float(n.player.health.current) / n.player.health.max) < 0.03)
	_check("판이 돈다", not paused and n.state.is_playing() and not n.waiting_pick)
	await _until(func() -> bool: return n.spawner.waves.phase == WaveRunner.Phase.RUN, 900)
	await _shot("7_fourth_step", 25)
	n.player.grant_invulnerability(600.0)
	await _until(func() -> bool: return n.hud.stage_title_alpha() <= 0.0, 600)
	await _shot("7b_step_banner", 30)
	_check("칸 셈", FoeHunt.steps_won(n.spawner.waves, false) == (from + 1) * 3)
	n.player.health.current = 1
	n.state.player_died()
	await _wait(30)
	var res: Dictionary = n.hud.side_result.get("values", {})
	_check("결과 %s" % str(res), int(res.get("n", -1)) == (from + 1) * 3)
	await _shot("8_result", 30)
	RunEnd.press(n, &"replay")
	await _wait(20)
	_check("다시 하기 = 첫 칸", current_scene.run_config.stage.id == h.campaign.slots[0].id and current_scene.progress.level == 1 and FoeHunt.on())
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
