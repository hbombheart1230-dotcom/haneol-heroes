extends SceneTree
## 영웅 가림 처리 비교 (HeroOcclusion, 12-17): 우두머리를 세우고 영웅이 그 뒤(위쪽)를 왼쪽→오른쪽으로 지나간 뒤 앞으로 나온다.
## 걸음마다 전(끔)·후(부분 붓획)·참고(온 윤곽)를 바꿔 가며 같은 장면을 그려 <out>/m<방법>/f_000.png…·times.txt·still.png로 남긴다
## (판마다 구역·빛·소품이 달라 따로 찍으면 비교가 흔들린다). 끝에 같은 자리에서 방법별 그리기 수 한 줄 [occl-bench].
## godot --path . --fixed-fps 30 --resolution 720x1280 -s res://tools/shots/occlusion_shot.gd -- <out> <stage> <hero> <boss id> [behind_y]
## 예: ... -- out/kur myeongnyang_1597 yi_sun_sin myeongnyang_kurushima -100

const STEPS := 60
const WALK := 44  # 이만큼 뒤를 가로지르고 나머지에 앞으로 나온다
const SPAN := 210.0
const FRONT_Y := 150.0
const MODES := [0, 1, 2]  # 0 = 전(OcclusionData.on 끔: 영웅이 늘 위), 1 = 후(머리·무기·앞쪽 끊긴 붓획), 2 = 참고: 온 윤곽(12-18 고른 그림)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var hero := StringName(a[2])
	var boss := load("res://data/enemies/%s.tres" % a[3]) as EnemyData
	var behind := float(a[4]) if a.size() > 4 else -60.0
	for m in MODES:
		DirAccess.make_dir_recursive_absolute(out.path_join("m%d" % m))
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	var d := OcclusionData.get_default()
	seed(5)
	var main: Node = await ShotStage.open(self, stage, hero)
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	var aa := p.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = boss
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 120:
		await process_frame
	sp.active = false
	e.set_physics_process(false)  # 우두머리는 한 자리에 (그림 동작은 그대로)
	p.set_physics_process(false)
	var at := e.global_position
	var occl := main.get_node_or_null("HeroOcclusion") as HeroOcclusion
	var lines := {}
	for m in MODES:
		lines[m] = PackedStringArray()
	var t0 := Time.get_ticks_msec()
	for f in STEPS:
		var off: Vector2
		if f < WALK:
			off = Vector2(lerpf(-SPAN, SPAN, f / float(WALK - 1)), behind)
			p.facing = Vector2.RIGHT
		else:
			off = Vector2(SPAN, lerpf(behind, FRONT_Y, (f - WALK) / float(STEPS - WALK - 1)))
			p.facing = Vector2.DOWN
		for m in MODES:
			_set_mode(d, m)
			p.global_position = at + off
			await RenderingServer.frame_post_draw
			var img := _crop(main, at)
			var dir := out.path_join("m%d" % m)
			img.save_png(dir.path_join("f_%03d.png" % f))
			if f == WALK / 2:
				img.save_png(dir.path_join("still.png"))
			var cov := occl.covering.size() if occl else 0
			(lines[m] as PackedStringArray).append("%d %s" % [(Time.get_ticks_msec() - t0) / 3, "h" if cov > 0 else ""])
	for m in MODES:
		var tf := FileAccess.open(out.path_join("m%d/times.txt" % m), FileAccess.WRITE)
		tf.store_string("\n".join(lines[m]))
		tf.close()
	await _bench(p, at + Vector2(0, behind), a[3], hero)
	quit()


## 같은 자리(뒤 한가운데)에서 방법만 바꿔 그리기 수를 잰다. 프레임마다 방법을 돌아가며 바꿔 (우두머리 효과가 시간에 따라
## 늘고 줄어도 모든 방법이 같은 몫을 받게) 방법별로 평균.
func _bench(p: Player, spot: Vector2, boss: String, hero: StringName) -> void:
	var d := OcclusionData.get_default()
	var sums := {}
	for m in MODES:
		sums[m] = 0
	var rounds := 40
	for r in rounds + 3:
		for m in MODES:
			_set_mode(d, m)
			p.global_position = spot
			await RenderingServer.frame_post_draw
			if r >= 3:
				sums[m] += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
	var outs: PackedStringArray = []
	for m in MODES:
		outs.append("%d:%.1f" % [m, sums[m] / float(rounds)])
	_set_mode(d, 1)
	print("[occl-bench] %s %s same scene draws, round-robin (mode:avg) %s" % [boss, hero, " ".join(outs)])


## 0 끔 · 1 지금 값 · 2 온 윤곽 (머리 구간을 몸 전체로, 끊김 없음).
var _keep := {}


func _set_mode(d: OcclusionData, m: int) -> void:
	if _keep.is_empty():
		_keep = {"head_from": d.head_from, "dash_on": d.dash_on}
	d.on = m != 0
	d.head_from = -1.0 if m == 2 else float(_keep["head_from"])
	d.dash_on = 1.2 if m == 2 else float(_keep["dash_on"])


## 우두머리 발 둘레를 자른다 (카메라는 영웅을 따라가므로 프레임마다 화면 자리를 다시 셈).
func _crop(main: Node, at: Vector2) -> Image:
	var img := root.get_texture().get_image()
	var xf := main.get_viewport().get_canvas_transform()
	var k := img.get_height() / main.get_viewport().get_visible_rect().size.y  # 창 픽셀 / 화면 단위
	var c := (xf * (at + Vector2(0, -110))) * k
	var half := Vector2i(img.get_width() / 2, int(img.get_width() * 0.6))  # 화면 폭 그대로, 우두머리 가운데
	var want := Rect2i(Vector2i(c) - half, half * 2)
	var r := want.intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var o := Image.create(half.x * 2, half.y * 2, false, Image.FORMAT_RGBA8)  # 늘 같은 크기 (화면 밖은 검정)
	o.fill(Color(0.04, 0.04, 0.05))
	img.convert(Image.FORMAT_RGBA8)
	o.blit_rect(img, r, r.position - want.position)
	return o
