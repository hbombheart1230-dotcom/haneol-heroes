extends SceneTree
## 묵포공 색 맞추기 비교 (12-14 사용자 "묵포도 대장이 색이 완전 그대로"): 묵포도 마지막 구역 바닥에 묵포공을 세우고
## 셰이더 색 조절(enemy_live.gdshader tone_*) 안마다 같은 자리에서 찍는다. 텍스처 원본은 그대로.
## godot --path . --resolution 720x1280 -s res://tools/shots/mukpodo_tone_shot.gd -- <출력 폴더> [안 이름 하나만] [적 id]
## 안: now(지금) / ga(먹 단색) / na(먹 + 포도빛) / da(반만 빼기). 그리기 수(평균/최대, 60프레임)도 찍는다.
## 여럿을 찍으면 몸 둘레를 잘라 나란히 붙인 판(<적 id>_board.png)도 만든다 (왼쪽부터 찍은 차례, 칸 위에 이름).

const GRAPE := Color(0.45, 0.28, 0.52)  # 대장 고유색표 묵포공 '먹 포도빛' #734785
const NAMES := {"now": "지금", "ga": "가 먹 단색", "na": "나 먹 + 포도빛", "da": "다 반만 빼기 (손질)"}
const TONE_DEFAULTS := {"tone_on": false, "tone_sat": 1.0, "tone_cloth": Color(0.2, 0.2, 0.2), "tone_cloth_mix": 0.0,
	"tone_warm": Color(0.2, 0.2, 0.2), "tone_warm_mix": 0.0, "tone_shadow_color": Color(0.07, 0.07, 0.09), "tone_shadow": 0.0,
	"tone_lift": 0.0}
const CROP := Vector2i(420, 600)
const LOOKS := {
	"now": {},
	"ga": {"tone_on": true, "tone_sat": 0.06, "tone_shadow": 0.35, "tone_cloth_mix": 1.0, "tone_cloth": Color(0.16, 0.15, 0.17),
		"inner_line": 0.35, "tone_lift": 0.03},
	"na": {"tone_on": true, "tone_sat": 0.12, "tone_shadow": 0.45, "tone_shadow_color": Color(0.17, 0.09, 0.21),
		"tone_cloth_mix": 1.0, "tone_cloth": GRAPE, "tone_warm_mix": 0.18, "tone_warm": GRAPE, "inner_line": 0.3},
	"da": {"tone_on": true, "tone_sat": 0.28, "tone_shadow": 0.68, "tone_cloth_mix": 1.0, "tone_cloth": Color(0.24, 0.2, 0.26),
		"ink_outline_px": 3.0, "ink_outline_alpha": 0.9, "line_px": 2.4},
}


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var only := a[1] if a.size() > 1 and a[1] != "all" else ""
	var enemy_id := a[2] if a.size() > 2 else "mukpodo_squirrel"
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus(&"mukpodo_garden", &"shin_saimdang")
	var main: Node = (load("res://scenes/main.tscn") as PackedScene).instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.process_mode = Node.PROCESS_MODE_DISABLED
	var hop := main.find_children("*", "Node", false, false).filter(func(n: Node) -> bool: return n is ZoneHop).front() as ZoneHop
	hop.plan.current = hop.plan.zones.size() - 1
	hop._apply(hop.plan.zone(), true)
	player.global_position = hop.plan.zone().entry + Vector2(0, -500)
	(player.get_node("Camera2D") as Camera2D).make_current()
	(player.get_node("Camera2D") as Camera2D).reset_smoothing()
	await create_timer(4.0).timeout
	var data := (load("res://data/enemies/%s.tres" % enemy_id) as EnemyData).duplicate() as EnemyData
	data.patterns = []  # 공격 예고(빨간 고리)가 그림을 가리지 않게: 서 있기만
	data.move_speed = 0.0
	var boss := spawner.spawn_at(data, player.global_position + Vector2(0, -230))
	await create_timer(4.0).timeout  # 혼 불 등장(흐릿)이 끝난 뒤
	boss.process_mode = Node.PROCESS_MODE_DISABLED
	var mat := boss.sprite.material as ShaderMaterial
	(main.get_node("HUD") as CanvasLayer).visible = false  # 색 비교만: 위 체력 띠가 몸을 가리지 않게
	var cam := Camera2D.new()  # 구역 넘기 카메라가 엇나가도 묵포공과 영웅이 한 화면에 (같은 확대)
	cam.zoom = (player.get_node("Camera2D") as Camera2D).zoom
	main.add_child(cam)
	cam.global_position = boss.global_position + Vector2(0, 140)
	cam.make_current()
	for i in 3:
		await process_frame
	var label := Label.new()
	label.add_theme_font_size_override("font_size", 40)
	label.add_theme_color_override("font_color", Color(0.08, 0.07, 0.08))
	label.add_theme_color_override("font_outline_color", Color(0.95, 0.92, 0.85))
	label.add_theme_constant_override("outline_size", 10)
	var layer := CanvasLayer.new()
	layer.layer = 100
	layer.add_child(label)
	root.add_child(layer)
	var at := boss.get_global_transform_with_canvas().origin + Vector2(0, -110)
	var rect := Rect2i(Vector2i(at) - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, root.get_texture().get_size()))
	label.position = Vector2(rect.position) + Vector2(14, 8)
	var crops: Array[Image] = []
	var base := {}  # 셰이더 기본값 (넣지 않은 칸은 get_shader_parameter가 null이라 셰이더 기본을 직접 적는다)
	for k: String in TONE_DEFAULTS:
		base[k] = TONE_DEFAULTS[k]
	for k: String in ["inner_line", "ink_outline_px", "ink_outline_alpha", "line_px"]:
		base[k] = mat.get_shader_parameter(k)
	for key: String in LOOKS:
		if only != "" and key != only:
			continue
		for k: String in base:  # 앞 안 값을 지우고
			if base[k] != null:
				mat.set_shader_parameter(k, base[k])
		for k: String in LOOKS[key]:
			mat.set_shader_parameter(k, LOOKS[key][k])
		label.text = NAMES[key]
		var dc := []
		for i in 60:
			await RenderingServer.frame_post_draw
			dc.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var img := root.get_texture().get_image()
		img.save_png("%s/%s_%s.png" % [out, enemy_id, key])
		crops.append(img.get_region(rect))
		var sum := 0.0
		for v: int in dc:
			sum += v
		print("[tone] %s %s draw avg=%.1f max=%d" % [enemy_id, key, sum / dc.size(), dc.max()])
	if crops.size() > 1:
		var gap := 8
		var board := Image.create(rect.size.x * crops.size() + gap * (crops.size() - 1), rect.size.y, false, crops[0].get_format())
		board.fill(Color(0.1, 0.1, 0.1))
		for i in crops.size():
			board.blit_rect(crops[i], Rect2i(Vector2i.ZERO, rect.size), Vector2i(i * (rect.size.x + gap), 0))
		board.save_png("%s/%s_board.png" % [out, enemy_id])
	quit()
