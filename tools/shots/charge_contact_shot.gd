extends SceneTree
## 졸병 돌진에 맞는 순간 여덟 틀 (12-28): 4군 졸병 하나가 240px 밖에서 선 영웅에게 돌진 — 예고 끝 2틀 전부터 2틀(1/30초)마다.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/charge_contact_shot.gd -- <out>
## 결과 <out>/c0~c7.png (실제 게임 크기) + "FRAME <n> dist=<몸과 영웅 거리> hp=<체력>".

func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, &"four_garrisons_1443", &"sejong")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.set_physics_process(false)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var e: Enemy = null
	for i in 40:
		e = sp.spawn_at(load("res://data/enemies/fg_soldier.tres"), p.global_position + Vector2(-240, 40), Callable(), true)
		if e:
			break
	for i in 40:
		await physics_frame
		e.global_position = p.global_position + Vector2(-240, 40)
	var a := e.attack
	var list: Array = a.patterns if not a.patterns.is_empty() else [a.data]
	a.data = list.filter(func(x: EnemyAttackData) -> bool: return x.kind == EnemyAttackData.Kind.CHARGE)[0]
	a.cancel()
	a.shot_gate = Callable()
	print("BEGIN %s" % a.begin_windup(e.global_position, p))
	EnemyActions.on_windup(e)
	while a.state == EnemyAttack.State.WINDUP and a._timer > 2.5 / 60.0:
		await physics_frame
	for n in 8:
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/c%d.png" % [out, n])
		print("FRAME %d dist=%.0f hp=%d state=%d" % [n, e.global_position.distance_to(p.global_position), p.health.current, a.state])
		await physics_frame
		await physics_frame
	print("CC done")
	quit()
