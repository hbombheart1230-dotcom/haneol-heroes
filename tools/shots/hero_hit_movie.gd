extends SceneTree
## 맞은 영웅의 몸 영상 (12-23): 실제 main, 대장이 정해진 공격을 하나씩 치고 영웅은 서서 맞는다 (체력은 채움). 전후를 같은 장면으로 견준다.
## 새 클래스·새 칸을 쓰지 않는다 (고치기 전 커밋에서도 돈다). 장면마다 맞은 뒤 영웅 둘레를 잘라 한 장(sheet_*.png)으로, [hit-movie] 줄에
## 못 움직인 초·그리기 호출 최대를 적는다.
## godot --path . --resolution 405x720 --write-movie <out.avi> --fixed-fps 60 -s res://tools/shots/hero_hit_movie.gd -- <출력 폴더> <무대> <영웅> <장면+장면…>
##   장면 = <자료 파일>:<공격 id>:<거리 px>:<영웅이 서는 쪽 도(0 = 대장 오른쪽, 90 = 아래)>. 자료 파일은 data/ 아래 .tres 이름 (/ 대신 점)

const AT := [0, 1, 3, 5, 8, 11, 15, 19, 24, 30, 36, 44, 54, 64, 72, 80]
const CELL := 320

var player: Player
var boss: Enemy


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main := await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 60:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	sp.waves.phase = WaveRunner.Phase.BOSS
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	boss = sp.spawn_boss()
	player.health.max = 99999
	player.health.current = 99999
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var home := player.global_position
	for i in 330:
		_rest()
		await process_frame
	print("[hit-movie] scenes start at %.2f" % (Engine.get_process_frames() / 60.0))
	for s in a[3].split("+"):
		await _scene(s, a[0], home)
	quit()


func _rest() -> void:
	player.health.current = player.health.max
	boss.health.current = boss.health.max
	boss.attack.hold(0.5)
	player.set_move_input(Vector2.ZERO)


static func _find(path: String, id: String) -> EnemyAttackData:
	var todo: Array = [load(path)]
	var seen := {}
	while not todo.is_empty():
		var r: Resource = todo.pop_front()
		if r == null or seen.has(r) or seen.size() > 3000:
			continue
		seen[r] = true
		if r is EnemyAttackData and (r.resource_scene_unique_id == id or r.resource_name == id):
			return r
		for p in r.get_property_list():
			if p["usage"] & PROPERTY_USAGE_STORAGE:
				var v: Variant = r.get(p["name"])
				for x in (v if v is Array else ((v as Dictionary).values() if v is Dictionary else [v])):
					if x is Resource and not x is Texture2D and not x is Script:
						todo.append(x)
	return null


func _scene(spec: String, out: String, home: Vector2) -> void:
	var f := spec.split(":")
	var atk := _find("res://data/%s.tres" % f[0].replace(".", "/"), f[1])
	if atk == null:
		print("[hit-movie] no attack ", spec)
		return
	atk = atk.duplicate() as EnemyAttackData
	atk.follow_up = null
	atk.commit = null
	atk.level_up = null
	atk.spawn_on_strike = null
	atk.marks = null
	atk.leap = false
	var off := Vector2.from_angle(deg_to_rad(float(f[3]))) * float(f[2])
	player.knock.stop()
	player.global_position = home
	boss.global_position = home - off
	for i in 50:
		_rest()
		boss.global_position = home - off
		await process_frame
	boss.attack.cancel()
	boss.attack.set_patterns([atk])
	boss.attack.hold_left = 0.0
	boss.attack._rest_hold = 0.0
	boss.attack._cooldown = 0.0
	boss.attack.data = atk
	boss.attack.begin_windup(boss.global_position, player)
	var strikes := boss.attack.strikes
	var t := 0
	while boss.attack.strikes == strikes and t < 240:
		boss.global_position = home - off
		player.global_position = home
		player.health.current = player.health.max
		await process_frame
		t += 1
	var sheet := Image.create(CELL * 8, CELL * 2, false, Image.FORMAT_RGBA8)
	var n := 0
	var away := 0
	var draws := 0
	var start := player.global_position
	var far := Vector2.ZERO
	for i in 130:
		_rest()
		if player.knock.active():
			away += 1
			far = player.global_position - start
		draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if n < AT.size() and i >= AT[n]:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var c := Vector2i(player.get_global_transform_with_canvas().origin * Vector2(img.get_size()) / root.get_visible_rect().size) - Vector2i(CELL / 2, CELL * 7 / 10)
			c = c.clamp(Vector2i.ZERO, img.get_size() - Vector2i(CELL, CELL))
			sheet.blit_rect(img, Rect2i(c, Vector2i(CELL, CELL)), Vector2i((n % 8) * CELL, (n / 8) * CELL))
			n += 1
		await process_frame
	sheet.save_png("%s/sheet_%s_%s.png" % [out, f[1], f[3]])
	print("[hit-movie] %s struck_after %d frames | no_control %.2fs moved %s | draws max %d | last at %.2f" % [spec, t, away / 60.0, far.round(), draws, Engine.get_process_frames() / 60.0])
