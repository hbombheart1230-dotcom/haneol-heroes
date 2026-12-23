extends SceneTree
## 기꺾인 대장이 비틀거리며 오는 장면 (PilsalSlumpIn·SlumpStagger, 메인 12-23): 대장을 영웅에게서 멀리 세워 놓고 기꺾을 걸어 0.05초 간격으로 이어 찍는다.
## 움직임이 미끄러짐이 아니라 비틀거림으로 보이는지, 다 온 뒤 몸 전체가 화면 안인지 본다. 영웅은 무적·제자리.
## godot --path . --fixed-fps 60 --resolution 720x1280 -s res://tools/shots/slump_shot.gd -- <out 폴더> [전장 id] [영웅 id] [dx] [dy]

const SHOTS := 24
const EVERY := 3  # 60장/초에서 0.05초


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "hansan_1592"), StringName(a[2] if a.size() > 2 else "yi_sun_sin"))
	var off := Vector2(float(a[3]) if a.size() > 3 else 250.0, float(a[4]) if a.size() > 4 else -480.0)
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var home := p.global_position
	for i in 200:  # 이름 띠가 지나갈 때까지 붙잡아 둔다
		await process_frame
		if e.attack:
			e.attack.hold_left = 9.0
		p.global_position = home
		e.global_position = home + off
	var from := e.global_position
	BossPilsalAnswer.break_now(e)
	for i in SHOTS:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		img.save_png("%s/f_%02d.png" % [out, i])
		for k in EVERY - 1:
			await process_frame
			p.global_position = home
		p.global_position = home
	print("[slump-shot] %s from %s to %s hero %s groggy %s stagger_seen %s" % [e.data.id, from, e.global_position, home,
		e.has_meta(BossFrame.GROGGY), e.has_meta(PilsalSlumpIn.UNTIL)])
	quit()
