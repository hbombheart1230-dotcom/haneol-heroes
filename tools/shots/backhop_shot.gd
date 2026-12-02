extends SceneTree
## 뒤로 빠지기 촬영 (내닫는 동안 5배 느리게): 적 하나를 영웅 오른쪽에 세우고, 영웅이 적 반대쪽(왼쪽)으로 세 번 내닫는다 (뒤로 빠지기).
## godot --path <wt> --resolution 720x1280 --fixed-fps 15 -s <이 파일> -- <출력 폴더> <영웅> <무대>

const STEP := 1.0 / 15.0
var _n := 0
var _out := ""


func _initialize() -> void:
	_run()


func _snap() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(_out + "/f_%03d.png" % _n)
	_n += 1


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_out = args[0]
	DirAccess.make_dir_recursive_absolute(_out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(args[2]), StringName(args[1]))
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var en := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres") as EnemyData, player.global_position + Vector2(140, 0))
	if en:
		en.set_physics_process(false)
		en.health.max = 99999
		en.health.current = 99999
	for i in 8:
		await _snap()
	for k in 3:
		Engine.time_scale = 0.2  # 5배 느리게 (클라우드는 칸이 드물어 0.12초 내닫기가 칸 사이로 빠진다)
		player.request_dash(Vector2.LEFT if k != 1 else Vector2(-1, 0.4).normalized())
		for i in 14:
			player.set_move_input(Vector2.ZERO)
			await _snap()
		Engine.time_scale = 1.0
		if en:  # 적을 다시 오른쪽 가까이
			en.global_position = player.global_position + Vector2(140, 0)
	for i in 5:
		await _snap()
	print("[backhop] frames %d" % _n)
	quit()
