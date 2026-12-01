extends SceneTree
## 근접 잡몹 똑똑하게 전/후 gif (feel/melee-ai): 한산에서 병사 10명이 쫓는 가운데 영웅이 둘레를 돌며 걷는다 (치지 않음, 몹이 어떻게 덤비는지만).
## godot --path . --resolution 720x1280 -s res://tools/shots/melee_ai_gif.gd -- <영웅 id> <출력 폴더> <old|new> [초=7]
## 출력: <폴더>/f_000.png… + times.txt (실제 ms, 표시 w = 예고 시작 s = 타격) + 콘솔 "MELEE starts=.. strikes=.. hits=..".
## old = 세 가지(공격권 돌려주기·앞질러 조준·둘러싸기)를 끈 지금 그대로. new = enemy_ai.tres 값 (보통: ㉮㉯, 어려움 이상 ㉰는 아래에서 켬).

const CROP := Vector2i(420, 420)
const ENEMY := "res://data/enemies/waegun_soldier.tres"

var _starts := 0
var _strikes := 0
var _hits := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[1]
	var smart: bool = args[2] == "new"
	var seconds := float(args[3]) if args.size() > 3 else 7.0
	DirAccess.make_dir_recursive_absolute(out)
	var ai: EnemyAIData = Enemy.AI
	if not smart:
		ai.token_return_level = -1
		ai.lead_aim_level = -1
		ai.flank_level = -1
	else:
		ai.flank_level = 0  # 둘러싸기까지 다 보이게
	var main: Node = await ShotStage.open(self, &"hansan_1592", StringName(args[0]))
	await _wait(6.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	player.health.max = 99999
	player.health.current = 99999
	player.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, _f: int) -> void: _hits += 1)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var foes: Array[Enemy] = []
	for i in 10:
		var a := TAU * float(i) / 10.0
		var e := spawner.spawn_at(load(ENEMY), spot + Vector2.RIGHT.rotated(a) * 380.0)
		e.health.max = 999999
		e.health.current = 999999
		foes.append(e)
	var prev := {}
	var lines: PackedStringArray = []
	var shots: Array[Image] = []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		var t := float(Time.get_ticks_msec() - t0) / 1000.0
		player.set_move_input(Vector2.RIGHT.rotated(t * 1.1))  # 천천히 도는 걸음
		var flag := ""
		for e in foes:
			if not is_instance_valid(e) or e.attack == null:
				continue
			var was: int = prev.get(e, 0)
			var now: int = e.attack.state
			if was == EnemyAttack.State.READY and now == EnemyAttack.State.WINDUP:
				_starts += 1
				flag += "w"
			elif was == EnemyAttack.State.WINDUP and now == EnemyAttack.State.RECOVER:
				_strikes += 1
				flag += "s"
			prev[e] = now
		await RenderingServer.frame_post_draw
		shots.append(_grab())
		lines.append("%d %s" % [Time.get_ticks_msec() - t0, flag])
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("MELEE %s starts=%d strikes=%d hits=%d hero_dmg=%d frames=%d" % [args[2], _starts, _strikes, _hits, 99999 - player.health.current, shots.size()])
	quit()


func _grab() -> Image:
	var img := root.get_texture().get_image()
	var c := (img.get_size() / 2 - CROP / 2 + Vector2i(0, -20)).clamp(Vector2i.ZERO, img.get_size() - CROP)
	var r := img.get_region(Rect2i(c, CROP))
	r.convert(Image.FORMAT_RGBA8)
	return r


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
