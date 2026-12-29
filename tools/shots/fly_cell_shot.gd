extends SceneTree
## 날아가는 동작의 3D 칸 카메라 올리기(FlyCell) 끔·켬 견줌: 진짜 무대에서 적 하나씩 영웅 네 쪽에 세우고 "크게 날리기"를 건다.
## 칸 네 변에 닿은 화소 (truth/edge.csv, 0 = 안 잘림) + 칸 위까지 다 들어오게 오린 화면 (<적>_<off|on>_<쪽>_<칸>.png, cell_ = 3D 칸 그대로).
## capture.yml: script=res://tools/shots/fly_cell_shot.gd args="{OUT} <적+적…> <무대> <영웅>" fixed_fps=60 resolution=1080x1920
## 틀 시간: args="{OUT} <적+적+적> <무대> <영웅> time" → 셋이 한 틀에 함께 뜰 때 틀마다 걸린 ms (truth/time.csv)

const LIMIT_MSEC := 1500000  # 도구가 멎으면 이때 끝낸다
const CROP := Vector2(400, 480)  # 판 px
const LIFT := 130.0  # 오린 네모의 가운데를 발에서 이만큼 위로
const FAR := 130.0
const TRIALS := 60
const WATCH := 50

var _main: Node
var _sp: EnemySpawner
var _hero: Player


func _initialize() -> void:
	_run()


func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() > LIMIT_MSEC:
		print("[fly] 시간 넘김")
		return true
	return false


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_fly_%d.cfg" % OS.get_process_id()
	_main = await ShotStage.open(self, StringName(a[2]), StringName(a[3]))
	_sp = _main.get_node("EnemySpawner")
	_hero = _main.get_node("Player")
	_hero.grant_invulnerability(9999.0)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := _hero.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	for c in _sp.get_children():
		if c is Enemy:
			c.free()
	for k in 600:
		await process_frame
		if k > 40 and not TellUnderUi.banner_holding() and not SetPieceHush.holding():
			break
	DirAccess.make_dir_recursive_absolute(a[0] + "/truth")
	var ids := a[1].split("+")
	if a.size() > 4 and a[4] == "time":
		await _time(a[0], ids)
	else:
		await _look(a[0], ids)
	quit()


func _look(out: String, ids: PackedStringArray) -> void:
	var rows := PackedStringArray(["foe,mode,side,frame,clip,edge"])
	for id in ids:
		for mode: String in ["off", "on"]:
			for side in 4:
				var e := _spawn(id, Vector2.RIGHT.rotated(side * TAU / 4.0) * FAR)
				var rig := EnemySprite3D.rig_of(e)
				var d: Live3DHeroData = rig.data
				var full := d.fly_raise
				d.fly_raise = full if mode == "on" else 0.0
				for i in 30:
					await process_frame
				_push([e])
				for n in 30:
					await process_frame
					await RenderingServer.frame_post_draw
					if n % 3 != 0 and n < 18:
						continue
					rows.append("%s,%s,%d,%d,%s,%d" % [id, mode, side, n, rig.body_anim(), _edge(rig.texture().get_image())])
					if n in [0, 12, 21]:
						var tag := "%s_%s_%d_%02d.png" % [id, mode, side, n]
						_crop(e).save_png(out + "/" + tag)
						if side % 2 == 0:
							rig.texture().get_image().save_png(out + "/cell_" + tag)
				d.fly_raise = full
				e.queue_free()
				await process_frame
	_write(out + "/truth/edge.csv", rows)


## 끔·켬을 번갈아: 셋을 한 틀에 날리고 그 뒤 WATCH 틀의 걸린 시간 (카메라가 오르는 틀과 되돌아오는 틀이 다 든다).
func _time(out: String, ids: PackedStringArray) -> void:
	var foes: Array[Enemy] = []
	var wide := {}
	for i in ids.size():
		var e := _spawn(ids[i], Vector2.RIGHT.rotated(i * TAU / ids.size()) * FAR)
		foes.append(e)
		var d: Live3DHeroData = EnemySprite3D.rig_of(e).data
		wide[d] = d.fly_raise
	var rows := PackedStringArray(["trial,mode,frame,ms,flying,wide"])
	for t in TRIALS:
		var on := t % 2 == 1
		for d: Live3DHeroData in wide:
			d.fly_raise = wide[d] if on else 0.0
		for i in foes.size():
			foes[i].attack.cancel()
			foes[i].attack.hold(9999.0)
			foes[i].global_position = _hero.global_position + Vector2.RIGHT.rotated(i * TAU / foes.size()) * FAR
		for i in 20:
			await process_frame
		_push(foes)
		var was := Time.get_ticks_usec()
		for n in WATCH:
			await process_frame
			var now := Time.get_ticks_usec()
			var flying := foes.filter(func(e: Enemy) -> bool: return EnemySprite3D.rig_of(e).body_anim() == FlyCell.KEY).size()
			var broad := foes.filter(func(e: Enemy) -> bool: return e.has_meta(FlyCell.UP)).size()
			rows.append("%d,%s,%d,%.3f,%d,%d" % [t, "on" if on else "off", n, (now - was) / 1000.0, flying, broad])
			was = now
	var e0 := foes[0]
	var rig := EnemySprite3D.rig_of(e0)
	var at := Time.get_ticks_usec()
	for i in 100:
		FlyCell.fit(e0, rig, 1.0 if i % 2 == 0 else 0.0)
	print("[fly] fit 한 번 %.3fms (CPU만, 그리기 빼고)" % ((Time.get_ticks_usec() - at) / 100000.0))
	_write(out + "/truth/time.csv", rows)


func _spawn(id: String, off: Vector2) -> Enemy:
	var e := _sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, _hero.global_position + off)
	e.move_speed = 0.0
	e.health.max = 999999
	e.health.current = 999999
	e.attack.hold(9999.0)
	return e


func _push(foes: Array[Enemy]) -> void:
	for e in foes:
		e.attack.cancel()
		e.attack.hold(9999.0)
		if e.poise:
			e.poise.armor = 0.0  # 정예는 갑옷이 깨져 있을 때만 밀린다 (EnemyPoise.knockback_mult)
		ComboSteps.launch(e, _hero.global_position.direction_to(e.global_position), 120.0)


func _crop(e: Enemy) -> Image:
	var img := root.get_texture().get_image()
	var k := Vector2(img.get_size()) / root.get_visible_rect().size
	var c := e.get_global_transform_with_canvas()
	var half := CROP * 0.5 * c.get_scale().x
	return img.get_region(Rect2i((c * Vector2(0.0, -LIFT) - half) * k, half * 2.0 * k).intersection(Rect2i(Vector2i.ZERO, img.get_size())))


func _edge(img: Image) -> int:
	var s := img.get_size()
	var hits := 0
	for x in s.x:
		hits += int(img.get_pixel(x, 0).a > 0.2) + int(img.get_pixel(x, s.y - 1).a > 0.2)
	for y in s.y:
		hits += int(img.get_pixel(0, y).a > 0.2) + int(img.get_pixel(s.x - 1, y).a > 0.2)
	return hits


func _write(path: String, rows: PackedStringArray) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	f.close()
