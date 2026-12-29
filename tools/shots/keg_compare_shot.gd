extends SceneTree
## 화약통 (12-29, 사용자 "대마도 화약통 아직도 입체감이 없어"): 진짜 대마도 판에서 영웅·왜구 곁에 통 넷을 놓고
## 쉴 때(rest)와 둘이 붙었을 때(lit_0~2, 심지가 타는 차례)를 찍는다. 전/후는 같은 스크립트를 두 판(커밋)에서 돌려 견준다.
## 그리기 호출은 판 전체와 화약통 몫(통을 감춘 판과의 차)을 적는다.
## godot --path . --resolution 756x840 -s res://tools/shots/keg_compare_shot.gd -- <출력 폴더> [영웅 id]

const STAGE := preload("res://data/stages/tsushima_1419.tres")
const WAKO := preload("res://data/enemies/tsushima_wako_a.tres")
const KEGS: Array[Vector2] = [Vector2(95, 20), Vector2(-120, -170), Vector2(210, -210), Vector2(-210, 150)]
const FOES: Array[Vector2] = [Vector2(-50, -160), Vector2(170, 60), Vector2(-290, 130)]


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	DirAccess.make_dir_recursive_absolute(out)
	ShotStage.skip_menus(&"tsushima_1419", StringName(args[1]) if args.size() > 1 else &"yi_sun_sin")
	var main: Node = load("res://scenes/main.tscn").instantiate()
	if "stages" in main and not main.stages.has(STAGE):
		main.stages.append(STAGE)
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var p := main.get_node("Player") as Player
	var at := p.global_position + Vector2(0, -260)
	ShotStage.move_hero(main, at)
	for i in 30:
		await physics_frame
	var kegs := _kegs(main)
	if kegs == null:
		push_error("[keg] 화약통 노드 없음")
		quit(1)
		return
	kegs.set_physics_process(false)
	kegs.plan = KegPlan.new()
	for q in KEGS:
		kegs.plan.add(at + q)
	for q in FOES:
		var e := sp.spawn_at(WAKO, at + q)
		if e:
			e.set_physics_process(false)
	for i in 300:  # 첫 물결 알림이 걷힌 뒤
		await process_frame
	await _shot(kegs, out, "rest")
	for k in 3:
		for i in [0, 1]:
			kegs.plan.fuse[i] = kegs.data.fuse_time * (0.85 - 0.3 * k)
		await _shot(kegs, out, "lit_%d" % k)
	quit()


func _shot(kegs: PowderKegs, out: String, title: String) -> void:
	var calls: Array[int] = []
	for v in [false, true]:
		kegs.visible = v
		var seen: Array[int] = []
		for i in 24:  # 물결·풀 흔들림으로 조금씩 달라 가운데 값을 쓴다
			kegs.queue_redraw()
			kegs.rim.queue_redraw()
			await process_frame
			seen.append(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
		seen.sort()
		calls.append(seen[12])
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join("%s.png" % title))
	print("[keg] %s 그리기 호출: 판 전체 %d · 화약통 몫 %d" % [title, calls[1], calls[1] - calls[0]])


func _kegs(main: Node) -> PowderKegs:
	for n in main.find_children("*", "Node2D", true, false):
		if n is PowderKegs:
			return n
	return null
