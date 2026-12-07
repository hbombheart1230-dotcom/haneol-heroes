extends SceneTree
## 등 뒤 예고 알림 미리보기 (12-07 시험): 한산, 순신이 아래를 보고 선 채 — 등 뒤(위) 조총병 둘과 앞(아래) 조총병 하나가
## 차례로 예고를 시작한다. 프레임마다 찍어 gif 재료로. style 0(끔)·1·2·3을 같은 장면으로 비교.
## godot --path . --resolution 720x1280 -s res://tools/shots/behind_tell_shot.gd -- <out 폴더> <style>
## 나오는 것: f_000.png… (영웅 둘레), 그리기 수 한 줄 [behind-draws].

const FRAMES := 40
const STARTS := [4, 10, 7]  # 뒤 왼쪽, 뒤 오른쪽, 앞 — 몇 번째 프레임에 예고 시작

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var out: String = args[0]
	var style := int(args[1]) if args.size() > 1 else 0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	await _wait(5.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for n in get_nodes_in_group(Enemy.GROUP):
		(n as Node).queue_free()
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	var aa := p.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 160)
	ShotStage.move_hero(main, spot)
	var cue := main.hud.get_node("BehindTell") as BehindTell
	cue.data = cue.data.duplicate() as BehindTellData
	cue.data.style = style
	await _wait(0.4)
	var gunner := load("res://data/enemies/waegun_gunner.tres") as EnemyData
	var es: Array[Enemy] = []
	for at in [Vector2(-170, -190), Vector2(180, -150), Vector2(40, 230)]:
		var e := sp.spawn_at(gunner, spot + at)
		e.attack.hold_left = 99.0  # 도구가 정한 때에만 겨눈다
		es.append(e)
	for i in 20:
		p.global_position = spot
		p.facing = Vector2.DOWN
		await process_frame
	p.process_mode = Node.PROCESS_MODE_DISABLED  # 보는 방향(아래) 고정
	var draws := 0
	var xf := main.get_viewport().get_canvas_transform()
	for f in FRAMES:
		for k in es.size():
			if f == STARTS[k]:
				es[k].attack.hold_left = 0.0
				es[k].attack.begin_windup(es[k].global_position, p)
		await RenderingServer.frame_post_draw
		if OS.has_environment("BT_DEBUG"):
			print("f%d shown %d vis %s hud %s size %s xf %s" % [f, cue.shown.size(), cue.is_visible_in_tree(), main.hud.visible, cue.size, cue.get_viewport().get_canvas_transform() * p.global_position])
		draws += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var img := root.get_texture().get_image()
		var k2 := img.get_height() / main.get_viewport().get_visible_rect().size.y
		var c := (xf * spot) * k2
		var r := Rect2i(Vector2i(c) - Vector2i(int(260 * k2), int(330 * k2)), Vector2i(int(520 * k2), int(560 * k2))).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		img.get_region(r).save_png(out.path_join("f_%03d.png" % f))
	print("[behind-draws] style %d draws_avg %.1f" % [style, draws / float(FRAMES)])
	quit()


func _wait(s: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < s * 1000.0:
		await process_frame
