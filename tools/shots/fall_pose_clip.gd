extends SceneTree
## 넘어짐 동작("down")이 없는 졸병이 넘어지는 모습: 넷을 영웅 둘레에 세우고 아군 포격과 같은 넘어짐(SetPieceReact.knock) → 북이 끊긴 주저앉음(sit).
## godot --path . --resolution 720x1680 --fixed-fps 60 -s res://tools/shots/fall_pose_clip.gd -- <out> <영웅> <무대> <적 id> ...
## 줄 [fall] 장면·넘어진 그림 번호·적·화면 자리. 전후 비교는 같은 도구를 두 판에서.

const AT: Array[Vector2] = [Vector2(-170, -230), Vector2(170, -230), Vector2(-170, 210), Vector2(170, 210)]

var _i := 0
var _dir := ""
var _times := PackedStringArray()


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0].path_join("clip")
	DirAccess.make_dir_recursive_absolute(_dir)
	Engine.max_physics_steps_per_frame = 1
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(7)
	VfxRng.seed_for_test(7)
	var main: Node = await ShotStage.open(self, StringName(a[2]), StringName(a[1]))
	current_scene = main
	for i in 300:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = false
	var ids := a.slice(3)
	for scene in ["knock", "sit"]:
		for c in sp.get_children():
			if c is Enemy:
				c.free()
		var list: Array[Enemy] = []
		for i in 4:
			var d := (load("res://data/enemies/%s.tres" % ids[i % ids.size()]) as EnemyData).duplicate() as EnemyData
			d.move_speed = 0.0
			var e := sp.spawn_at(d, p.global_position + AT[i])
			e.health.max = 99999
			e.health.current = 99999
			e.attack._cooldown = 99.0
			list.append(e)
		for i in 50:
			await process_frame
		for f in 110:
			p.health.current = p.health.max
			if f == 10:
				for e in list:
					if scene == "knock":
						SetPieceReact.knock(e, 1.0, p.global_position, 60.0)
					else:
						e.reaction.sit_down(TroopFlinch.data().sit_time, TroopFlinch.data().sit_depth)
					var at := e.get_global_transform_with_canvas().origin
					print("[fall] %s frame %d %s %d %d down %s" % [scene, _i, e.data.id, at.x, at.y, e.reaction.is_down()])
			await RenderingServer.frame_post_draw
			if f % 2 == 0:
				root.get_texture().get_image().save_png(_dir.path_join("f_%03d.png" % _i))
				_times.append("%d %d" % [_i * 33, _i])
				_i += 1
	var fl := FileAccess.open(_dir.path_join("times.txt"), FileAccess.WRITE)
	fl.store_string("\n".join(_times))
	fl.close()
	quit()
