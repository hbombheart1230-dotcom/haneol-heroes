extends SceneTree
## 세종 겨눔 규칙 견주기 영상 (12-24 27.1): 같은 씨·같은 손(졸병이 코앞에 붙는데 물러나며 계속 탭 → 큰 적 쪽으로 밀기 → 옆으로 내닫기)으로 한 규칙을 찍는다. 앞뒤 커밋을 나란히 붙인다.
## 가는 흰 선 = 지금 겨눈 적, 주황 고리 = 가장 가까운 적 (보기 도움, 게임엔 없음). 줄: [aim] 틀 겨눈-적-거리 가장-가까운-거리 누구.
## godot --path . --resolution 540x960 --fixed-fps 30 -s res://tools/shots/aim_rule_clip.gd -- <출력 폴더> [on|off] [영웅=sejong] [초=13]

const FPS := 30
var _tick := 0


class Guide extends Node2D:
	var from := Vector2.ZERO
	var aim: Node2D
	var near: Node2D

	func _draw() -> void:
		if is_instance_valid(aim):
			draw_line(from, aim.global_position, Color(1, 1, 1, 0.85), 3.0, true)
			draw_circle(aim.global_position, 9.0, Color(1, 1, 1, 0.9))
		if is_instance_valid(near):
			draw_arc(near.global_position, 30.0, 0, TAU, 32, Color(1.0, 0.55, 0.1, 0.9), 3.0, true)


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	AimKeepData.get_default().on = a.size() < 2 or a[1] != "off"
	var hero := StringName(a[2]) if a.size() > 2 else &"sejong"
	var secs := float(a[3]) if a.size() > 3 else 13.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/aim_rule_%d.cfg" % OS.get_process_id()
	seed(11)
	process_frame.connect(func() -> void: _tick += 1)
	GameTime.clock = func() -> int: return int(_tick * 1000.0 / FPS)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", hero)
	var p := main.get_node("Player") as Player
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	p.grant_invulnerability(99999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	for i in 200:
		await process_frame
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	seed(11)
	var o := p.global_position
	var far := _foe(sp, "waegun_soldier", o + Vector2(-20, -400))
	var chaser := _foe(sp, "waegun_soldier", o + Vector2(420, -300))
	var big: Enemy = null
	var side: Enemy = null
	var guide := Guide.new()
	guide.z_index = 50
	p.get_parent().add_child(guide)
	var c := p.get_node("SkillCaster") as SkillCaster
	var aa := c.auto_attack()
	var times := PackedStringArray()
	for f in int(secs * FPS):
		var t := f / float(FPS)
		var here := p.global_position
		# 뒤쫓는 졸병: 1.5초에 달려들어 코앞 90px에 붙어 따라온다, 6.5초에 물러났다가 8.5초에 다시 붙는다
		var on := (t > 1.5 and t < 6.5) or t > 8.5
		chaser.global_position = chaser.global_position.move_toward(here + (Vector2(45, -78) if on else Vector2(430, -430)), 14.0)
		if f == int(6.0 * FPS):
			big = _foe(sp, "waegun_elite", here + Vector2(-170, -330))
		if f == int(10.0 * FPS):
			side = _foe(sp, "waegun_soldier", here + Vector2(420, 40))
		var move := Vector2.ZERO
		if t > 2.2 and t < 5.2:
			move = Vector2(0, 0.45)  # 물러나며 던진다
		elif big and t > 7.0 and t < 7.5:
			move = (big.global_position - here).normalized() * 0.5  # 큰 적 쪽으로 민다
		elif t > 8.8 and t < 10.0:
			move = Vector2(0.1, 0.45)
		p.set_move_input(move)
		if f == int(11.0 * FPS):
			p.request_dash(Vector2.RIGHT)
		if f % 5 == 0:
			c.combo_tap()
		var near := Targeting.nearest(aa.enemies(), here, 2000.0)
		var aim := RangedAim.target(aa, aa.enemies(), 1100.0)
		guide.from = here
		guide.aim = aim
		guide.near = near
		guide.queue_redraw()
		print("[aim] %d %.0f %.0f %s" % [f, aim.global_position.distance_to(here) if aim else -1.0, near.global_position.distance_to(here) if near else -1.0,
			"far" if aim == far else ("chaser" if aim == chaser else ("big" if aim == big else ("side" if aim == side else "-")))])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
		times.append(str(int(f * 1000.0 / FPS)))
		await process_frame
	var tf := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	tf.store_string("\n".join(times))
	tf.close()
	GameTime.clock = Callable()
	quit()


func _foe(sp: EnemySpawner, id: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.speed_mult = 0.0
	e.health.max = 999999
	e.health.current = 999999
	if e.attack:
		e.attack.hold(9999.0)
	return e
