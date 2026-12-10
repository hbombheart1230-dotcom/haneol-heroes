extends SceneTree
## 우두머리가 풀벌레를 쳐 없앰 캡처 (CritterSwat, 사용자 시험판 9 "대장이 나비를 죽여 줘"): 사임당(무적, 제자리)이 우두머리 옆에서
## 풀벌레를 계속 부르고(마릿수 패를 모은 판처럼 한 번에 여섯), 우두머리가 치는 5초를 찍는다. off면 boss_swat_max 0 (전 그림). 프레임 f_000.png…와 times.txt.
## godot --path . --resolution 720x1280 -s res://tools/shots/critter_swat_gif.gd -- <out 폴더> [무대 id] [on|off]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "hansan_1592"), &"shin_saimdang")
	var on := not (a.size() > 2 and a[2] == "off")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var caster := player.get_node_or_null("SkillCaster") as SkillCaster
	player.grant_invulnerability(9999.0)
	if caster and caster.kit:  # 패를 많이 모은 판처럼 떼 (마릿수 2장·화접도 정도): 차이가 보이게
		caster.kit = caster.kit.duplicate() as SkillKit
		var tap := (caster.kit.tap as CritterSkill).duplicate() as CritterSkill
		tap.count = 4
		tap.extra_butterflies = 2
		tap.max_alive = 0
		if not on:
			tap.boss_swat_max = 0
		caster.kit.tap = tap
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(0, -110)
	var stand := Vector2(0, 110)
	e.global_position = home
	player.global_position = stand
	for i in 200:  # 이름 띠가 지나갈 때까지
		await process_frame
		if e.attack:
			e.attack.hold_left = 9.0
		e.global_position = home
		player.global_position = stand
	if e.attack:
		e.attack.hold_left = 0.0
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var last_cast := -1000
	CritterSwat.total = 0
	while Time.get_ticks_msec() - t0 < 5000:
		await RenderingServer.frame_post_draw
		player.global_position = stand
		var now := Time.get_ticks_msec() - t0
		if caster and now - last_cast > 700:  # 풀벌레를 계속 부른다 (1번)
			caster.cast(SkillCaster.Slot.TAP)
			last_cast = now
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d %d" % [now, get_nodes_in_group(CritterSkill.GROUP).size()])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[critter-swat-gif] %s frames %d swatted %d" % ["on" if on else "off", shots.size(), CritterSwat.total])
	quit()
