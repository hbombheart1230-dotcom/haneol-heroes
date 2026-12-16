extends SceneTree
## 적 몸 위 '한지 조각' 찾기 (12-16, 측정만): 노량에서 영웅 곁에 왜군을 세우고 자동 공격으로 잡게 둔 채 2칸마다 찍는다.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/kill_patch_probe.gd -- <out> [stage] [hero] [enemy.tres] [n]
## 결과: <out>/k<nnn>.png (2칸마다, 4초) + KP 줄 (처치·맞음 번쩍 시각).

var _out := ""
var _f := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	var stage := StringName(a[1]) if a.size() > 1 else &"noryang_1598"
	var hero := StringName(a[2]) if a.size() > 2 else &"yi_sun_sin"
	var ed: String = a[3] if a.size() > 3 else "res://data/enemies/noryang_ashigaru.tres"
	var n := int(a[4]) if a.size() > 4 else 4
	DirAccess.make_dir_recursive_absolute(_out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var d := load(ed) as EnemyData
	for k in n:
		var e := sp.spawn_at(d, player.global_position + Vector2(-60 + 40 * k, -90 - 10 * k), Callable(), true)
		e.killed.connect(func(_x): print("KP kill f=%d" % _f))
	for i in 240:
		await RenderingServer.frame_post_draw
		if i % 2 == 0:
			root.get_texture().get_image().save_png("%s/k%03d.png" % [_out, i / 2])
		_f = i
	print("KP done")
	quit()
