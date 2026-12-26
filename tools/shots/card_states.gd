extends SceneTree
## 패 넷 시제품 판 (30): 한 기술의 여러 상태를 같은 자리·같은 씨로. 떼 열넷 + 대장 하나, 진짜 main 장면.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/card_states.gd -- <출력> <영웅> <칸>:<이름>:<id.장+id.장 또는 none>:<난이도 0|1>:<쓰는 번> …
## 찍는 것: <출력>/<칸>_<이름>_<틀>.jpg (마지막으로 쓴 때부터 두 틀마다),  [state] 칸|이름|장 수|떼 피해|대장 피해|떼 맞은 적|그리기 최고

const SLOTS := {"tap": SkillCaster.Slot.TAP, "dash": SkillCaster.Slot.DASH, "charge": SkillCaster.Slot.CHARGE, "counter": SkillCaster.Slot.COUNTER}
const LAST := {"tap": 120, "dash": 90, "charge": 150, "counter": 130}
const GAP := 90
const TAIL := 300


var _told := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/states_%d.cfg" % OS.get_process_id()
	GameSettings.hero_stages = {}
	for spec in a.slice(2):
		if spec in ["close", "far", "pair", "tell"] or spec in ["many", "tall"] or spec.begins_with("join=") or spec.begins_with("at=") or spec.begins_with("tell="):
			continue
		var g := await _one(a[0], StringName(a[1]), spec)
		print("[state] %s|%s|%d|%d|%d|%d|%d" % [spec.split(":")[0], spec.split(":")[1], g[5], g[0], g[1], g[2].size(), g[6]])
	if a.has("pair"):
		for slot: String in LAST:
			_pair(a[0], slot, ["s0", "doneH"], "0_done")
	for w in a:  # join=s0_w2_w4: 이 이름들을 나란히
		if w.begins_with("join="):
			for slot: String in LAST:
				_pair(a[0], slot, Array(w.substr(5).split("_")), "join")
	quit()


## 이 대장이 가진 공격 (뒤 단계 것까지) 가운데 이 꼴의 첫 공격.
func _of_kind(d: EnemyData, kind: int) -> EnemyAttackData:
	var all: Array = d.patterns.duplicate()
	for ph: BossPhaseData in d.phases:
		all.append_array(ph.patterns)
	for q: EnemyAttackData in all:
		if q.kind == kind:
			return q
	push_error("이 꼴의 공격이 없음: %d" % kind)
	return d.patterns[0]


## 끝말 pair: 기술마다 0장 (왼쪽, 이름 s0)과 완성 (오른쪽, 이름 doneH)을 나란히 붙인 틀 묶음. 영상은 촬영 뒤 encode_frames.py가 만든다.
func _pair(out: String, slot: String, names: Array, to: String) -> void:
	var dir := "%s/%s_%s" % [out, slot, to]
	var times := PackedStringArray()
	for f in range(0, int(LAST[slot]) + 1, 2):
		var row := names.map(func(q: String) -> String: return "%s/%s_%s_%03d.jpg" % [out, slot, q, f])
		if row.any(func(q: String) -> bool: return not FileAccess.file_exists(q)):
			return
		DirAccess.make_dir_recursive_absolute(dir)
		var tall := Image.load_from_file(row[0]).get_height()
		var both := Image.create(364 * names.size() - 4, tall, false, Image.FORMAT_RGB8)
		var x := 0
		for q: String in row:
			var im := Image.load_from_file(q)
			im.convert(Image.FORMAT_RGB8)
			both.blit_rect(im, Rect2i(0, 0, 360, tall), Vector2i(x, 0))
			x += 364
		both.save_png("%s/f_%03d.png" % [dir, times.size()])
		times.append("%d %s" % [roundi(f * 1000.0 / 60.0), slot])
	var fa := FileAccess.open(dir + "/times.txt", FileAccess.WRITE)
	fa.store_string("\n".join(times))


func _one(out: String, hero: StringName, spec: String) -> Array:
	var parts := spec.split(":")
	seed(4)
	var stage: StringName = {&"yi_sun_sin": &"hansan_1592", &"gwanggaeto": &"manchuria_395", &"sejong": &"gyeongbokgung_1433"}.get(hero, &"chochungdo")
	for w in OS.get_cmdline_user_args():  # 다른 바닥에서: at=<판 이름>
		stage = StringName(w.substr(3)) if w.begins_with("at=") else stage
	var main: Node = await ShotStage.open(self, stage, hero)
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
			if n is AllyShow:
				(n as CanvasItem).visible = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var caster := player.get_node("SkillCaster") as SkillCaster
	(player.get_node("AutoAttack") as AutoAttack).set_physics_process(false)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.max_alive = 999
	sp.waves.phase = WaveRunner.Phase.BOSS
	SkillGrowthData.mode = int(parts[3])
	SkillGrowthData.top_open = true
	for i in 200:
		await process_frame
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 220)
	ShotStage.move_hero(main, spot)
	var b := main.get("build") as RunBuild
	var casts := []
	for i in int(parts[4]):
		casts.append([parts[0], i * GAP])
	var n := 0
	for w in (parts[2].split("+") if parts[2] != "none" else PackedStringArray()):
		for u: UpgradeDef in b.hero.upgrade_pool.upgrades + b.hero.major_pool.upgrades:
			if String(u.id) == w.split(".")[0]:
				for i in int(w.split(".")[1]):
					b.apply(u)
					n += 1
				break
	SynergyState.announce.clear()
	player.facing = Vector2.RIGHT
	var got := [0, 0, {}, 0, 0.0, n, 0]
	var foes: Array[Enemy] = []
	var close := OS.get_cmdline_user_args().has("close")  # 가까이: 졸병 여섯, 연타 글 없이
	if close:
		(main.get_node("HUD/ComboCounter") as CanvasItem).visible = false
		var cam := root.get_camera_2d()
		cam.top_level = true
		cam.position_smoothing_enabled = false
		cam.zoom *= 1.12
		cam.global_position = spot + Vector2(70, 0)
	var far := OS.get_cmdline_user_args().has("far")  # 멀리: 긴 길이 끝까지 보이게 아래로 긋고 길 위에 졸병 여섯
	if far:
		(main.get_node("HUD/ComboCounter") as CanvasItem).visible = false
		var cam := root.get_camera_2d()
		cam.top_level = true
		cam.position_smoothing_enabled = false
		cam.zoom *= 0.62
		cam.global_position = spot + Vector2(0, 200)
	var tell := OS.get_cmdline_user_args().has("tell")
	var shape := -1  # tell=0_3: 상태마다 대장 혼자 이 꼴로 겨눈다 (EnemyAttackData.Kind, 0 둥글게 · 3 부채꼴)
	for w in OS.get_cmdline_user_args():
		if w.begins_with("tell="):
			var kinds := w.substr(5).split("_")
			shape = int(kinds[_told % kinds.size()])
			_told += 1
	var many := OS.get_cmdline_user_args().has("many")  # 졸병 스물넷이 화면 안에 고르게 (더 많으면 바닥 그림이 다 가린다)
	for i in (6 if close or far else (25 if many else 15)):
		var boss := i == 0 and not close and not far
		var d := load("res://data/enemies/%s.tres" % ("boss_general" if boss else "waegun_soldier")).duplicate() as EnemyData
		d.xp = 0
		d.move_speed = 0.0
		var at := Vector2(135, -30) if boss else (Vector2(110 + 70 * (i - 1), 28) if i <= 3 else Vector2.from_angle(TAU * (i - 4) / 11.0 + 0.55) * (100.0 + 45.0 * (i % 5)))
		if many and i > 0:
			at = Vector2.from_angle(i * 2.39996) * (62.0 + 52.0 * sqrt(float(i)))
			at.y *= 1.5 if OS.get_cmdline_user_args().has("tall") else 1.0
		if close:
			at = [Vector2(120, 10), Vector2(210, -75), Vector2(225, 85), Vector2(60, 150), Vector2(40, -150), Vector2(-140, 60)][i]
		if far:
			at = Vector2([20, -25, 30, -20, 25, -30][i], 110 + 105 * i)
		var e := sp.spawn_at(d, spot + at)
		if (tell and i < 4) or (shape >= 0 and i == 0):  # 예고가 기술 그림 위에 보이나: 대장과 졸병 셋이 실제로 겨눈다
			e.target = player
		else:
			e.target = null
			e.attack = null
		e.health.max = 9999999
		e.health.current = 9999999
		e.health.damaged.connect(func(_a: Node, _b: int, _c: int, _d: int, _e: float, applied: int) -> void:
			got[1 if boss else 0] += applied
			if not boss:
				got[2][i] = true)
		foes.append(e)
	for i in 40:
		await process_frame
	VfxRng.seed_for_test(21)
	seed(21)
	var clock := [Time.get_ticks_msec() + 100.0]
	GameTime.clock = func() -> int: return int(clock[0])
	FxLayer.numbers_hidden = true
	var last := int(casts[casts.size() - 1][1])
	for f in last + TAIL:
		clock[0] += 1000.0 / 60.0
		for c: Array in casts:
			if int(c[1]) == f:
				if c[0] == "dash":
					player.set("_dash_start_pos", player.global_position + Vector2(-260, 60))
					if f > 0:
						player.facing = Vector2.from_angle(deg_to_rad(90.0 if far else 70.0))
				caster.cast(SLOTS[c[0]], 1.0 if c[0] == "charge" else 0.0, 1.0, 0.0)
		if tell or shape >= 0:
			for e in foes.slice(0, 4):
				if shape >= 0 and f == last + 8 and is_instance_valid(e) and e.attack:
					e.attack.cancel()  # 먹이 가장 짙을 때 새로 겨눈다
				if is_instance_valid(e) and e.attack and e.attack.state == EnemyAttack.State.READY and f >= last + (8 if shape >= 0 else 0):
					if shape >= 0:
						e.attack.data = _of_kind(e.data, shape)
					e.attack.begin_windup(e.global_position, player)
		await process_frame
		for e in foes:
			if is_instance_valid(e):
				got[3] += 1 if e._stun_left > 0.0 else 0
				got[4] += 1.0 - e.speed_scale()
		got[6] = maxi(got[6], int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		var at_f := f - last
		if at_f >= 0 and at_f <= int(LAST[parts[0]]) and at_f % 2 == 0:
			await RenderingServer.frame_post_draw
			var g := root.get_texture().get_image()
			var w := g.get_width()
			var h := g.get_height() if OS.get_cmdline_user_args().has("tall") else w  # tall = 화면 전체 높이 (위아래로 뻗는 그림)
			var cut := g.get_region(Rect2i(0, (g.get_height() - h) / 2, w, h))
			cut.resize(360, 360 * h / w, Image.INTERPOLATE_LANCZOS)
			cut.save_jpg("%s/%s_%s_%03d.jpg" % [out, parts[0], parts[1], at_f], 0.88)
	GameTime.clock = Callable()
	FxLayer.numbers_hidden = false
	SynergyState.reset()
	main.free()
	await process_frame
	return got
