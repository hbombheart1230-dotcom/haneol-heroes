extends SceneTree
## 화약통 전후 (사용자 12-08 "깨진 통 같고 물약 단지랑 구분이 안 된다"): 진짜 대마도 판(세종, 왜구 셋) 안에서 물약 단지 옆에 화약통 둘
## (하나는 붙어서 심지가 타는 중)을 놓고 두 번 찍어 왼쪽(전)·오른쪽(후)으로 붙인다. 전 = e8972220 그림 (사용자 12-08 "너무 튀잖아"),
## 후 = 작게(70%)·쉴 땐 죽은 금빛·작은 불꽃, 붙으면 밝게.
## godot --path . --resolution 720x1280 -s res://tools/shots/keg_compare_shot.gd -- <출력 폴더>

const STAGE := preload("res://data/stages/tsushima_1419.tres")
const WAKO := preload("res://data/enemies/tsushima_wako_a.tres")


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	ShotStage.skip_menus(&"tsushima_1419", &"sejong")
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
	for i in 20:
		await physics_frame
	var kegs := _kegs(main)
	if kegs == null:
		push_error("[keg-compare] 화약통 노드 없음")
		quit(1)
		return
	kegs.plan = KegPlan.new()
	kegs.plan.add(at + Vector2(150, 130))
	kegs.plan.add(at + Vector2(-60, -230))
	kegs.plan.fuse[1] = kegs.data.fuse_time * 0.5  # 붙어서 반쯤 탄 심지
	kegs.set_physics_process(false)
	var br: BreakableField = main.breakables
	br.jars = PackedVector2Array([at + Vector2(-170, 120)])
	br.respawns = PackedFloat32Array([0.0])
	br._version += 1
	for q in [Vector2(-200, -120), Vector2(230, -60), Vector2(40, 330)]:
		var e := sp.spawn_at(WAKO, at + q)
		if e:
			e.set_physics_process(false)
	# 전 = 바로 앞 그림 (e8972220: 88px·밝은 금빛 띠·큰 불꽃) — 같은 자리에 같은 판으로 겹쳐 두고 번갈아 보인다
	var od := kegs.data.duplicate() as PowderKegData
	od.display_height = 88.0
	od.ring_gold = Color(0.95, 0.74, 0.28, 0.9)
	od.spark_idle = 1.0
	od.spark_idle_alpha = 1.0
	od.smoke_color = Color(0.35, 0.33, 0.31, 0.45)
	var old := PowderKegs.new(od)
	old.z_index = kegs.z_index
	kegs.get_parent().add_child(old)
	old._placed = true
	old.plan = kegs.plan
	old.set_physics_process(false)
	var shots := {}
	for v in [["before", true], ["after", false]]:
		old.visible = v[1]
		old.rim.visible = v[1]
		kegs.visible = not v[1]
		kegs.queue_redraw()
		kegs.rim.queue_redraw()
		old.queue_redraw()
		old.rim.queue_redraw()
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		shots[v[0]] = [root.get_texture().get_image(), int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))]
	var a: Image = shots["before"][0]
	var b: Image = shots["after"][0]
	var both := Image.create(a.get_width() * 2 + 12, a.get_height(), false, a.get_format())
	both.fill(Color(0.08, 0.07, 0.06))
	both.blit_rect(a, Rect2i(Vector2i.ZERO, a.get_size()), Vector2i.ZERO)
	both.blit_rect(b, Rect2i(Vector2i.ZERO, b.get_size()), Vector2i(a.get_width() + 12, 0))
	both.save_png(out.path_join("keg_compare.png"))
	print("[keg-compare] 그리기 호출 판 전체: 전 %d · 후 %d (화약통 둘, 하나 붙음)" % [shots["before"][1], shots["after"][1]])
	quit()


func _kegs(main: Node) -> PowderKegs:
	for n in main.find_children("*", "Node2D", true, false):
		if n is PowderKegs:
			return n
	return null
