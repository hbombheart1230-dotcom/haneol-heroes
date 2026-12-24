extends SceneTree
## 세종 겨눔 규칙 견주기 영상 (12-24 27.1): 같은 씨·같은 손(가까운 적에게서 물러나며 계속 탭)으로 한 규칙을 찍는다. 앞뒤 커밋을 나란히 붙인다.
## 가는 흰 선 = 지금 겨눈 적, 주황 고리 = 가장 가까운 적 (보기 도움, 게임엔 없음). 줄: [aim] 틀 겨눈-적-거리 가장-가까운-거리 졸병인가.
## godot --path . --resolution 540x960 --fixed-fps 30 -s res://tools/shots/aim_rule_clip.gd -- <출력 폴더> [on|off] [영웅=sejong] [초=14]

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
	var secs := float(a[3]) if a.size() > 3 else 14.0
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
	var grunt := load("res://data/enemies/waegun_soldier.tres") as EnemyData
	var o := p.global_position
	var at := [Vector2(0, -330), Vector2(-170, -420), Vector2(180, -400), Vector2(60, -520), Vector2(-80, -560), Vector2(260, -250), Vector2(-280, -200)]
	for v: Vector2 in at:
		_foe(sp, grunt, o + v, 26)
	var guide := Guide.new()
	guide.z_index = 50
	p.get_parent().add_child(guide)
	var c := p.get_node("SkillCaster") as SkillCaster
	var aa := c.auto_attack()
	var big: Enemy = null
	var times := PackedStringArray()
	for f in int(secs * FPS):
		if f == 7 * FPS:  # 뒤에 큰 적 하나
			big = _foe(sp, load("res://data/enemies/waegun_elite.tres") as EnemyData, p.global_position + Vector2(-60, -430), 400)
		if f % (2 * FPS) == 0 and f > 0:
			_foe(sp, grunt, p.global_position + Vector2(randf_range(-260, 260), -430), 26)
		var near := Targeting.nearest(aa.enemies(), p.global_position, 2000.0)
		var off := near.global_position - p.global_position if near else Vector2.UP * 999.0
		p.set_move_input(-off.normalized().lerp(Vector2(0, 0.4), 0.35) if off.length() < 210.0 else Vector2.ZERO)
		if f % 5 == 0:
			c.combo_tap()
		var aim := RangedAim.target(aa, aa.enemies(), 1100.0)
		guide.from = p.global_position
		guide.aim = aim
		guide.near = near
		guide.queue_redraw()
		print("[aim] %d %.0f %.0f %d" % [f, aim.global_position.distance_to(p.global_position) if aim else -1.0, off.length(),
			int(aim is Enemy and AimKeep.rank(aim as Enemy) == 0)])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
		times.append(str(int(f * 1000.0 / FPS)))
		await process_frame
	var t := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	t.store_string("\n".join(times))
	t.close()
	GameTime.clock = Callable()
	quit()


func _foe(sp: EnemySpawner, d: EnemyData, at: Vector2, hp: int) -> Enemy:
	var e := sp.spawn_at(d, at)
	if e:
		e.health.max = hp
		e.health.current = hp
	return e
