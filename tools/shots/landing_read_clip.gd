extends SceneTree
## 내린 자리 이어 노리기 (LandingRead) 영상: 진짜 명량 어려움, 중장 셋. 하나의 공격을 내닫기로 피한 뒤
##   hit: 내린 자리에 서서 친다 → 이어 노린 공격에 맞는다 · read: 노려보는 것을 보고 옆으로 한 걸음, 빈틈에 붙어 되받아친다.
## 두 틀마다 f_NNN.png + times.txt (fixed_fps=60 → 초당 30장).
## godot --path . --rendering-driver opengl3 --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/landing_read_clip.gd -- <출력 폴더> <hit|read>

const FOES := ["myeong_inferno", "myeong_shadow", "my_vice_admiral"]
const SPOTS := [Vector2(-10, -170), Vector2(240, 130), Vector2(-190, -210)]  # 둘째는 내닫는 쪽 옆 (둘러싸인 판)


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "user://"
	var kind := args[1] if args.size() > 1 else "hit"
	var film := dir.path_join("film")
	DirAccess.make_dir_recursive_absolute(film)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(5)
	var main: Node = await ShotStage.open(self, &"myeongnyang_1597", &"yi_sun_sin")
	for i in 90:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	sp.active = false
	FoePairs.sim_off = true  # 이 영상은 이어 노리기만
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
	await process_frame
	var foes: Array[Enemy] = []
	for i in FOES.size():
		var e := sp.spawn_elite(p.global_position + SPOTS[i], load("res://data/enemies/%s.tres" % FOES[i]) as EnemyData)
		e.difficulty_mode = 1
		e.attack.tell_level = 1
		foes.append(e)
	var reads := LandingRead.attach(sp)
	for i in 330:  # 등장 띠가 걷힐 때까지
		await process_frame
		_keep(main, p)
		for e in foes:
			e.attack.hold(0.05)
	for i in foes.size():
		foes[i].global_position = p.global_position + SPOTS[i]
	var first := foes[0]
	first.attack.data = first.attack.patterns[0]
	first.attack.hold_left = 0.0
	first.attack._cooldown = 0.0
	var ok := first.attack.begin_windup(first.global_position, p)
	EnemyActions.on_windup(first)
	print("[land-clip] %s first %s %s" % [kind, ok, BotAttr.att_name(first.attack.data)])
	var t := 0.0
	var step_t := 0.0
	var was := -1
	var dashed := false
	var tail := -1.0
	var n := 0
	var f := 0
	var times: PackedStringArray = []
	while t < 9.0 and (tail < 0.0 or t < tail):
		await process_frame
		_keep(main, p)
		t += 1.0 / 60.0
		step_t += 1.0 / 60.0
		if was <= LandingRead.Step.WATCH:  # 옆 둘은 칠 채비를 하고 기다린다 (제 공격 중이면 못 노린다)
			for e: Enemy in [foes[1], foes[2]]:
				if e.attack.state == EnemyAttack.State.READY:
					e.attack._cooldown = maxf(e.attack._cooldown, 0.1)
		if reads.step != was:
			was = reads.step
			step_t = 0.0
			print("[land-clip] %.2f %s reader %s %s" % [t, LandingRead.Step.keys()[was], reads.reader.data.id if reads.reader else &"-", reads.counts])
			if was == LandingRead.Step.AFTER:
				tail = t + 2.0
		if not dashed and first.attack.state == EnemyAttack.State.WINDUP and first.attack.windup_left() < 0.35:
			dashed = p.request_dash(Vector2(0.25, 1.0).normalized())
			print("[land-clip] %.2f dash %s" % [t, dashed])
		if reads.step == LandingRead.Step.WATCH and f % 6 == 0:
			for e in foes:
				print("[land-clip] %.2f %s at %s ready %s form %s stun %s seen %d fit %s" % [t, e.data.id, (e.global_position - p.global_position).round(), e.attack.state == EnemyAttack.State.READY,
						e.formation != null, e.is_stunned() or e.is_frozen(), FightSense.on_screen(sp, e.global_position), reads.attack_for(e, p.global_position) != null])
		p.set_move_input(_move(kind, reads, p, step_t))
		await RenderingServer.frame_post_draw
		f += 1
		if f % 2 == 0:
			var im := root.get_texture().get_image()
			im.resize(540, 960, Image.INTERPOLATE_BILINEAR)
			im.save_png("%s/f_%03d.png" % [film, n])
			times.append("%d" % roundi(t * 1000.0))
			n += 1
	FileAccess.open(film + "/times.txt", FileAccess.WRITE).store_string("\n".join(times))
	print("[land-clip] end %s %.2fs frames %d %s" % [kind, t, n, reads.counts])
	quit()


## 사람처럼: 예고를 보고 0.3초 뒤 옆으로 걸어 나가고, 빗나가면 노린 적장에게 붙어 되받아친다 (치기는 자동).
func _move(kind: String, reads: LandingRead, p: Player, step_t: float) -> Vector2:
	if kind != "read" or not is_instance_valid(reads.reader):
		return Vector2.ZERO
	var a := reads.reader.attack
	if reads.step == LandingRead.Step.TELL and step_t > 0.3 and a.contains(p.global_position + a.aim_dir.orthogonal() * -12.0):
		return a.aim_dir.orthogonal()
	if reads.step == LandingRead.Step.AFTER and p.global_position.distance_to(reads.reader.global_position) > 80.0:
		return p.global_position.direction_to(reads.reader.global_position)
	return Vector2.ZERO


func _keep(main: Node, p: Player) -> void:
	if main.is_choosing():
		main.seal_choice.pick(0)
	if p.health.current < p.health.max / 2:
		p.health.current = p.health.max
