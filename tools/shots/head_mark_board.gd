extends SceneTree
## 머리 위 표식 칸 (HeadMark, 12-24): 실제 전장에서 정예·대장·거인 머리 위에 뜻마다. 폰 크기 그대로.
## godot --path . --resolution 540x960 -s res://tools/shots/head_mark_board.gd -- <출력>  → <뜻>_<0..5>.png (0.1초 사이)

const KINDS := ["guard", "hurt", "cuts2", "cutsfull", "bugs", "pair", "none"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_marks.cfg"
	seed(3)
	var main: Node = await ShotStage.open(self, &"tsushima_1419", &"yi_sun_sin")
	for i in 60:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	(p.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	create_timer(240.0, true, false, true).timeout.connect(quit)  # 어디서 멈춰도 끝나게
	p.visible = false
	var rule := (load("res://data/upgrades/branch_rules/yi_sun_sin_cut.tres") as Resource).get("effect") as BranchRuleCut
	await _set_of(sp, p, {"waegun_elite": Vector2(-150, -40), "waegun_commander": Vector2(20, 60), "waegun_soldier": Vector2(160, -40)}, rule, out, "a")
	await _set_of(sp, p, {"tsushima_pirate_chief": Vector2(0, 150)}, rule, out, "b")
	quit()


func _set_of(sp: EnemySpawner, p: Player, at: Dictionary, rule: BranchRuleCut, out: String, label: String) -> void:
	for x in sp.get_children():
		if x is Enemy:
			x.free()
	var es: Array[Enemy] = []
	for id: String in at:
		var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id), p.global_position + at[id])
		e.health.damageable = false
		es.append(e)
	for i in 30:
		await process_frame
	for i in es.size():
		es[i].attack.cancel()
		es[i].global_position = p.global_position + (at.values()[i] as Vector2)
		es[i].set_physics_process(false)
	for kind: String in KINDS:
		for f in 60:
			for e in es:
				if is_instance_valid(e):
					_mark(e, kind, rule)
			await process_frame
			if f >= 24 and f % 6 == 0:
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png("%s/%s_%s_%d.png" % [out, label, kind, (f - 24) / 6])
		print("[marks] %s 그리기 %d" % [kind, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		for e in es.filter(func(x: Variant) -> bool: return is_instance_valid(x)):
			e.phase_invuln = 0.0
			e.remove_meta(BranchRuleCut.N)
			if HeadMark.of(e):
				HeadMark.of(e).free()
		for f in 20:
			await process_frame
	for e in es:
		if is_instance_valid(e):
			print("[marks-at] %s %s %s" % [label, e.data.id, e.get_viewport().get_canvas_transform() * (e.global_position + Vector2(0, GuardIcon.head_y(e, GuardIconData.get_default())))])


func _mark(e: Enemy, kind: String, rule: BranchRuleCut) -> void:
	match kind:
		"guard":
			e.phase_invuln = 5.0
		"hurt":
			HeadMark.put(e, HeadMark.Kind.HURT_MORE, 1.0)
		"cuts2", "cutsfull":
			e.set_meta(BranchRuleCut.LAST, EnemyAttack.now_sec())
			e.set_meta(BranchRuleCut.N, 2 if kind == "cuts2" else rule.need_of(e) - 1)
			HeadMark.cuts(e, rule)
		"bugs":
			HeadMark.hold(e, HeadMark.Kind.BUGS, true)
		"pair":
			HeadMark.put(e, HeadMark.Kind.PAIR, 0.6)
