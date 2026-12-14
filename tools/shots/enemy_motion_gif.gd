extends SceneTree
## 적 생기 전/후 gif (12-09, 사용자 "기마병은 회전목마"): 실제 main 장면 세로 화면에서
##   riders = 만주에서 거란 기마 3 (기마 에워싸기처럼 영웅 둘레 반원) — 전: 쫓다 고리 둘레 돌며 내려치기, 후: 돌진 지나가기.
##   group  = 한산에서 왜군 졸병 10이 한쪽에서 함께 몰려옴 — 전: 같은 박자·8방향 휙, 후: 걸음 맞춤·몸 돌림 무게·박자 흩기·작은 내딛기.
## godot --path . --resolution 720x1280 -s res://tools/shots/enemy_motion_gif.gd -- <old|new> <riders|group> <출력 폴더> [초=6]
## 출력: <폴더>/f_000.png… (360×640으로 줄임) + times.txt + 콘솔 "EMOTION ... draws avg/max".

const RIDER := "res://data/enemies/manchuria_ring_rider.tres"
const GRUNT := "res://data/enemies/waegun_soldier.tres"
const LEADER := "res://data/enemies/waegun_elite.tres"
const OUT_SIZE := Vector2i(360, 640)

var _strikes := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var old: bool = args[0] == "old"
	var mode: String = args[1]
	var out: String = args[2]
	var seconds := float(args[3]) if args.size() > 3 else 6.0
	DirAccess.make_dir_recursive_absolute(out)
	if old:
		EnemyMotionData.get_default().enabled = false
		BossMotionData.get_default().grunt_mult = 0.0
		BossMotionData.get_default().elite_mult = 0.0
		var ai: EnemyAIData = Enemy.AI
		ai.flank_level = 1  # 19.0: 둘러싸기는 어려움부터
	var stage := &"manchuria_395"  # 맨 모래 바닥 (무리 걸음·기마가 잘 보이게)
	var main: Node = await ShotStage.open(self, stage, &"yi_sun_sin")
	await _wait(5.0)
	var player := main.get_node("Player") as Player
	var spot := ShotStage.brazier_spot(main)
	ShotStage.move_hero(main, spot)
	player.health.max = 99999
	player.health.current = 99999
	var aa := player.get_node_or_null("AutoAttack")
	if aa:  # 영웅이 치면 적이 휘청여 움직임이 끊긴다: 움직임만 보이게
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var foes: Array[Enemy] = []
	if mode == "riders":
		var d := _rider(old)
		for i in 3:  # 기마 에워싸기: 영웅 앞 반원 230px 간격
			var a := PI + PI * float(i) / 2.0
			foes.append(spawner.spawn_at(d, spot + Vector2.RIGHT.rotated(a) * 300.0))
	else:
		var d := load(GRUNT) as EnemyData
		for i in 6:  # 왼쪽 멀리서 한 무리가 옆으로 걸어 온다 (닿기 전까지만 찍음: 옆모습이라 걸음 박자가 잘 보임)
			foes.append(spawner.spawn_at(d, spot + Vector2(-560.0 - float(i % 2) * 90.0, -170.0 + float(i / 2) * 150.0)))
		foes.append(spawner.spawn_at(load(LEADER) as EnemyData, spot + Vector2(-800.0, -20.0)))  # 무리 우두머리 (정예): 뒤에서 엇박
	for e in foes:
		e.health.max = 999999
		e.health.current = 999999
		if mode == "group" and e.attack:
			e.attack.hold(99.0)  # 걷기만
	var prev := {}
	var lines: PackedStringArray = []
	var shots: Array[Image] = []
	var draws: Array[int] = []
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		var t := float(Time.get_ticks_msec() - t0) / 1000.0
		if mode == "group":  # 걷기 박자만 보이게: 무리는 치지 않고 따라 걷기만
			for e in foes:
				if is_instance_valid(e) and e.attack:
					e.attack.hold(0.1)
		var flag := ""
		for e in foes:
			if not is_instance_valid(e) or e.attack == null:
				continue
			var now: int = e.attack.state
			if prev.get(e, 0) == EnemyAttack.State.WINDUP and now == EnemyAttack.State.RECOVER:
				_strikes += 1
				flag += "s"
			prev[e] = now
		await RenderingServer.frame_post_draw
		draws.append(int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		var img := root.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		if mode == "group":  # 가까이: 무리 가운데를 원래 크기로 잘라 (2배 확대처럼)
			var mid := Vector2.ZERO
			var n := 0
			for e in foes:
				if is_instance_valid(e):
					mid += e.global_position
					n += 1
			var at := main.get_viewport().get_canvas_transform() * (mid / maxf(n, 1)) if n > 0 else Vector2(img.get_size() / 2)
			var crop := Vector2i(600, 1066)  # 1.2배
			var c := (Vector2i(at) - crop / 2).clamp(Vector2i.ZERO, img.get_size() - crop)
			img = img.get_region(Rect2i(c, crop))
			img.resize(OUT_SIZE.x, OUT_SIZE.y, Image.INTERPOLATE_BILINEAR)
		else:
			img.resize(OUT_SIZE.x, OUT_SIZE.y, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d %s" % [Time.get_ticks_msec() - t0, flag])
		await process_frame
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var sum := 0
	var mx := 0
	for v in draws:
		sum += v
		mx = maxi(mx, v)
	print("EMOTION %s %s strikes=%d hero_dmg=%d frames=%d draws avg=%.1f max=%d" % [args[0], mode, _strikes,
		99999 - player.health.current, shots.size(), float(sum) / maxf(draws.size(), 1), mx])
	quit()


## 전: 19.0 그대로 (고리 둘레 돌기 + 내려치기). 후: 데이터 그대로 (돌진 지나가기).
func _rider(old: bool) -> EnemyData:
	var d := load(RIDER) as EnemyData
	if not old:
		return d
	d = d.duplicate()
	d.behaviour = null
	var a := EnemyAttackData.new()
	a.trigger_range = 170.0
	a.windup = 0.6
	a.radius = 80.0
	a.damage = 15
	a.cooldown = 1.8
	a.recovery = 0.3
	d.attack = a
	return d


func _wait(sec: float) -> void:
	var end := Time.get_ticks_msec() + int(sec * 1000.0)
	while Time.get_ticks_msec() < end:
		await process_frame
