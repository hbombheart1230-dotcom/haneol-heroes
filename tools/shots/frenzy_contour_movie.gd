extends SceneTree
## 광폭 붓 기운 견주기 영상 (12-22 시마즈 시안): 광폭 대장이 가만히(2초) → 영웅을 따라 걷기(3초) → 평타 두 번(3초). 영웅은 치지 않는다.
## 졸병·정예는 지운다 (몸 둘레만 보이게). 60장/초, 대장 둘레를 원본 크기로 잘라 담는다.
## HH_CONTOUR=none|on --fixed-fps 60 --resolution 720x1280 -s res://tools/shots/frenzy_contour_movie.gd -- <출력 폴더>

const DIR := "res://data/vfx/element/frenzy/"
const BOX := Vector2i(420, 460)

var _set: BossElementSet
var _img := 0
var _lines := PackedStringArray()
var _out := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	_out = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(_out + "/f")
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	VfxRng.seed_for_test(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	var which := OS.get_environment("HH_CONTOUR")
	_set = load("res://data/vfx/element/shimazu_fire.tres")
	_set.frenzy.contour = null if which == "none" else load(DIR + "contour_ember.tres")
	var main: Node = await ShotStage.open(self, &"noryang_1598", &"yi_sun_sin")
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.remove_meta(BossBigBeat.META)  # 필살 없이 (몸 둘레만)
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	e.global_position = Vector2(0, -90)
	p.global_position = Vector2(0, 90)
	for i in 240:
		await _frame(sp, e, p, false)
	e.phase_index = e.data.phases.size()
	e.health.current = int(e.health.max * 0.45)
	e.attack.cancel()  # 준비 때여야 외침이 바로 (예고 중이면 첫 타 뒤로 미뤄져 평타 장면에 겹쳤다)
	e.attack._chained = false
	BossFrenzy.check(e, 0.45)
	e.attack.hold_left = 0.0
	var tail := 0
	for i in 1200:  # 외침이 끝나고 고리도 사라질 때까지
		await _frame(sp, e, p, false)
		tail = 0 if BossFrenzyRoar.roaring(e) or e.has_meta(BossFrenzy.PENDING) else tail + 1
		if tail > 80:
			break
	for n in get_nodes_in_group(StageHazards.GROUP):
		n.queue_free()
	sp.active = false
	print("[contour-movie] %s frenzy %s roaring %s" % [which, BossFrenzy.on(e), BossFrenzyRoar.roaring(e)])
	p.global_position = e.global_position + Vector2(0, 150)
	for i in 120:  # 가만히
		e.attack.hold_left = 9.0
		e.global_position = Vector2(0, -90)
		p.global_position = Vector2(0, 110)
		await _frame(sp, e, p, true)
	for i in 180:  # 걷기: 영웅이 옆으로 달아난다
		e.attack.hold_left = 9.0
		p.set_move_input(Vector2.RIGHT if i < 90 else Vector2.LEFT)
		await _frame(sp, e, p, true)
	p.set_move_input(Vector2.ZERO)
	var a := e.attack
	var struck := a.strikes
	for i in 180:  # 평타 두 번 (부채 → 찌르기): 다른 수가 끼어들면 도로 평타로
		var want: EnemyAttackData = a.basic._swings[i / 90]
		e.remove_meta(BossBigBeat.META)  # 광폭 필살이 끼어들어 잠그지 않게
		a.remove_meta(BossBigBeat.LOCK)
		if i % 90 == 0:
			a.cancel()
			p.global_position = e.global_position + Vector2(-70, 110)
			struck = a.strikes
		if a.strikes > struck:
			if a.state != EnemyAttack.State.RECOVER:
				a.hold_left = 0.2
		else:
			if a.data != want:
				a.cancel()
				AttackSwap.basic(a, want)
			a.hold_left = 0.0
			if a.state == EnemyAttack.State.READY:  # 영상은 바로 겨눈다 (따라붙기·쉼 문을 기다리지 않게)
				a.begin_windup(e.global_position, p)
		if i % 90 == 80:
			print("[contour-movie] %s kind %d struck %d" % [want.resource_name, want.kind, a.strikes - struck])
		await _frame(sp, e, p, true)
	var f := FileAccess.open(_out + "/f/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(_lines))
	f.close()
	print("[contour-movie] %s frames %d strikes %d contour %s" % [which, _img, a.strikes, str(e.sprite.get_node_or_null(NodePath(FrenzyContour.NAME)) != null)])
	quit()


func _frame(sp: EnemySpawner, e: Enemy, p: Player, shoot: bool) -> void:
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.queue_free()
	p.grant_invulnerability(9999.0)
	e.health.current = int(e.health.max * 0.45)
	(p.get_node("AutoAttack") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if not shoot:
		await process_frame
		return
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	var at := e.get_global_transform_with_canvas().origin * Vector2(img.get_size()) / root.get_visible_rect().size - Vector2(0, 70)
	var tl := Vector2i(at) - BOX / 2
	tl = tl.clamp(Vector2i.ZERO, img.get_size() - BOX)
	img.get_region(Rect2i(tl, BOX)).save_png("%s/f/f_%03d.png" % [_out, _img])
	if _img % 24 == 12:
		img.get_region(Rect2i(tl, BOX)).save_png("%s/z_%03d.png" % [_out, _img])
	_lines.append("%d %d %d" % [_img * 1000 / 60, e.attack.state, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	_img += 1
