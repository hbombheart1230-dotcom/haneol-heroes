extends SceneTree
## 거인 키 맞춤 확인 (12-20): 실제 main, 그 거인 전장 마지막 구역에 순신 + 거인 하나. 영웅은 무적, 평타로 싸우게 둔다.
## 폰 크기(330x587)에서 영웅과 칼질이 거인 몸에 묻히지 않나 보려고 0.5초마다 x1 화면을 남기고, 그 칸의 그리기 호출을 적는다.
## grow면 변신 거인(GiantForm)을 바로 다 큰 모습으로 (모용희 50% 변신 뒤).
## godot --path . --resolution 330x587 -s res://tools/shots/giant_fight_shot.gd -- <출력 폴더> <전장> <거인 id> [grow]
## 나오는 것: fight_<k>.png, [dc] 줄 (k draw prim), [dc_avg] 줄.

const HERO := &"yi_sun_sin"
const FRAMES := 8


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	GameSettings.settings_path = OS.get_user_data_dir() + "/giant_fight_%s.cfg" % a[2]
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(stage, HERO)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	if HeroRoute.index_of(stages, stage) < 0:
		stages.append(load("res://data/stages/%s.tres" % stage) as StageTheme)
		main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	hop.plan.current = hop.plan.zones.size() - 1
	hop._apply(hop.plan.zone(), true)
	player.global_position = hop.plan.zone().entry + Vector2(0, -500)
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await _wait(3.0)
	var base := player.global_position
	var e := spawner.spawn_at(load("res://data/enemies/%s.tres" % a[2]) as EnemyData, base + Vector2(0, -230))
	if a.size() > 3 and a[3] == "grow" and e:
		GiantForm.start(e)
		GiantForm.of(e)._set_size(1.0)
	await _wait(1.0)
	var rig := EnemySprite3D.rig_of(e) if e else null
	print("[mat] rig=%s" % [rig])
	if rig:
		var pv := rig.get("pivot") as Node3D
		for mi in pv.find_children("*", "MeshInstance3D", true, false):
			var mo: Material = (mi as MeshInstance3D).material_override
			print("[mat] %s override=%s active=%s look=%s" % [mi.name, mo, (mi as MeshInstance3D).get_active_material(0), (rig.get("data") as Live3DHeroData).state_look])
			var mmi := mi as MeshInstance3D
			print("[xf] mi=%s aabb=%s skel=%s" % [mmi.global_transform, mmi.mesh.get_aabb(), mmi.get_node_or_null(mmi.skeleton)])
			var sk := mmi.get_node_or_null(mmi.skeleton) as Skeleton3D
			if sk:
				print("[xf] skel=%s hips=%s head=%s" % [sk.global_transform, sk.get_bone_global_pose(sk.find_bone("Hips")).origin, sk.get_bone_global_pose(sk.find_bone("Head")).origin])
			if mo is ShaderMaterial:
				print("[mat] amount=%s reveal=%s y=%s..%s tex=%s" % [mo.get_shader_parameter("amount"), mo.get_shader_parameter("reveal"), mo.get_shader_parameter("y_min"), mo.get_shader_parameter("y_max"), mo.get_shader_parameter("albedo_tex")])
	var sum := 0.0
	for k in FRAMES:
		await _wait(0.5)
		await RenderingServer.frame_post_draw
		var dc := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var prim := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))
		sum += dc
		print("[dc] %d draw=%d prim=%d" % [k, dc, prim])
		root.get_texture().get_image().save_png("%s/fight_%d.png" % [out, k])
	print("[dc_avg] %s %.1f" % [a[2], sum / FRAMES])
	if is_instance_valid(e):  # 온몸이 보이게: 우두머리를 영웅 아래에 세움
		e.set_physics_process(false)
		player.global_position = hop.plan.zone().entry + Vector2(0, -760)
		e.global_position = player.global_position + Vector2(40, 230)
		(player.get_node("Camera2D") as Camera2D).reset_smoothing()
		for k in 3:
			await _wait(0.4)
			await RenderingServer.frame_post_draw
			print("[dc] pose_%d draw=%d" % [k, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))])
			root.get_texture().get_image().save_png("%s/pose_%d.png" % [out, k])
	if is_instance_valid(e):
		var m := e.sprite.material as ShaderMaterial
		print("[giant] %s look=%.3f size=%.3f rim=%.2f halo=%.3f" % [a[2], EnemySprite.look(e), e.size_mult,
			float(m.get_shader_parameter("rim_width")) if m else -1.0, float(m.get_shader_parameter("halo_alpha")) if m else -1.0])
	main.queue_free()
	await _wait(0.3)
	quit()


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
