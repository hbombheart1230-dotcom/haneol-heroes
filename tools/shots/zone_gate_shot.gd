extends SceneTree
## 구역 넘는 자리 문 (ZoneGate) 전·후 캡처: 실제 main 장면 그 전장 첫 구역에서 영웅을 첫 문 앞에 세우고
##   <stage>_intact.png : 성한 문
##   <stage>_broken.png : smash 뒤 (부서진 그림)
## godot --path . --resolution 720x1280 -s res://tools/shots/zone_gate_shot.gd -- <out 폴더> <무대 id> [영웅 id]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "manchuria_395")
	var hero := StringName(a[2] if a.size() > 2 else "gwanggaeto")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.free()
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var gate := main.get_node("Arena").get_node_or_null(ZoneGate.NAME) as ZoneGate
	if gate == null or gate.gates.is_empty():
		print("SHOT %s: no gate" % stage)
		quit()
		return
	var g: Sprite2D = gate.gates[0]
	var away := Vector2(-150, 60) if g.position.x > 400.0 else Vector2(0, 300)  # 초충도는 오른쪽 넘기 (가로 이음)
	player.global_position = g.global_position + away
	for i in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_intact.png" % [out, stage])
	gate.smash(g.global_position - away.normalized() * 60.0, -away.normalized())
	for i in 12:
		await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/%s_broken.png" % [out, stage])
	print("SHOT %s gate at %s size %s" % [stage, g.global_position, g.texture.get_size()])
	quit()
