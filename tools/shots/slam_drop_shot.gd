extends SceneTree
## 원 내려찍기에 무엇이 떨어지나 (SlamWeightData.falls, 사용자 2026-12-04 개구리 '빨간 낙인'): 실제 판에서 우두머리가
## 한 내려찍기를 예고하는 장면을 예고 진행 k1·k2 두 장 찍는다. 전(낙관)·후(그림자·침 방울·깃대) 비교용.
## godot --path . --resolution 720x1280 -s res://tools/shots/slam_drop_shot.gd -- <출력 폴더> <이름> <무대> <영웅> <우두머리 .tres> <공격 하위 id> [k1] [k2]
## 결과 줄: SLAMDROP <이름>_<k> draws <n> prims <n>


func _initialize() -> void:
	_run()


func _frames(n: int, each: Callable = Callable()) -> void:
	for i in n:
		await process_frame
		if each.is_valid():
			each.call()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var tag: String = a[1]
	var stage := StringName(a[2])
	var hero := StringName(a[3])
	var boss_path: String = a[4]
	var sub_id: String = a[5]
	var ks := [float(a[6]) if a.size() > 6 and a[6] != "gif" else 0.55, float(a[7]) if a.size() > 7 else 0.92]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	await _frames(120)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	sp.boss_data = load(boss_path)
	var e := sp.spawn_boss()
	var atk := _find(e.data, sub_id.replace("+", ",").get_slice(",", 0))
	var home := player.global_position + Vector2(0, -300)
	var hold := func() -> void:
		if is_instance_valid(e):
			e.global_position = home
	hold.call()
	if e.attack:
		e.attack.hold_left = 9.0
	await _frames(60, hold)
	e.set_physics_process(false)  # 우두머리 스스로 다른 공격을 고르지 않게: 이 공격의 예고만 손으로 굴린다
	var step := func() -> void:
		hold.call()
		var r := e.attack.tick(1.0 / 60.0, e.global_position, player)
		if r != EnemyAttack.Result.NONE:
			EnemyActions.on_attack_result(e, r)  # 치는 순간: 추·방울 닿음, 깃발 서기
		e.queue_redraw()
	if a.size() > 6 and a[6] == "gif":  # 프레임 폴더 (f_000.png… + times.txt): sub_id를 + 로 여럿 (capture 입력은 쉼표를 받지 않는다) — 차례로 예고부터 닿은 뒤까지
		var dir := out.path_join(tag)
		DirAccess.make_dir_recursive_absolute(dir)
		var times := PackedStringArray()
		var i := 0
		for id in sub_id.replace("+", ",").split(","):
			var at := _find(e.data, id)
			e.attack.cancel()
			e.attack.hold_left = 0.0
			e.attack.data = at
			print("SLAMDROP windup %s %s" % [id, e.attack.begin_windup(e.global_position, player)])
			EnemyActions.on_windup(e)
			for f in int((at.windup + 1.0) * 10.0):  # 0.1초마다 (그림 검사가 앞 12장만 보니 짧게)
				await RenderingServer.frame_post_draw
				root.get_texture().get_image().save_png(dir.path_join("f_%03d.png" % i))
				times.append("%d 0" % (i * 100))
				i += 1
				await _frames(6, step)
		FileAccess.open(dir.path_join("times.txt"), FileAccess.WRITE).store_string("
".join(times) + "
")
		quit()
		return
	e.attack.cancel()
	e.attack.hold_left = 0.0
	e.attack.data = atk
	var ok := e.attack.begin_windup(e.global_position, player)
	print("SLAMDROP windup %s %s" % [sub_id, ok])
	EnemyActions.on_windup(e)
	var total := atk.windup
	var waited := 0.0
	for k: float in ks:
		var n := int(maxf(total * k - waited, 0.0) * 60.0)
		await _frames(n, step)
		waited += n / 60.0
		await RenderingServer.frame_post_draw
		var name := "%s_%d" % [tag, int(k * 100)]
		root.get_texture().get_image().save_png(out.path_join(name + ".png"))
		print("SLAMDROP %s draws %d prims %d" % [name, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))])
	quit()


## 우두머리 자료(단계·뽑기 포함)에서 하위 자원 id가 sub_id인 공격, 또는 sub_id가 res:// 경로면 그 파일.
func _find(d: EnemyData, sub_id: String) -> EnemyAttackData:
	if sub_id.begins_with("res://"):
		return load(sub_id)
	var lists: Array = [d.patterns]
	for ph in d.phases:
		lists.append((ph as BossPhaseData).patterns)
	for l in lists:
		for x: EnemyAttackData in l:
			var y := x
			while y:
				if y.resource_path.ends_with("::" + sub_id):
					return y
				y = y.follow_up
	push_error("attack not found: " + sub_id)
	return d.patterns[0]
