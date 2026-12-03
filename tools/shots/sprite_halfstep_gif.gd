extends SceneTree
## 잡몹 그림 고르기 전후 비교 움짤: 같은 움직임(빙 돌아 걷기 → 예고 → 되돌림 → 맞음)을 왼쪽은 매 걸음(update),
## 오른쪽은 두 걸음에 한 번(tick)으로 골라 나란히 찍는다. 물리 걸음 하나에 한 장. 프레임 f_000.png…와 times.txt.
## godot --path . --resolution 720x1280 -s res://tools/shots/sprite_halfstep_gif.gd -- <out 폴더>

const IDS := ["jurchen_soldier", "waegun_soldier", "cc_mouse"]
const FRAMES := 270


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	Engine.max_physics_steps_per_frame = 1  # 그림 한 장 = 물리 한 걸음 (느린 러너에서도 걸러 찍지 않게)
	await process_frame
	var bg := TextureRect.new()  # 실제 전장 바닥 (장면 없이 몸만 뜨면 그림 검사에 걸림)
	bg.texture = load("res://assets/backgrounds/hansan_1592.png") as Texture2D
	bg.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	for side in 2:
		var label := Label.new()
		label.text = "전: 매 걸음" if side == 0 else "후: 두 걸음"
		label.add_theme_font_size_override("font_size", 40)
		label.add_theme_color_override("font_color", Color.WHITE)
		label.add_theme_color_override("font_outline_color", Color.BLACK)
		label.add_theme_constant_override("outline_size", 10)
		label.position = Vector2(80 + 360 * side, 40)
		root.add_child(label)
	var pairs: Array = []  # [적, 두 걸음?, 줄, 과녁]
	for row in IDS.size():
		for side in 2:
			var e: Enemy = load("res://scenes/enemy.tscn").instantiate()
			e.data = load("res://data/enemies/%s.tres" % IDS[row]) as EnemyData
			var goal := Node2D.new()
			root.add_child(goal)
			root.add_child(e)
			e.set_physics_process(false)
			e.target = goal
			e.scale = Vector2.ONE * 1.8
			e.self_modulate.a = 0.0  # 예고 줄·체력 띠(적의 _draw)는 비교에서 뺀다: 몸 그림만
			pairs.append([e, side == 1, row, goal])
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var dt := 1.0 / 60.0
	for i in FRAMES:
		await physics_frame
		var t := i * dt
		var busy := t >= 2.0 and t < 3.2
		for p in pairs:
			var e: Enemy = p[0]
			var home := Vector2(180 + 360 * int(p[1]), 420 + 340 * int(p[2]))  # 위 글자와 겹치지 않게
			var around := Vector2.from_angle((2.0 if busy else t) * 2.4) * Vector2(80, 60)
			var at := home + around
			e.velocity = Vector2.ZERO if busy else Vector2.from_angle(t * 2.4 + PI * 0.5) * 140.0
			e.global_position = at
			(p[3] as Node2D).global_position = at + (Vector2(0, 200) if busy else e.velocity)
			if i == 120:  # 예고 시작
				e.attack.state = EnemyAttack.State.WINDUP
				e.attack._timer = 0.8
				e.attack.aim_dir = Vector2.DOWN
			if e.attack.state == EnemyAttack.State.WINDUP:
				e.attack._timer -= dt
				if e.attack._timer <= 0.0:
					e.attack.state = EnemyAttack.State.RECOVER
					e.attack._timer = 0.4
			elif e.attack.state == EnemyAttack.State.RECOVER:
				e.attack._timer -= dt
				if e.attack._timer <= 0.0:
					e.attack.state = EnemyAttack.State.READY
			if i == 220:  # 걷다가 맞음
				e.reaction.on_hit(5, 40, Vector2.RIGHT)
				e._flash = 0.12
				EnemySprite.start_hit(e)
			e.reaction.tick(dt)
			e._flash = maxf(e._flash - dt, 0.0)
			if p[1]:
				EnemySprite.tick(e, e.attack.is_busy())
			else:
				EnemySprite.update(e, e.attack.is_busy())
		for n in root.get_children():  # 예고 줄 따위 따로 선 그림 층은 끈다 (몸 그림만 견준다)
			if n is CanvasItem and not (n is Enemy or n is TextureRect or n is Label):
				(n as CanvasItem).visible = false
		for p in pairs:
			for c in (p[0] as Enemy).get_children():
				if c is CanvasItem and c != (p[0] as Enemy).sprite:
					(c as CanvasItem).visible = false
		await RenderingServer.frame_post_draw
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append("%d 0" % roundi(i * 1000.0 * dt))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	print("[sprite-halfstep-gif] frames %d" % shots.size())
	quit()
