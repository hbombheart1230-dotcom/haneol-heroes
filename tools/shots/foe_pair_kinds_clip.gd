extends SceneTree
## 협공의 종류마다 짧은 영상 (사용자 12-25): 진짜 전장에 두 적장만 두고 그 협공 하나 — 외침 조금 전부터 끝까지.
##   pincer 요동 (돌격 기병 + 명궁): 영웅이 옆으로 걸어 피한다 (지옥의 셋째는 물러선다) · shield 경복궁 (용사 + 명궁): 영웅이 방패를 돌아가 겨눔을 끊는다
##   rush 4군 (여진 기마 + 후연 기병): 영웅이 옆으로 걸어 두 돌진을 피한다
## 그리기 두 프레임마다 f_NNN.png + times.txt (capture.yml fixed_fps=60 → 초당 30장), 고비마다 key_*.png.
## godot --path . --rendering-driver opengl3 --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/foe_pair_kinds_clip.gd -- <출력 폴더> <pincer|shield|rush|herd> [normal|hard|hell] [졸병 수]

const CASES := {
	"pincer": [&"yodong_402", &"gwanggaeto", "yodong_rider", "yodong_archer", 0],
	"shield": [&"gyeongbokgung_1433", &"sejong", "jurchen_elite", "jurchen_bow_captain", 1],
	"rush": [&"four_garrisons_1443", &"sejong", "fg_rider", "gu_yan_rider", 2],
	"herd": [&"yodong_402", &"gwanggaeto", "yodong_rider", "fg_forest_brave", 3],
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir := args[0] if args.size() > 0 else "user://"
	var kind := args[1] if args.size() > 1 else "pincer"
	var c: Array = CASES[kind]
	var level := args[2] if args.size() > 2 else "normal"
	var grunts := int(args[3]) if args.size() > 3 else 0
	var split_on := args.has("split")  # 그리기 가르기 (영상은 못 쓴다)
	var film := dir.path_join("film")
	DirAccess.make_dir_recursive_absolute(film)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false  # 안내 띠가 외침을 가리지 않게
	seed(5)
	DifficultyList.get_default().all_open = true  # 이 촬영에서만: 깬 전장 없이도 고른 난이도
	GameSettings.difficulty_id = StringName(level)
	var main: Node = await ShotStage.open(self, c[0], c[1])
	if args.has("en"):
		Loc.apply(Loc.EN)  # 연 뒤에: 설정을 읽을 때 저장된 언어로 되돌아간다
	for i in 90:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
	var a := sp.spawn_elite(p.global_position + Vector2(-60, -290), load("res://data/enemies/%s.tres" % c[2]) as EnemyData)
	var b := sp.spawn_elite(p.global_position + Vector2(130, -290), load("res://data/enemies/%s.tres" % c[3]) as EnemyData)
	print("[pair-clip] %s spawned %s %s level %d" % [kind, a != null, b != null, BossDraw.level_of(main)])
	for i in 330:  # 등장 띠가 걷힐 때까지
		await process_frame
		_keep(main, p)
		for e: Enemy in [a, b]:
			e.attack.hold(0.2)
	var pairs := FoePairs.of(sp)
	pairs.only = c[4]
	pairs.last = -1
	for i in grunts:  # 짝이 설 때 나온다 (먼저 나오면 다 쓰러진 뒤 찍힌다). 그 전장의 졸병 몇을 둘레에 (진짜 판처럼, 협공 동안 새 공격을 미룬다)
		var w: WaveData = sp.waves.data.waves[0]
		sp.spawn_at(w.enemies[i % w.enemies.size()], p.global_position + Vector2.from_angle(TAU * i / grunts + 0.4) * 420.0)
	pairs.pair(a, b)
	pairs.left = 0.5
	for tip: TipData in TipList.get_default().tips:  # 다른 처음 안내는 본 것으로
		GameSettings.mark_tip_seen(tip.id)
	GameSettings.tips_enabled = true  # 협공 안내 띠는 뜨게
	var times: PackedStringArray = []
	var draws := {}  # 칸마다 그리기 수 [가운데값용 모음] (메인 12-26: 협공이 가장 빽빽한 순간)
	var split := {}  # 무엇이 그리기를 쓰나: 칸마다 [모두, 안내 띠 뺌, 머리 표식 뺌, 영웅 기술 그림 뺌, 적 뺌]을 한 장씩 돌아가며
	var turn := [0]
	var cut := func() -> void: _hide(turn[0], pairs, false)
	RenderingServer.frame_pre_draw.connect(cut)
	var was := -1
	var t := 0.0
	var step_t := 0.0
	var tail := -1.0
	var n := 0
	var f := 0
	while t < 12.0 and (tail < 0.0 or t < tail):
		await process_frame
		_keep(main, p)
		t += 1.0 / 60.0
		step_t += 1.0 / 60.0
		if pairs.step != was:
			was = pairs.step
			step_t = 0.0
			print("[pair-clip] %.2f %s done %d broken %d delayed %d" % [t, FoePairs.Step.keys()[was], pairs.done, pairs.broken, pairs.delayed])
			if was == FoePairs.Step.REST and pairs.done + pairs.broken > 0 and tail < 0.0:
				tail = t + 0.9
		p.set_move_input(_hero_move(kind, pairs, p, step_t))
		await RenderingServer.frame_post_draw
		var key: String = FoePairs.Step.keys()[was]
		if not draws.has(key):
			draws[key] = []
		var now := int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if turn[0] == 0:
			draws[key].append(now)
		if not split.has(key):
			split[key] = [[], [], [], [], []]
		split[key][turn[0]].append(now)
		_hide(turn[0], pairs, true)
		turn[0] = (turn[0] + 1) % 5 if split_on else 0
		if was != FoePairs.Step.REST and is_equal_approx(snappedf(step_t, 1.0 / 60.0), 0.5):
			root.get_texture().get_image().save_png(dir.path_join("key_%s_%s.png" % [kind, String(FoePairs.Step.keys()[was]).to_lower()]))
		if was == FoePairs.Step.REST and pairs.done + pairs.broken == 0:
			continue  # 외침부터 찍는다
		f += 1
		if f % 2 == 0:
			var im := root.get_texture().get_image()
			im.resize(540, 960, Image.INTERPOLATE_BILINEAR)
			im.save_png("%s/f_%03d.png" % [film, n])
			times.append("%d" % roundi(t * 1000.0))
			n += 1
	FileAccess.open(film + "/times.txt", FileAccess.WRITE).store_string("\n".join(times))
	for key: String in draws:
		var all: Array = draws[key]
		if all.is_empty():
			continue
		all.sort()
		if split_on:
			print("[pair-split] %s %s %s all, no note, no marks, no fx, no foes = %s" % [kind, level, key, str(split[key].map(func(a: Array) -> int: return roundi(a.reduce(func(x: float, y: int) -> float: return x + y, 0.0) / maxf(a.size(), 1.0))))])
		print("[pair-draw] %s %s %s frames %d mid %d max %d" % [kind, level, key, all.size(), all[all.size() / 2], all[-1]])
	print("[pair-clip] end %s %.2fs frames %d done %d broken %d" % [kind, t, n, pairs.done, pairs.broken])
	quit()


## 사람처럼: 예고를 보고 0.35초 뒤 옆으로 걷는다. 방패와 활은 방패를 돌아 쏘는 적 옆으로.
func _hero_move(kind: String, pairs: FoePairs, p: Player, step_t: float) -> Vector2:
	if step_t < 0.35 or not is_instance_valid(pairs.herder) or not is_instance_valid(pairs.waiter):
		return Vector2.ZERO
	match pairs.step:
		FoePairs.Step.HERD, FoePairs.Step.AMBUSH:
			var who := pairs.herder if pairs.step == FoePairs.Step.HERD else pairs.waiter
			if who.attack.data.track and kind != "shield" or pairs.beat == 2 and kind == "shield":  # 따라오는 겨눔: 굳은 것을 보고 나서
				if not who.attack.has_meta(AttackTrack.LOCKED) or who.attack.age - float(who.attack.get_meta(AttackTrack.LOCKED)) < 0.3:
					return Vector2.ZERO
			elif kind == "shield":
				var off := p.global_position - who.global_position
				if step_t > 1.0 and step_t < 1.4 and not p.is_dashing():
					p.request_dash(off.orthogonal().normalized())
				return off.orthogonal().normalized() * (0.45 if step_t < 1.0 else 1.0)  # 천천히 돌면 방패가 따라오고, 내달으면 앞질러 돌아간다
			var side := who.attack.aim_dir.orthogonal()
			if pairs.open_side != Vector2.ZERO and side.dot(pairs.open_side) < 0.0:
				side = -side  # 졸병 줄이 막지 않은 쪽
			var off := p.global_position - who.global_position
			if kind == "herd" and pairs.step == FoePairs.Step.HERD and not p.is_dashing() and step_t < 0.4:
				p.request_dash(side)  # 넓은 쓸기는 내닫아 비킨다
			var line: float = 60.0 if who.attack.is_shoot() else who.attack.data.width * 0.5
			if absf(off.dot(who.attack.aim_dir.orthogonal())) < line + 30.0:  # 몸까지 띠 밖으로
				return side
		FoePairs.Step.THIRD:  # 지옥의 가로 쓸기: 물러선다
			var out := p.global_position - pairs.herder.global_position
			var hit := pairs.herder.attack
			match kind:
				"shield":  # 붙어서 때린다. 못 끊으면 줄이 굳은 뒤 옆으로 내닫는다
					if hit.has_meta(AttackTrack.LOCKED) and hit.windup_left() < 0.4 and not p.is_dashing():
						p.request_dash(hit.aim_dir.orthogonal())
					return -out.normalized() * 0.6 if out.length() > 110.0 else Vector2.ZERO
				"rush":  # 옆으로 돌아간다
					return out.orthogonal().normalized() if hit.contains(p.global_position + out.normalized().orthogonal() * 40.0) else Vector2.ZERO
				"herd":  # 파고든다
					if out.length() > hit.data.ring_inner - 40.0:
						return -out.normalized()
					return Vector2.ZERO
			if out.length() < pairs.herder.attack.data.radius + 30.0:
				return (out.normalized() + pairs.open_side * 0.5).normalized()
	return Vector2.ZERO


func _keep(main: Node, p: Player) -> void:
	p.health.current = p.health.max
	if main.is_choosing():
		main.seal_choice.pick(0)


## 그리기 가르기: which째 묶음을 이 한 장에서만 숨긴다 (마디의 visible은 그대로).
func _hide(which: int, pairs: FoePairs, on: bool) -> void:
	var nodes: Array = []
	match which:
		1:
			nodes = [FirstTimeTip.instance.get_parent().get_node_or_null("FoePairNote")]
		2:
			nodes = [HeadMark.of(pairs.herder), HeadMark.of(pairs.waiter)]
		3:
			nodes = [Feedback.instance.fx]
		4:
			nodes = pairs.sp.get_children().filter(func(c: Node) -> bool: return c is Enemy)
	for n: Variant in nodes:
		if is_instance_valid(n) and (n as CanvasItem).visible:
			RenderingServer.canvas_item_set_visible((n as CanvasItem).get_canvas_item(), on)
