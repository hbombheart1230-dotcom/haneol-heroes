extends SceneTree
## 튕겨내기가 보이나 (조사 12-07, 합치지 않음): 실제 main을 폰 세로 화면 그대로 (보이는 세계 330×587) 330 너비로 찍는다.
## 영웅 둘레에 졸병 무리(멈춰 세움), 위쪽 dist px에 쏘는 적 하나. 탄이 가까이 오면 쏜 적 쪽으로 내닫아 몸으로 뚫는다.
## 내닫기 0.25초 전부터 after초까지 (게임 시각, 시간 배율 낮게 = 촘촘히) f_000.png + times.txt (frames_to_gif). 내닫은 뒤 그리기 호출 평균·최대를 "DEFLECT draws"로,
## 쏜 적이 화면 밖인지 "LOOK" 줄로. HH_DEFLECT_OPT = A·B·C를 붙여 쓴 것 (예: AC) — 방안 견본 수치를 데이터에 덮는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/deflect_look_gif.gd -- <출력 폴더> <영웅 id> <쏘는 적 거리 px> [after=0.9] [시간 배율=0.05, 탄이 330px 안에 오면]

const OUT_W := 330
const SETTLE := 300
const STAGE := {"yi_sun_sin": "hansan_1592", "gwanggaeto": "manchuria_395", "sejong": "gyeongbokgung_1433", "shin_saimdang": "chochungdo"}
const SHOOTER := {"yi_sun_sin": "waegun_gunner", "gwanggaeto": "archer", "sejong": "jurchen_archer", "shin_saimdang": "cc_grasshopper"}
const CROWD := [Vector2(-90, -40), Vector2(85, -60), Vector2(-60, 90), Vector2(100, 70), Vector2(0, 130), Vector2(-130, 30)]
var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var hero := a[1]
	var gap := float(a[2])
	var after := float(a[3]) if a.size() > 3 else 0.9
	var scale := float(a[4]) if a.size() > 4 else 0.05
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(STAGE[hero])
	GameSettings.hero_id = StringName(hero)
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = false
	_options(OS.get_environment("HH_DEFLECT_OPT"))
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	for i in SETTLE:  # 판 시작 간판이 사라지게
		await physics_frame
		_park(null, [])
	var st: StageTheme = load("res://data/stages/%s.tres" % STAGE[hero])
	var grunt: EnemyData = st.waves.waves[0].enemies[0] if st.waves else st.spawn_table[0]
	var crowd: Array = []
	for off in CROWD:
		var g := sp.spawn_at(grunt, player.global_position + (off as Vector2), Callable(), true)
		if g:
			g.speed_mult = 0.0
			g.health.max = 99999
			g.health.current = 99999
			crowd.append(g)
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % SHOOTER[hero]) as EnemyData, player.global_position + Vector2(0, -gap), Callable(), true)
	e.health.max = 99999
	e.health.current = 99999
	var keep: Array = crowd.duplicate()
	keep.append(e)
	var arrows: Array = []
	e.get_parent().child_entered_tree.connect(func(n: Node) -> void:
		if n is EnemyArrow:
			arrows.append(n))
	var ring: Array[Image] = []  # 내닫기 전 0.25초 (돌려 쓰는 칸)
	var ring_t: Array[int] = []
	var shots: Array[Image] = []
	var times := PackedInt32Array()
	var draws: Array[float] = []
	var dashed := false
	var dash_ms := -1
	var off := ArrowDeflect.offscreen(e, e.global_position)
	var tk := [0.0]  # 게임 시각(ms) = 틱마다 1/60초 × 시간 배율 (틱 수는 배율과 상관없이 같은 빠르기, GameTime.now_ms는 실제 시각)
	physics_frame.connect(func() -> void: tk[0] += 1000.0 * Engine.time_scale / Engine.physics_ticks_per_second)
	var gms := func() -> int: return roundi(float(tk[0]))
	var slowed := false
	var spawn_i := -1
	var hit_i := -1
	var spawn_ms := -1
	var hit_ms := -1
	for f in 20000:
		await physics_frame
		if is_instance_valid(e):
			e.global_position = player.global_position + Vector2(0, -gap)
		_park(e, keep)
		if not slowed:
			for ar in arrows:
				if is_instance_valid(ar) and (ar as Node2D).global_position.distance_to(player.global_position) < 330.0:
					GameTime.set_base(scale)  # 탄이 가까워지면 느리게 (클라우드 그리기가 느려 제 속도로는 0.08초 간격) — 멈춤이 풀려도 이 배율로
					slowed = true
					break
		if not slowed:
			continue
		if not dashed:
			for ar in arrows:
				if is_instance_valid(ar) and (ar as Node2D).global_position.distance_to(player.global_position) < 90.0:
					player.request_dash(Vector2.UP)  # 쏜 적 쪽으로: 탄을 몸으로 뚫고 지나감
					dashed = true
					dash_ms = int(gms.call())
					off = ArrowDeflect.offscreen(e, e.global_position)
					break
		await process_frame  # 그리기 프레임마다 한 장 (시간 배율을 낮춰 촘촘히)
		var img := root.get_texture().get_image()
		img.resize(OUT_W, roundi(OUT_W * float(img.get_height()) / img.get_width()), Image.INTERPOLATE_LANCZOS)
		if dashed:
			if spawn_i < 0 and int(ArrowDeflect.stat.get("spawn", 0)) > 0:
				spawn_i = ring.size() + shots.size()
				spawn_ms = int(gms.call())
			if hit_i < 0 and int(ArrowDeflect.stat.get("hit", 0)) > 0:
				hit_i = ring.size() + shots.size()
				hit_ms = int(gms.call())
			shots.append(img)
			times.append(int(gms.call()))
			draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			if int(gms.call()) - dash_ms > roundi(after * 1000.0):
				break
		else:
			ring.append(img)
			ring_t.append(int(gms.call()))
			while ring_t.size() > 1 and ring_t[ring_t.size() - 1] - ring_t[0] > 250:
				ring.pop_front()
				ring_t.pop_front()
	GameTime.set_base(1.0)
	var all_i: Array[Image] = []
	all_i.append_array(ring)
	all_i.append_array(shots)
	var all_t: Array[int] = []
	all_t.append_array(ring_t)
	for x in times:
		all_t.append(x)
	var t0: int = all_t[0] if not all_t.is_empty() else 0
	var ft := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	for i in all_i.size():
		all_i[i].save_png("%s/f_%03d.png" % [out, i])
		ft.store_line(str(all_t[i] - t0))
	ft.close()
	var mx := 0.0
	var sum := 0.0
	for x in draws:
		sum += x
		mx = maxf(mx, x)
	print("DEFLECT draws %.1f max %.0f frames %d dashed %s" % [sum / maxf(draws.size(), 1.0), mx, shots.size(), dashed])
	print("LOOKF spawn_frame %d hit_frame %d dash_ms %d spawn_ms %d hit_ms %d" % [spawn_i, hit_i, dash_ms, spawn_ms, hit_ms])
	print("LOOK hero %s gap %.0f shooter_offscreen %s opt %s stat %s" % [hero, gap, off, OS.get_environment("HH_DEFLECT_OPT"), str(ArrowDeflect.stat)])
	quit()


## 방안 견본 수치 (데이터 파일은 그대로, 이 실행에서만).
func _options(opt: String) -> void:
	ArrowDeflect.stat_reset()
	var d := ArrowDeflect.get_default()
	if opt.contains("A"):  # 폰에선 세계가 0.4배쯤 → 그림을 크게 (탄 자리 금·먹 터짐 지름 320, 멈칫 0.08)
		d.cue_vfx = load("res://data/vfx/arrow_deflect_cue.tres") as SkillVfxData
		d.cue_level = 3
		d.cue_vfx.decal_size = 320.0
		d.cue_stop = 0.08
		d.cue_sfx = &"gugak_pyeon"
	if opt.contains("B"):  # 획 260×70 (폰 약 100×28), 느리게 700, 금 꼬리 14점
		d.trail_points = 14
		d.trail_width_k = 1.0
		d.length = 260.0
		d.width = 70.0
		d.speed = 700.0
	if opt.contains("C"):  # 맞을 때 멈칫 0.08·흔들림·큰 터짐 지름 360, 처음 한 번 '튕겨내기' 큰 글
		d.hit_stop = 0.08
		d.hit_shake = 0.3
		d.hit_big_vfx = load("res://data/vfx/arrow_deflect_hit_big.tres") as SkillVfxData
		d.hit_big_vfx.decal_size = 360.0
		d.first_label = "튕겨내기"
		d.label_size = 64


## keep 말고 모든 적을 화면 밖에 세워 둔다 (지우면 물결이 끝나 구역을 넘어간다).
func _park(shooter: Node, keep: Array) -> void:
	var p := main.get_node("Player") as Node2D
	for n in root.get_tree().get_nodes_in_group(Enemy.GROUP):
		if n != shooter and not keep.has(n) and is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
			var en := n as Enemy
			en.set_physics_process(false)
			en.global_position = p.global_position + Vector2(2000, 2000)
