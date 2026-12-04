extends SceneTree
## 우두머리 광폭 캡처 (BossFrenzy, 사용자 시험판 8): 우두머리 체력을 문턱 바로 위로 두고 한 대 쳐서 광폭을 켠 뒤
## 영웅(무적, 제자리)을 치는 4초를 찍는다. off면 같은 판을 광폭 없이 (전 그림). 프레임 f_000.png…와 times.txt.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_frenzy_gif.gd -- <out 폴더> [무대 id] [on|off] [간격 px]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "hansan_1592"), &"yi_sun_sin")
	var on := not (a.size() > 2 and a[2] == "off")
	var gap := float(a[3]) if a.size() > 3 else 260.0
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	if not on:
		sp.boss_data = SimBuild.with_frenzy(sp.boss_data, "none")
	var e := sp.spawn_boss()
	var home := Vector2(0, -gap * 0.5)
	e.global_position = home
	player.global_position = Vector2(0, gap * 0.5)
	for i in 200:  # 이름 띠가 지나갈 때까지
		await process_frame
		if e.attack:
			e.attack.hold_left = 9.0
		e.global_position = home
		player.global_position = Vector2(0, gap * 0.5)
	var f := BossFrenzy.data_of(e)
	var at := f.hp_frac if f else 0.25
	for c in sp.breather.get_connections():  # 단계 문턱을 한꺼번에 넘을 때 강화 고르기 화면이 뜨지 않게 (캡처만)
		sp.breather.disconnect(c["callable"])
	e.health.current = int(e.health.max * 0.34)
	e.health.damage(int(e.health.max * 0.02))  # 마지막 단계로 (부하·외침)
	var t1 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t1 < 2500:  # 단계 바뀜 연출이 끝날 때까지
		await process_frame
		e.global_position = home
		player.global_position = Vector2(0, gap * 0.5)
	e.health.current = int(e.health.max * (at + 0.02))
	e.health.damage(int(e.health.max * 0.03))  # 문턱 아래로: 광폭 (off면 아무 일 없음)
	if e.attack:
		e.attack.hold_left = 0.0
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	if OS.get_environment("HH_GIF_FULL") == "1":  # 광고용: 화면 전체, 느리게(0.25배) 찍고 칸마다 게임 시각
		await _full(out, e, player, gap)
		return
	while Time.get_ticks_msec() - t0 < 4500:
		await RenderingServer.frame_post_draw
		player.global_position = Vector2(0, gap * 0.5)  # 영웅은 제자리 (맞아도 무적)
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		var st: int = e.attack.state if is_instance_valid(e) and e.attack else -1
		lines.append("%d %d" % [Time.get_ticks_msec() - t0, st])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[frenzy-gif] %s frames %d frenzy %s" % ["on" if on else "off", shots.size(), str(BossFrenzy.on(e)) if is_instance_valid(e) else "-"])
	quit()


## 광고용 (HH_GIF_FULL=1): 720x1280 그대로, 시간 HH_GIF_SCALE배(0.25)로 HH_GIF_SECS(4.5) 게임 초를 칸마다 바로 저장. times.txt = 게임 시각 ms.
func _full(out: String, e: Enemy, player: Player, gap: float) -> void:
	var scale := float(OS.get_environment("HH_GIF_SCALE")) if OS.get_environment("HH_GIF_SCALE") != "" else 0.25
	var secs := float(OS.get_environment("HH_GIF_SECS")) if OS.get_environment("HH_GIF_SECS") != "" else 4.5
	GameTime.set_base(scale)  # 멈춤이 끝나며 time_scale을 base로 되돌린다
	Engine.time_scale = scale
	var lines := PackedStringArray()
	var t := 0.0
	var i := 0
	while t < secs:
		await RenderingServer.frame_post_draw
		player.global_position = Vector2(0, gap * 0.5)
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, i])
		lines.append("%d" % roundi(t * 1000.0))
		i += 1
		await process_frame
		t += root.get_process_delta_time()
	GameTime.set_base(1.0)
	Engine.time_scale = 1.0
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines) + "\n")
	fl.close()
	print("[frenzy-gif] full frames %d frenzy %s" % [i, str(BossFrenzy.on(e)) if is_instance_valid(e) else "-"])
	quit()
