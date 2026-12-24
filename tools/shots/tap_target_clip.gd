extends SceneTree
## 적을 찍어 겨눔 고르기 영상 (TapTarget, 28 시안): 진짜 터치 이벤트로 두드린다. 동그라미 = 손가락 (게임엔 없음).
## 0~3초 아래 빈 땅 연타 (그 밑으로 졸병이 지나감) → 3초 먼 정예를 찍고 그 자리 연타 → 6초 옆 졸병을 찍음 → 9초 다시 아래에서 연타, 대장을 찍음.
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/tap_target_clip.gd -- <출력 폴더>

const FPS := 60.0
var _tick := 0


class Finger extends Control:
	var at := Vector2(-999, -999)
	var down := false

	func _draw() -> void:
		draw_circle(at, 26.0 if down else 32.0, Color(1, 1, 1, 0.5 if down else 0.22))
		draw_arc(at, 34.0, 0, TAU, 40, Color(0, 0, 0, 0.6), 2.0, true)


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/tap_clip_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, &"gyeongbokgung_1433", &"sejong")
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(99999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	for i in 200:
		await process_frame
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var o := p.global_position
	var front := _foe(sp, "waegun_soldier", o + Vector2(20, -170))
	var side := _foe(sp, "waegun_soldier", o + Vector2(170, -60))
	var elite := _foe(sp, "waegun_elite", o + Vector2(-140, -330))
	var walker := _foe(sp, "waegun_soldier", o + Vector2(320, 260))
	var boss: Enemy = null
	var layer := CanvasLayer.new()
	layer.layer = 95
	var finger := Finger.new()
	layer.add_child(finger)
	root.add_child(layer)
	var times := PackedStringArray()
	var aa := p.get_node("AutoAttack") as AutoAttack
	var spot := Vector2.ZERO
	for f in int(12.0 * FPS):
		var t := f / FPS
		walker.global_position = o + Vector2(320.0 - fmod(t, 4.0) * 160.0, 260)
		if f == int(8.5 * FPS):
			boss = _foe(sp, "waegun_commander", p.global_position + Vector2(60, -360))
		for q: Array in [[front, Vector2(20, -170)], [side, Vector2(190, -90)], [elite, Vector2(-140, -330)]]:
			(q[0] as Enemy).global_position = o + q[1]
		if boss:
			boss.global_position = o + Vector2(110, -380)
		p.global_position = o  # 자리를 붙들어 겨눔만 보이게
		var to_screen := root.get_canvas_transform()
		if t < 3.0 or (t >= 8.5 and t < 9.6):
			spot = to_screen * (o + Vector2(10, 260))
		elif f == int(3.0 * FPS):
			spot = to_screen * (elite.global_position + Vector2(0, -40))
		elif f == int(6.0 * FPS):
			spot = to_screen * (side.global_position + Vector2(0, -30))
		elif f == int(9.6 * FPS):
			spot = to_screen * (boss.global_position + Vector2(0, -60))
		var k := f % 11
		if k == 0:  # 느린 촬영 기계에서 실제 시각으로 '꾹'이 되지 않게 누름·뗌을 한 틀에
			_touch(spot, true)
			_touch(spot, false)
		finger.at = spot
		finger.down = k < 4
		finger.queue_redraw()
		var aim := RangedAim.target(aa, aa.enemies(), 1100.0) as Enemy
		if f % 20 == 0:
			print("[tap] %.1f %s" % [t, aim.data.id if aim else "-"])
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, f])
		times.append(str(int(f * 1000.0 / FPS)))
		await process_frame
	var tf := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	tf.store_string("\n".join(times))
	tf.close()
	quit()


func _touch(at: Vector2, down: bool) -> void:
	var ev := InputEventScreenTouch.new()
	ev.position = root.get_final_transform() * at
	ev.pressed = down
	root.push_input(ev)


func _foe(sp: EnemySpawner, id: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.speed_mult = 0.0
	e.health.max = 999999
	e.health.current = 999999
	if e.attack:
		e.attack.hold(9999.0)
	return e
