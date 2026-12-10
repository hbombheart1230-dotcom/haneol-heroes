extends SceneTree
## 광개토 2번 벽력돌파 끌어모으기 화면: 실제 main (광개토 · 만주)에서 잡몹 여섯을 길 둘레에, 하나를 길 위에 세우고 오른쪽으로 내닫는다
## (광개토는 dash_auto: 내닫기가 적에 닿으면 벽력돌파가 저절로 나간다).
## 찍는 때: 끌리는 먹선 (나간 직후), 천둥 (delay 뒤), 단단해짐 금테 (천둥 뒤). <출력>/gather_<이름>.png
## godot --path . --resolution 720x1280 -s res://tools/shots/gather_shot.gd -- <출력 폴더 절대 경로> [테두리 색 hex, 이름 뒤에 붙음]

var out_dir := ""
var _suffix := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	out_dir = args[0]
	if args.size() > 1:  # 단단해짐 테두리 색 비교 (실행 동안만, 파일은 안 바꾼다)
		(load("res://data/heroes/gwanggaeto.tres").kit.dash as ThunderTrailSkill).brace_rim_color = Color(args[1])
		_suffix = "_" + args[1]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"  # 사용자 설정을 건드리지 않게
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = &"manchuria_395"
	GameSettings.hero_id = &"gwanggaeto"
	GameSettings.hero_stages = {&"gwanggaeto": &"manchuria_395"}
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	GameSettings.save_settings()  # main이 설정 파일을 다시 읽어도 이 무대·영웅으로
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await _wait(0.1)
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	spawner.active = false
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	await _wait(4.6)  # 무대 제목 띠가 사라질 때까지
	for h in main.find_children("*", "Hud", true, false):  # 무대 제목·첫 물결 띠는 화면 가운데를 가린다: 찍는 동안 비운다
		(h as Hud).hold_stage_title = true
		(h as Hud)._wave_banner = WaveBanner.new()
	var soldier: EnemyData = load("res://data/enemies/chaser.tres")
	var start := player.global_position + Vector2(-160, 0)
	player.global_position = start
	var foes: Array[Enemy] = []
	for i in 6:  # 길 (start → start + 320) 위아래로 90~160px
		var at := start + Vector2(40 + 50 * i, (90.0 + 14.0 * i) * (1 if i % 2 == 0 else -1))
		var e := spawner.spawn_at(soldier, at)
		e.health.max = 99999
		e.health.current = 99999
		e.attack._cooldown = 999.0 if e.attack else 0.0
		foes.append(e)
	var mark := spawner.spawn_at(soldier, start + Vector2(170, 0))  # 길 위: 내닫기가 닿아 기술이 나간다
	mark.health.max = 99999
	mark.health.current = 99999
	player.request_dash(Vector2.RIGHT)
	for i in 40:  # 기술이 나갈 때까지 (최대 0.67초)
		await physics_frame
		if player.brace.active():
			break
	await _wait(0.1)
	await _shot("pull_lines")
	await _wait(0.18)
	await _shot("thunder")
	await _wait(0.3)
	await _shot("brace_rim")
	_crop("brace_rim", (root.get_screen_transform() * player.get_global_transform_with_canvas()).origin)
	print("[gather-shot] brace left %.2f, foes y %s" % [player.brace.left,
		str(foes.map(func(e: Enemy) -> int: return roundi(e.global_position.y - start.y)))])
	quit()


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join("gather_" + name + _suffix + ".png"))


## 영웅 둘레 240px를 두 배로 키워 따로 저장 (금테가 작아서).
func _crop(name: String, at: Vector2) -> void:
	var img := root.get_texture().get_image()
	var r := Rect2i(Vector2i(at) - Vector2i(120, 140), Vector2i(240, 240)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	var c := img.get_region(r)
	c.resize(r.size.x * 2, r.size.y * 2)
	c.save_png(out_dir.path_join("gather_" + name + _suffix + "_zoom.png"))


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
