extends SceneTree
## 만주 아군 기병 돌격 (33) — 구운 시트로 그린 무리(CavalryHerd)를 진짜 만주 전장 바닥 위에서, 영웅·부르기 단추와 함께 찍는다.
## 왼쪽 → 오른쪽으로 쐐기가 지나가며 앞머리가 닿는 졸병이 쓰러진다 (모습만 확인용: 판정은 나중에 SetPieceSweep으로).
## godot --path . --resolution 360x640 --fixed-fps 60 -s res://tools/shots/ally_cavalry_baked.gd -- <out 폴더> [초=7] [기병 수 줄=1,2,3,3,4]
## 프레임은 {out}/f_NNN.png (30프레임/초) + times.txt (capture.yml gif_dir 용).

const DATA := "res://data/vfx/ally/cavalry/manchuria_herd.tres"
const FOE := "res://data/enemies/chaser.tres"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var secs := float(a[1]) if a.size() > 1 else 7.0
	DirAccess.make_dir_recursive_absolute(out)
	Engine.max_physics_steps_per_frame = 1
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	for i in 60:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.process_mode = Node.PROCESS_MODE_DISABLED
	for n in main.find_children("*", "Node2D", true, false):
		if n is BattleEvent or n is LaneStrike:
			n.set_physics_process(false)
			n.visible = false
	var foe := load(FOE) as EnemyData
	var view := (main.find_children("*", "StageHazards", true, false)[0] as StageHazards).view_rect()
	var foes: Array[Enemy] = []
	for k in 16:
		var p := Vector2(view.position.x + view.size.x * (0.25 + 0.7 * fmod(k * 0.381, 1.0)), view.position.y + view.size.y * (0.3 + 0.38 * fmod(k * 0.618, 1.0)))
		var e := sp.spawn_at(foe, p)
		if e:
			e.set_physics_process(false)
			foes.append(e)
	for i in 30:
		await process_frame
	var herd := CavalryHerd.new()
	var data := load(DATA) as CavalryHerdData
	var y := view.position.y + view.size.y * 0.52
	var from_x := view.position.x - 360.0
	var to_x := view.end.x + 200.0
	var run_time := CavalryHerd.time_for(data, to_x - from_x)
	herd.setup(data, y, from_x, to_x, run_time)
	main.get_node("Arena").add_child(herd)
	print("[cav] view %s run_time %.2f" % [view, run_time])
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t := 0.0
	var k := 0
	while t < minf(secs, run_time):
		await process_frame
		t += 1.0 / 60.0
		herd.tick(t)
		for e in foes:
			if is_instance_valid(e) and e.health.is_alive() and e.global_position.x < herd.front_x(t) - 20.0 and absf(e.global_position.y - y) < 260.0:
				e.health.damage(e.health.current)
		await RenderingServer.frame_post_draw
		k += 1
		if k % 2 == 0:
			var img := root.get_texture().get_image()
			shots.append(img)
			lines.append("%d" % int(t * 1000.0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()
