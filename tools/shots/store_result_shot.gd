extends SceneTree
## 스토어 "한 판 6~7분" 장: 우두머리를 불러 쓰러뜨리되 판 시각을 6분 반으로 맞춰 결과 화면(걸린 시간이 6:32)을 찍는다.
## 판을 실제로 6분 뛰지 않고 시각만 맞춘다 (출시 직전 최신 화면으로 다시 찍을 때 쓴다).
## godot --path . --resolution 1080x1920 -s res://tools/shots/store_result_shot.gd -- <출력 폴더> [무대 id] [영웅 id] [시각 초] [처치 수] [경지]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	var hero := StringName(a[2] if a.size() > 2 else "yi_sun_sin")
	var seconds := float(a[3]) if a.size() > 3 else 392.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, stage, hero)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	spawner.active = true
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	player.grant_invulnerability(9999.0)
	await _wait(2.0)
	var boss := spawner.spawn_boss()
	await _wait(3.0)
	var sc := main.get("seal_choice") as SealChoice
	for i in 10:
		if sc == null or not sc.is_open():
			break
		sc.pick(0)
		await _wait(0.3)
	main.state.elapsed = seconds
	main.state.kills = int(a[4]) if a.size() > 4 else 286  # 6~7분 판에 맞는 처치 수와 경지 (꾸민 값: 다시 찍을 때 실제 판 값으로 맞춘다)
	if main.get("progress"):
		main.progress.level = int(a[5]) if a.size() > 5 else 18
	boss.health.kill()
	for s in [3.0, 5.0, 7.0, 9.0]:  # 결과 화면은 마무리 연출 뒤에 뜬다
		await _wait(2.0 if s > 3.0 else 3.0)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png(out.path_join("result_%d.png" % int(s)))
	quit()


func _wait(s: float) -> void:
	await create_timer(s, true, false, true).timeout
