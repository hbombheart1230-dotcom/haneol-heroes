extends SceneTree
## 적 사기 5초 영상 (메인 12-25): 한산에서 졸병 둘레에 서 있는 적을 둔다.
##   flinch = 정예 한 명 둘레 졸병 8 → 2초에 정예가 쓰러지면 둘레 졸병이 한꺼번에 움찔 (① 끊김이 보임)
##   beat   = 북잡이 하나 둘레 졸병 8 → 몸짓 → 함께 몸을 낮춤 → 1.5초 몰려옴 → 쉼 (② 박자)
## godot --path . --resolution 720x1280 -s res://tools/shots/foe_morale_clip.gd -- <out 폴더> <flinch|beat> [초=5]
## 프레임 f_000.png… + times.txt (capture.yml gif_dir).


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var mode: String = a[1] if a.size() > 1 else "flinch"
	var secs := float(a[2]) if a.size() > 2 else 5.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(11)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var home := player.global_position
	for c in sp.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	var center := home + Vector2(0, -330)
	var boss_data: EnemyData = load("res://data/enemies/waegun_captain.tres" if mode == "flinch" else "res://data/enemies/waegun_drummer.tres")
	var soldier: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	var lead := sp.spawn_at(boss_data, center)
	var crowd: Array[Enemy] = []
	for i in 8:
		var ang := TAU * i / 8.0
		crowd.append(sp.spawn_at(soldier, center + Vector2.from_angle(ang) * (150.0 + 20.0 * (i % 2))))
	player.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅의 자동 공격이 버퍼를 치지 않게
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var k := 0
	var fired := false
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await RenderingServer.frame_post_draw
		var ms := Time.get_ticks_msec() - t0
		if mode == "flinch" and not fired and ms >= 2000 and is_instance_valid(lead):
			fired = true
			lead.health.kill()
		k += 1
		if k % 2 == 0:
			var img := root.get_texture().get_image()
			img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
			shots.append(img)
			var rush := 0
			for c in crowd:
				if is_instance_valid(c) and c.speed_scale() > 1.0:
					rush += 1
			var lv := is_instance_valid(lead)
			lines.append("%d ms rush %d beat %s stun %s frz %s stg %s hp %d" % [ms, rush, BeatBuff.busy(lead) if lv else false,
				lead.is_stunned() if lv else false, lead.is_frozen() if lv else false,
				lead.reaction.is_staggered() if lv and lead.reaction else false, lead.health.current if lv else 0])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()
