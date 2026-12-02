extends SceneTree
## 칠 때 몸 돌리기 촬영: 적 곁을 옆으로 오가며 걷는 동안 평타 (몸이 적을 보는지, 홱홱 도는지).
## godot --path <wt> --resolution 720x1280 --fixed-fps 15 -s <이 파일> -- <출력 폴더> <영웅> <무대>

const STEP := 1.0 / 15.0


func _initialize() -> void:
	_run()


func _nearest(p: Player) -> Enemy:
	var best: Enemy = null
	for e in root.get_tree().get_nodes_in_group(Enemy.GROUP):
		var en := e as Enemy
		if en and not en.health.is_dead() and (best == null or en.global_position.distance_to(p.global_position) < best.global_position.distance_to(p.global_position)):
			best = en
	return best


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(args[2]), StringName(args[1]))
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for i in 400:
		await process_frame
		var e0 := _nearest(player)
		if e0 and e0.global_position.distance_to(player.global_position) < 200.0:
			break
	for e in root.get_tree().get_nodes_in_group(Enemy.GROUP):  # 오래 맞게 (찍는 동안 안 죽게)
		var en := e as Enemy
		en.health.max = 99999
		en.health.current = 99999
	var plan := [[Vector2(1, 0), 0.9], [Vector2(-1, 0), 1.2], [Vector2(1, 0.2), 0.9], [Vector2(0, 1), 0.7], [Vector2(0, -1), 0.7], [Vector2.ZERO, 0.6]]
	var n := 0
	for seg in plan:
		var t := 0.0
		while t < seg[1]:
			player.set_move_input((seg[0] as Vector2).normalized() if seg[0] != Vector2.ZERO else Vector2.ZERO)
			await process_frame
			t += STEP
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png(out + "/f_%03d.png" % n)
			n += 1
	print("[face] frames %d" % n)
	quit()
