extends SceneTree
## 광개토 3타 박자 진단 (12-16, 분석만): 실제 게임 입력 경로로 대시 → 연타를 여러 번 하고, 프레임마다
## 동작·실시간 3D 리그(몸 동작·재생 위치·빠르기)·칼 멈춤·시간 배율·흔들림을 적는다.
## godot --headless --fixed-fps 60 --path . -s res://tools/probe/gw_rhythm.gd -- <out.tsv> [영웅=gwanggaeto] [chain=now|old] [tap=mash|tight]
##   chain old = 12-15 전 4타 (chain_first_step 1, combo_hits 3, step_gap_mults 0.921·0.592·0.658) — 실행 중에만 바꿈.
##   tap mash = 0.1초마다 탭 (빠르게 두드림), tight = 탭 간격(caster.tap_gap)이 풀리자마자 한 번씩.

const STAGE := &"manchuria_395"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var hero := StringName(a[1] if a.size() > 1 else "gwanggaeto")
	var chain: String = a[2] if a.size() > 2 else "now"
	var tap_mode: String = a[3] if a.size() > 3 else "mash"
	var knob: String = a[4] if a.size() > 4 else ""  # 진단용 끄기: noheavy (3타 늦은 감속) · nocast (마무리 누름 멈칫) · 둘 다는 쉼표
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"  # 사용자 설정 파일을 건드리지 않게
	var main: Node = await ShotStage.open(self, STAGE, hero)
	await _frames(180)
	var player := main.get_node("Player") as Player
	if player.hero.id != hero:
		player.change_hero(main.call("hero_by_id", hero))
		await _frames(30)
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.health.max = 99999
	player.health.current = 99999
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	for e in get_nodes_in_group("enemies"):
		if e != null and is_instance_valid(e):
			e.queue_free()
	await _frames(2)
	var foe := spawner.spawn_at(load("res://data/enemies/yodong_heavy.tres") as EnemyData, spot + Vector2(120, 0))
	foe.health.max = 9999999
	foe.health.current = 9999999
	if foe.attack:
		foe.attack.hold(9999.0)
	foe.move_speed = 0.0
	var view := player.get_node("PlayerView") as PlayerView
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := caster.auto_attack()
	caster.apply_kit(player.hero.kit)  # 저장된 영웅(다른 도구가 남긴 설정)이 먼저 붙은 경우: 이 영웅의 기술·평타로
	atk.data = player.hero.attack
	if chain == "old":
		var d := atk.stats()
		d.chain_first_step = 1
		d.step_gap_mults = PackedFloat32Array([0.921, 0.592, 0.658])
		caster.kit.combo_hits = 3
	if "noheavy" in knob:
		Feedback.feel_data().impact_data().heavy_slow_hold = 0.0
	if "nocast" in knob and player.hero.blade_bite:
		player.hero.blade_bite.finisher_cast_stop = 0.0
	var auto := player.get_node_or_null("AutoAttack")
	var ev := [""]
	atk.melee_windup.connect(func(_d: Vector2) -> void: ev[0] += "windup%d:%s " % [atk.chain_step, atk.chain_anim()])
	atk.melee_swung.connect(func(_d: Vector2, h: int) -> void: ev[0] += "contact%d:h%d " % [atk.chain_step, h])
	caster.skill_started.connect(func(_s: int, d: SkillDef) -> void: ev[0] += "skill:%s " % String(d.id))
	caster.skill_cast.connect(func(_s: int, h: int) -> void: ev[0] += "skillhit:h%d " % h)
	caster.combo_count.connect(func(n: int) -> void: ev[0] += "count%d " % n)
	player.dash_started.connect(func(_d: Vector2) -> void: ev[0] += "dash ")
	var rig: Node = view.get("rig")
	print("RHYTHM tap=%s attack_ok=%s hero=%s/%s chain=%s tap=%s live3d=%s auto=%s" % [String(caster.kit.tap.id), atk.stats() == player.hero.attack, hero, player.hero.id, chain, tap_mode, rig != null, auto != null])
	var lines: PackedStringArray = ["f\tt\tanim\toneshot\tos_left\thold\thitstop\tspr_speed\trig_anim\trig_speed\trig_pos\ttscale\ttrauma\tchain\tbite\tdashing\tev"]
	var f := 0
	for cycle in 4:
		# 대시 먼저 (사용자 습관): 적에서 떨어져 있다가 적 쪽으로 내닫고, 닿으면 연타.
		ShotStage.move_hero(main, spot - Vector2(140, 0))
		player.facing = Vector2.RIGHT
		foe.global_position = spot + Vector2(120, 0)
		for i in 6:
			f = await _log(f, lines, ev, view, atk, player, rig)
		player.request_dash(Vector2.RIGHT)
		var guard := 0
		while (player.is_dashing() or guard < 2) and guard < 60:
			guard += 1
			f = await _log(f, lines, ev, view, atk, player, rig)
		foe.global_position = player.global_position + Vector2(115, 0)
		var next_tap := 0
		for k in 150:  # 2.5초 두드림
			if (tap_mode == "mash" and k % 6 == 0) or (tap_mode == "tight" and k >= next_tap):
				caster.combo_tap()
				ev[0] += "tap "
				next_tap = k + maxi(int(ceil(maxf(caster.tap_gap(), 0.05) * 60.0)), 1)
			f = await _log(f, lines, ev, view, atk, player, rig)
		for k in 90:  # 쉼 (연계 끊김)
			f = await _log(f, lines, ev, view, atk, player, rig)
	var fa := FileAccess.open(out, FileAccess.WRITE)
	fa.store_string("\n".join(lines))
	fa.close()
	print("RHYTHM done frames=%d" % f)
	quit()


func _log(f: int, lines: PackedStringArray, ev: Array, view: PlayerView, atk: AutoAttack, player: Player, rig: Node) -> int:
	await process_frame
	var rig_anim := ""
	var rig_speed := -1.0
	var rig_pos := -1.0
	if rig:
		rig_anim = rig.call("body_anim")
		rig_speed = rig.call("body_speed")
		var tr: AnimationTree = rig.get("tree")
		var p: Variant = tr.get("parameters/body_%s/current_position" % rig_anim) if tr else null
		rig_pos = float(p) if p != null else -1.0
	var trauma := Feedback.instance.trauma if Feedback.instance else -1.0
	lines.append("%d\t%.4f\t%s\t%s\t%.3f\t%.3f\t%.3f\t%.2f\t%s\t%.2f\t%.3f\t%.2f\t%.3f\t%d\t%.3f\t%d\t%s" % [f, f / 60.0,
		view.current_anim(), view._oneshot, view._oneshot_left, view._hold_left, view._hitstop_left, view._sprite.speed_scale,
		rig_anim, rig_speed, rig_pos, Engine.time_scale, trauma, atk.chain_step, player.bite.left() if player.bite else 0.0,
		1 if player.is_dashing() else 0, String(ev[0]).strip_edges()])
	ev[0] = ""
	return f + 1


func _frames(n: int) -> void:
	for i in n:
		await process_frame
