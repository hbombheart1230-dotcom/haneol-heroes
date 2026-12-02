extends SceneTree
## 영웅 모양 빛 아래 먹 번짐(VfxRamp.shape_rim) 전후를 싸움 없이 같은 그림·같은 순간으로: 줄 = 영웅 넷 (각자 전장 바닥),
## 칸 = [그림1 끔 | 그림1 켬 | 그림2 끔 | 그림2 켬]. 진짜 VfxDecals로 그린다 (모양 빛·조각·바닥 자국 그대로).
## godot --path . --resolution 1200x1200 -s res://tools/shots/rim_floor_shot.gd -- <출력 폴더> [시간 배율=0.25]
## 출력: <출력>/f/f_###.png + times.txt (gif용), <출력>/a_rim_<n>.png (세 순간 정지 그림).

const HEROES := [
	["yi_sun_sin", "res://assets/backgrounds/hansan_1592.png", ["yi_sun_sin_haeryong", "yi_sun_sin_pado_burst"]],
	["gwanggaeto", "res://assets/backgrounds/manchuria_395.png", ["gwanggaeto_lightning", "gwanggaeto_quake"]],
	["sejong", "res://assets/backgrounds/gyeongbokgung_1433.png", ["sejong_meteor", "sejong_star_shower"]],
	["shin_saimdang", "res://assets/backgrounds/chochungdo.png", ["shin_saimdang_plum", "shin_saimdang_ink_bleed"]],
]
const LEVEL := 9
const STILLS := [0.18, 0.35, 0.55]  # 가장 긴 그림 수명 중 정지 그림을 남길 몫


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out := args[0]
	var scale := float(args[1]) if args.size() > 1 else 0.25
	DirAccess.make_dir_recursive_absolute(out + "/f")
	SkillGrowthData.top_open = true
	var vis := root.get_visible_rect().size
	var tile := minf(vis.x / 4.0, vis.y / 4.0)
	var decs: Array[VfxDecals] = []
	var longest := 0.0
	for r in HEROES.size():
		var h: Array = HEROES[r]
		var bg := load(h[1]) as Texture2D
		for c in 4:
			var spr := Sprite2D.new()  # 전장 바닥 가운데 한 칸
			spr.texture = bg
			spr.region_enabled = true
			var side := minf(bg.get_width(), bg.get_height()) * 0.3
			spr.region_rect = Rect2(bg.get_size() * 0.5 - Vector2.ONE * side * 0.5, Vector2.ONE * side)
			spr.scale = Vector2.ONE * tile / side
			spr.position = Vector2(tile * (c + 0.5), tile * (r + 0.5))
			root.add_child(spr)
	for r in HEROES.size():
		var h: Array = HEROES[r]
		for c in 4:
			var d := (load("res://data/vfx/skill/%s.tres" % h[2][c / 2]) as SkillVfxData).duplicate() as SkillVfxData
			if d.ramp:
				d.ramp = d.ramp.duplicate() as VfxRamp
				if c % 2 == 0:
					d.ramp.shape_rim = 0.0  # 끔 = 지금
			var dec := VfxDecals.new()
			root.add_child(dec)
			decs.append(dec)
			VfxRng.seed_for_test(11 + r)  # 끔·켬 같은 씨앗 = 같은 각도
			var at := Vector2(tile * (c + 0.5), tile * (r + 0.5))
			dec.burst(d, at, Vector2.UP, LEVEL, tile * 0.36)
			longest = maxf(longest, d.decal_time * 1.5)
	print("RIMSHOT tile=%d longest=%.2f" % [tile, longest])
	Engine.time_scale = scale
	var t := 0.0
	var i := 0
	var lines: PackedStringArray = []
	var still := 0
	while t < longest and i < 200:
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.save_png("%s/f/f_%03d.png" % [out, i])
		lines.append("%d" % roundi(t * 1000.0))
		if still < STILLS.size() and t >= longest * float(STILLS[still]):
			img.save_png("%s/a_rim_%d.png" % [out, still])
			still += 1
		i += 1
		await process_frame
		t += root.get_process_delta_time()
	Engine.time_scale = 1.0
	FileAccess.open(out + "/f/times.txt", FileAccess.WRITE).store_string("\n".join(lines) + "\n")
	quit()
