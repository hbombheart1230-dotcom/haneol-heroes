extends SceneTree
## 대장이 쓰러지는 순간·기꺾 찍기 (12-24): 진짜 판에서 대장을 세우고 마지막 타 (death) 또는 그로기 (groggy). 시각은 틀 수로 (GameTime.film_ms).
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/boss_fall_movie.gd -- <출력>/turn <전장 id> <영웅 id> <death|groggy>
## f_000.png + times.txt (셋째 칸 = 그리기 수). FALL-HIT = 친 틀.

const BEFORE := 30
const AFTER := {"death": 270, "groggy": 130}

var _folder := ""
var _n := 0
var _times: FileAccess
var _ms := 1000


func _initialize() -> void:
	process_frame.connect(func() -> void:
		_ms += 17
		if "film_ms" in GameTime:
			GameTime.film_ms = _ms)
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_folder = a[0]
	DirAccess.make_dir_recursive_absolute(_folder)
	_times = FileAccess.open(_folder + "/times.txt", FileAccess.WRITE)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_fall.cfg"
	seed(7)
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 90:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	for x in sp.get_children():
		if x is Enemy:
			x.free()
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for i in 260:
		p.health.current = p.health.max
		await process_frame
	for x in sp.get_children():
		if x is Enemy and x != e:
			x.free()
	e.global_position = p.global_position + Vector2(70, -120)
	for i in 20:
		p.health.current = p.health.max
		await process_frame
	for i in BEFORE:
		await _shot()
	print("FALL-HIT %d" % _n)
	if a[3] == "groggy":
		BossPilsalDodge.open_groggy(e)
	else:
		e.health.damage(e.health.max * 10)
	for i in int(AFTER[a[3]]):
		p.health.current = p.health.max
		await _shot()
	_times.close()
	print("FALL %s %s %s %d" % [a[1], a[2], a[3], _n])
	quit()


func _shot() -> void:
	await process_frame
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png("%s/f_%03d.png" % [_folder, _n])
	_times.store_line("%d f %d" % [roundi(_n * 1000.0 / 60.0), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	_n += 1
