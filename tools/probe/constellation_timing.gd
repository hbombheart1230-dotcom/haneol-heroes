extends SceneTree
## 세종 성좌진 실제 판 시간 재기 (메인 12-08 "그렇게 안 돼 보이는데, 진짜야?"): 모은 정도마다 같은 장면에서 쓰고
## 물리 틱(게임 시간)·실제 시간으로 ① 첫 별 ② 별마다 박힘 ③ 유성 닿음 ④ 남는 별자리 시작·끝 ⑤ 화면의 별자리 선이 다 사라짐을 적는다.
## godot --path . --resolution 330x587 -s res://tools/probe/constellation_timing.gd -- <출력 폴더>

const CHARGES := [0.34, 0.67, 0.95, 1.0]

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner


func _initialize() -> void:
	_run()


func _run() -> void:
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.stage_picked = true
	GameSettings.tutorial_done = true
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_id = &"sejong"
	GameSettings.stage_id = &"gyeongbokgung_1433"
	GameSettings.tutorial_enabled = false
	GameSettings.story_enabled = false
	GameSettings.save_settings()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 200:
		await process_frame
		var p := main.get_node_or_null("Player") as Player
		if p:
			p.grant_invulnerability(9999.0)
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	spawner.active = false
	var s := caster.def_of(SkillCaster.Slot.CHARGE) as ConstellationSkill
	print("DATA star_step %.2f fall_delay %.2f core_delay %.2f rain_linger %.2f hold_by_stage %s hold_fade %.2f hold_pulse %.2f stars %d~%d" % [
		s.star_step, s.fall_delay, s.core_delay, s.rain_linger, str(s.hold_by_stage), s.hold_fade, s.hold_pulse, s.min_stars, s.max_stars])
	for c in CHARGES:
		await _reset()
		await _measure(s, c)
	quit()


func _reset() -> void:
	GameTime.set_base(1.0)
	for i in 150:
		await process_frame
	for c in spawner.get_children():
		if c is Enemy:
			c.free()
	seed(7)
	VfxRng.seed_for_test(7)
	var st: StageTheme = load("res://data/stages/%s.tres" % GameSettings.stage_id)
	var d: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	for i in 8:  # 앞쪽(위)에 흩어 세움 (별자리가 닿는 곳), 멈춰 둠
		var e := spawner.spawn_at(d, player.global_position + Vector2((i % 4 - 1.5) * 95.0, -210.0 - (i / 4) * 95.0))
		if e:
			e.set_physics_process(false)
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
	for i in 30:
		await physics_frame
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	caster.reset_cooldown(SkillCaster.Slot.CHARGE)


func _lines(s: ConstellationSkill) -> int:
	var fx := caster.fx
	var n := 0
	for f: Dictionary in fx._fx:
		if f.get("kind", "") == "slash" and float(f["t"]) < float(f["dur"]):
			var col: Color = f["color"]
			if absf(col.r - s.fx_color.r) < 0.02 and absf(col.g - s.fx_color.g) < 0.02 and absf(col.b - s.fx_color.b) < 0.02:
				n += 1
	return n


func _measure(s: ConstellationSkill, c: float) -> void:
	var stage := s.charge_scaling.stage_of(c)
	caster.cast(SkillCaster.Slot.CHARGE, c)
	var run: ConstellationSkill.StarChainRun = null
	for e in caster.runs.list:
		if e[1] is ConstellationSkill.StarChainRun:
			run = e[1]
	if run == null:
		print("C %.2f stage %d: no run (finished at once?)" % [c, stage])
		return
	var t0 := Time.get_ticks_usec()
	var game := 0.0
	var placed := run.next
	var falls_max := 0
	var ev := {"stars": run.pts.size(), "full": run.full, "star_at": [0.0]}
	var hold_start := -1.0
	var hold_end := -1.0
	var run_end := -1.0
	var last_land := -1.0
	var lines_gone := -1.0
	var lines_peak := 0
	var hold_left0 := -1.0
	while game < 7.0:
		await physics_frame
		game += 1.0 / Engine.physics_ticks_per_second * Engine.time_scale
		if run.next > placed:
			for k in run.next - placed:
				ev["star_at"].append(snappedf(game, 0.01))
			placed = run.next
		var falls := run.shower._falls.size() if run.shower else 0
		falls_max = maxi(falls_max, falls)
		if run.shower and placed >= run.pts.size() and falls == 0 and last_land < 0.0:
			last_land = game
		if run.hold and hold_start < 0.0:
			hold_start = game
			hold_left0 = run.hold.left
		if run.hold and run.hold.done() and hold_end < 0.0:
			hold_end = game
		if run.finished and run_end < 0.0:
			run_end = game
		var ln := _lines(s)
		lines_peak = maxi(lines_peak, ln)
		if hold_end >= 0.0 and ln == 0 and lines_gone < 0.0:
			lines_gone = game
			break
		if run_end >= 0.0 and ln == 0 and lines_gone < 0.0 and run.hold == null:
			lines_gone = game
			break
	var real := (Time.get_ticks_usec() - t0) / 1_000_000.0
	var rs := run.skill
	print("RUNDEF C %.2f star_step %.3f fall_delay %.3f core_delay %.3f rain_linger %.2f hold_for %.2f hold_fade %.2f" % [
		c, rs.star_step, rs.fall_delay, rs.core_delay, rs.rain_linger, rs.hold_for(c), rs.hold_fade])
	print("C %.2f stage %d full %s stars %d | star_at %s | last_land %.2f | hold %.2f→%.2f (set %.2f, data %.2f) | run_end %.2f | lines_gone %.2f (peak %d) | real %.2fs" % [
		c, stage, str(ev["full"]), ev["stars"], str(ev["star_at"]), last_land, hold_start, hold_end, hold_left0, s.hold_for(c),
		run_end, lines_gone, lines_peak, real])
