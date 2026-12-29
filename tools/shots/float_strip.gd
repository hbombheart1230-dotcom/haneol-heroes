extends SceneTree
## 떠 보임 확인 (12-28): 적들을 한 줄에 하나씩 왼쪽 → 오른쪽으로 곧게 걷게 하고 (치지 않음) 고정 사진기로 두 프레임마다 찍는다.
## 발이 바닥에서 미끄러지는지·그림자가 발에 붙는지 이어진 틀로 본다. 재기는 tools/art/measure_float.py.
## godot --path . --resolution 756x840 --fixed-fps 60 -s res://tools/shots/float_strip.gd -- <출력 폴더> <장수> <적 id> ...
## id 뒤 "-left" = 오른쪽 → 왼쪽 (바로 앞이 같은 적이면 한 줄에서 마주 걷는다). --row=<줄 간격 px>, --old = 그 적들의 디딘 발 보폭을 빼고(전 값) 찍기.

const ROW_PX := 122.0
const LEFT := "-left"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := PackedStringArray()
	var row := ROW_PX
	var old := false
	for x in OS.get_cmdline_user_args():
		if x.begins_with("--row="):
			row = float(x.substr(6))
		elif x == "--old":
			old = true
		else:
			a.append(x)
	var out: String = a[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"
	Engine.max_physics_steps_per_frame = 1
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"yi_sun_sin")
	var player := main.get_node("Player") as Player
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	player.grant_invulnerability(9999.0)
	for i in 300:
		await physics_frame
	player.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
	player.visible = false
	var mid := player.global_position
	var foes: Array[Enemy] = []
	var goals: Array[Node2D] = []
	var y := mid.y - 400.0
	for i in range(2, a.size()):
		var side := -1.0 if a[i].ends_with(LEFT) else 1.0
		var d := load("res://data/enemies/%s.tres" % a[i].trim_suffix(LEFT)) as EnemyData
		if old:
			StrideTable.get_default().contact_stride.erase(d.sprite_sheet.resource_path)
		if i > 2 and a[i] != a[i - 1] + LEFT:
			y += row
		var goal := Node2D.new()
		main.add_child(goal)
		goal.global_position = Vector2(mid.x + 3000.0 * side, y)
		goals.append(goal)
		foes.append(sp.spawn_at(d, Vector2(mid.x - 420.0 * side, y)))
	for f in 50 + int(a[1]) * 2:
		for i in foes.size():
			var e := foes[i]
			if is_instance_valid(e):
				e.target = goals[i]
				if e.attack:
					e.attack.hold(0.5)
		await RenderingServer.frame_post_draw
		if f >= 50 and f % 2 == 0:
			root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, (f - 50) / 2])
			for i in foes.size():
				if is_instance_valid(foes[i]):
					var at := foes[i].get_global_transform_with_canvas().origin
					print("FLOAT %d %s %.1f %.1f cell %d rate %.2f" % [(f - 50) / 2, a[i + 2], at.x, at.y, foes[i].sprite.frame, foes[i].sprite.speed_scale])
	var times := FileAccess.open(out + "/times.txt", FileAccess.WRITE)  # frames_to_gif.py
	for i in int(a[1]):
		times.store_line("%d" % roundi(i * 1000.0 / 30.0))
	times.close()
	quit()
