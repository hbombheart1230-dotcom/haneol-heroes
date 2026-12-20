extends SceneTree
## 소다 회색 조사 (12-20 사용자 '소다가 너무 회색'): 실제 main, 대마도 우두머리 구역에 세종 + 소다.
## 1) 싸움 칸: 소다가 움직이는 채로 fight_*.png (x1, 화면 그대로).
## 2) 같은 바닥에 와키자카·시마즈를 옆에 세우고 멈춘 뒤, 노출 안마다 trio_<안>.png (적 색은 다시 칠하지 않음: 조명·노출·먹 담채 양만).
## 3) [col] 줄: 3D 화면(셰이더 전) 몸 화소의 평균 밝기·채도 — 원래 그림+조명이 회색인지, 셰이더가 회색으로 만드는지 가른다.
## godot --path . --resolution 330x587 -s res://tools/shots/soda_grey_shot.gd -- <출력 폴더>

const STAGE := &"tsushima_1419"
const HERO := &"sejong"
const IDS := ["tsushima_pirate_chief", "waegun_commander", "noryang_shimazu"]
## 안 이름 -> {"mat": 재질 값, "light": {key, ambient}} (비우면 지금 그대로). 값은 '곱' 아니라 그 값으로.
const VARIANTS := {
	"a_now": {},
	"b_light": {"light": {"key": 1.7, "ambient": 0.95}},
	"c_lift": {"mat": {"body_lift": 0.07, "body_contrast": 1.05}},
	"d_wash": {"mat": {"wash_amount": 0.2, "color_keep": 0.8}},
	"e_light_wash": {"light": {"key": 1.6, "ambient": 0.85}, "mat": {"wash_amount": 0.3, "color_keep": 0.75}},
	# 거인 테두리·번짐 (대마도 대비색 옅은 하늘빛 × 거인 배율): 소다만 거인 배율로 나눈 폭·번짐
	"f_rim": {"soda": {"rim_width": 3.6, "halo_alpha": 0.2}},
	"g_rim_light": {"soda": {"rim_width": 3.6, "halo_alpha": 0.2}, "light": {"key": 1.6, "ambient": 0.85},
		"mat": {"wash_amount": 0.3, "color_keep": 0.75}},
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var out := OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/soda_grey.cfg"
	DirAccess.remove_absolute(GameSettings.settings_path)
	ShotStage.skip_menus(STAGE, HERO)
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	var stages: Array[StageTheme] = []
	stages.assign(main.get("stages"))
	if HeroRoute.index_of(stages, STAGE) < 0:
		stages.append(load("res://data/stages/%s.tres" % STAGE) as StageTheme)
		main.set("stages", stages)
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	hop.plan.current = hop.plan.zones.size() - 1
	hop._apply(hop.plan.zone(), true)
	player.global_position = hop.plan.zone().entry + Vector2(0, -500)
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await _wait(4.0)
	var base := player.global_position
	var soda := spawner.spawn_at(load("res://data/enemies/%s.tres" % IDS[0]) as EnemyData, base + Vector2(0, -260))
	# 1) 싸움 칸
	for k in 6:
		await _wait(1.2)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/fight_%d.png" % [out, k])
	# 2) 셋 나란히: 소다 가운데, 와키 왼쪽, 시마즈 오른쪽 (모두 멈춤), 영웅은 아래로
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var list: Array[Enemy] = []
	if is_instance_valid(soda):
		soda.global_position = base + Vector2(0, 160)
		list.append(soda)
	var side := [Vector2(-300, 200), Vector2(300, 200)]
	for i in 2:
		var e := spawner.spawn_at(load("res://data/enemies/%s.tres" % IDS[i + 1]) as EnemyData, base + side[i])
		if e:
			list.append(e)
	await _wait(1.5)
	for e in list:
		e.global_position = e.global_position  # 자리 고정
		e.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = base + Vector2(0, -60)
	player.visible = false
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await _wait(0.8)
	for e in list:
		var m0 := e.sprite.material as ShaderMaterial
		print("[mat] %s rim=%s w=%s halo=%s lift=%s con=%s sat=%s ts=%s" % [e.data.id, str(m0.get_shader_parameter("rim_color")),
			str(m0.get_shader_parameter("rim_width")), str(m0.get_shader_parameter("halo_alpha")), str(m0.get_shader_parameter("body_lift")),
			str(m0.get_shader_parameter("body_contrast")), str(m0.get_shader_parameter("body_sat")), str(m0.get_shader_parameter("texel_scale"))])
	for e in list:
		print("[col] %s %s" % [e.data.id, JSON.stringify(_raw_col(e))])
	var mats := {}
	for e in list:
		mats[e] = e.sprite.material
	for key: String in VARIANTS:
		var v: Dictionary = VARIANTS[key]
		for e in list:
			var m := (mats[e] as ShaderMaterial).duplicate() as ShaderMaterial
			var mv: Dictionary = v.get("mat", {})
			for p: String in mv:
				m.set_shader_parameter(p, mv[p])
			if e == soda:
				var sv: Dictionary = v.get("soda", {})
				for p: String in sv:
					m.set_shader_parameter(p, sv[p])
			e.sprite.material = m
			_set_light(e, v.get("light", {}))
		for i in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/trio_%s.png" % [out, key])
		print("[look] %s" % key)
	main.queue_free()
	await _wait(0.5)
	quit()


## 실시간 3D 조명 바꾸기 (live3d_rig._add_lights가 만든 해·주변광). 빈 사전이면 처음 값으로 되돌린다.
func _set_light(e: Enemy, l: Dictionary) -> void:
	if not e.has_meta(&"live3d_rig"):
		return
	var vp := e.get_meta(&"live3d_rig").get("viewport") as SubViewport
	var suns := vp.find_children("*", "DirectionalLight3D", true, false)
	if suns.size() > 0:
		var sun := suns[0] as DirectionalLight3D
		if not sun.has_meta(&"e0"):
			sun.set_meta(&"e0", sun.light_energy)
		sun.light_energy = float(l.get("key", sun.get_meta(&"e0")))
	for n in vp.find_children("*", "WorldEnvironment", true, false):
		var env := (n as WorldEnvironment).environment
		if not n.has_meta(&"a0"):
			n.set_meta(&"a0", env.ambient_light_energy)
		env.ambient_light_energy = float(l.get("ambient", n.get_meta(&"a0")))
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS


## 3D 화면(셰이더 전) 몸 화소 평균 밝기·채도·HSV 값. 시트 그림이면 지금 칸.
func _raw_col(e: Enemy) -> Dictionary:
	var tex := e.sprite.sprite_frames.get_frame_texture(e.sprite.animation, e.sprite.frame) if e.sprite.sprite_frames else null
	var img := tex.get_image() if tex else null
	if img == null:
		return {}
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var n := 0
	var lum := 0.0
	var sat := 0.0
	var dark := 0
	for y in range(0, img.get_height(), 2):
		for x in range(0, img.get_width(), 2):
			var c := img.get_pixel(x, y)
			if c.a < 0.5:
				continue
			n += 1
			var l := c.r * 0.299 + c.g * 0.587 + c.b * 0.114
			lum += l
			sat += c.s
			if l < 0.3:
				dark += 1
	if n == 0:
		return {}
	return {"lum": snappedf(lum / n, 0.001), "sat": snappedf(sat / n, 0.001), "dark_share": snappedf(float(dark) / n, 0.001), "px": n}


func _wait(sec: float) -> void:
	await create_timer(sec, true, false, true).timeout
