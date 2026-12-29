extends SceneTree
## 졸병 공격 몸짓 견줌 (12-28): 진짜 무대에 같은 졸병을 영웅 둘레 여덟 방향에 세우고 차례로 치게 해 화면 가운데를 60틀로 찍는다. 전·후 가지에서 같은 인자.
## capture.yml: script=res://tools/shots/grunt_swing_shot.gd args="{OUT} <적 id> <무대> <영웅> [치는 간격 틀] [거리 px] [walk]" fixed_fps=60 resolution=540x960
## 결과: <OUT>/clip/f_000.png + times.txt, <OUT>/truth/swing.csv (칸, 적 번호, 상태, 그림 칸, 화면 자리) · draws.csv

const SIZE := 480
const FRAMES := 150
const LIMIT_MSEC := 480000  # 도구가 멎으면 이때 끝낸다


func _initialize() -> void:
	_run()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > LIMIT_MSEC:
		print("[swing] 시간 넘김")
		return true
	return false


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_swing_%d.cfg" % OS.get_process_id()
	var main: Node = await ShotStage.open(self, StringName(a[2]), StringName(a[3]))
	var gap := int(a[4]) if a.size() > 4 else 12
	var far := float(a[5]) if a.size() > 5 else 105.0
	var walk := a.size() > 6 and a[6] == "walk"  # 멀리서 걸어와 제 때에 치고 다시 걷는 것 (걷기 ↔ 공격 이어짐)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.set_physics_process(false)
	for n in ["AutoAttack", "SkillCaster"]:  # 영웅이 졸병을 먼저 치지 않게
		var c := player.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var ids := a[1].split(".")  # "가.나": 여덟 자리에 번갈아
	var foes: Array[Enemy] = []
	for i in 8:
		var d := load("res://data/enemies/%s.tres" % ids[i % ids.size()]) as EnemyData
		var e := sp.spawn_at(d, player.global_position + Vector2.from_angle(i * TAU / 8.0) * far)
		if not walk:
			e.move_speed = 0.0
		e.health.max = 999999
		e.health.current = 999999
		if not walk:
			e.attack.hold(9999.0)
		foes.append(e)
	for k in 600:
		await process_frame
		if k > 40 and not TellUnderUi.banner_holding() and not SetPieceHush.holding():  # 물결 띠 동안은 예고가 안 뜬다
			break
	DirAccess.make_dir_recursive_absolute(a[0] + "/clip")
	DirAccess.make_dir_recursive_absolute(a[0] + "/truth")
	var rows := PackedStringArray(["frame,foe,state,cell,x,y"])
	var draws := PackedStringArray(["frame,draws"])
	var times := PackedStringArray()
	for n in FRAMES:
		if not walk and n % gap == 0 and n / gap < 8:
			var e := foes[(n / gap) * 3 % 8]  # 맞은편을 오가며
			e.attack.state = EnemyAttack.State.READY
			e.attack.hold_left = 0.0
			if not EnemyAttackPhase.begin(e.attack, e.global_position, player):
				print("[swing] 시작 못함 ", n)
		await process_frame
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		var c := Vector2i(player.get_global_transform_with_canvas().origin * Vector2(img.get_size()) / root.get_visible_rect().size)
		c = c.clamp(Vector2i(SIZE, SIZE) / 2, img.get_size() - Vector2i(SIZE, SIZE) / 2)
		img.get_region(Rect2i(c - Vector2i(SIZE, SIZE) / 2, Vector2i(SIZE, SIZE))).save_png("%s/clip/f_%03d.png" % [a[0], n])
		times.append(str(roundi(n * 1000.0 / 60.0)))
		draws.append("%d,%d" % [n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		for i in foes.size():
			var e := foes[i]
			if is_instance_valid(e) and e.attack:
				rows.append("%d,%d,%d,%d,%d,%d" % [n, i, e.attack.state, e.sprite.frame if e.sprite else -1, e.global_position.x, e.global_position.y])
	for p: Array in [["clip/times.txt", times], ["truth/swing.csv", rows], ["truth/draws.csv", draws]]:
		var f := FileAccess.open(a[0] + "/" + p[0], FileAccess.WRITE)
		f.store_string("\n".join(p[1]) + "\n")
		f.close()
	quit()
