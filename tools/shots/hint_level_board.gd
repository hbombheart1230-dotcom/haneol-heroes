extends SceneTree
## 난이도마다 안내의 양 한 판 (HintRule 12-24): 줄 = 보통·어려움·지옥, 칸 = 처음 0.5초 | 다음 0.5초 | 다음 1.15초 (와키 쇠사슬) 또는 처음 | 다음 (모용희 필살).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/hint_level_board.gd -- <out.png> <waki|murong>
## 줄: HBOARD

const CELL := Vector2i(360, 640)
var _board: Image


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var waki := a[1] == "waki"
	root.size = Vector2i(720, 1280)
	_board = Image.create(CELL.x * (3 if waki else 2), CELL.y * 3, false, Image.FORMAT_RGB8)
	for mode in 3:
		SkillGrowthData.mode = mode
		GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), mode]
		seed(7)
		var main: Node = await ShotStage.open(self, &"hansan_1592" if waki else &"yodong_402", &"yi_sun_sin")
		for i in 120:
			await process_frame
		var sp := main.get_node("EnemySpawner") as EnemySpawner
		var p := main.get_node("Player") as Player
		for x in sp.get_children():
			if x is Enemy:
				x.free()
		sp.waves.phase = WaveRunner.Phase.BOSS
		sp.active = true
		sp.difficulty_mode = mode
		var e := sp.spawn_boss()
		for i in 240:
			_keep(main, e, p)
			await process_frame
		GameSettings.hints_seen = PackedStringArray()
		if waki:
			await _chain(main, e, p, mode)
		else:
			await _pilsal(main, e, p, mode)
		main.queue_free()
		for i in 5:
			await process_frame
	_board.save_png(a[0])
	quit()


func _keep(main: Node, e: Enemy, p: Player) -> void:
	if main.call("is_choosing"):
		(main.get("seal_choice") as SealChoice).pick(0)
	p.health.current = p.health.max
	e.health.current = e.health.max
	for x in e.get_parent().get_children():
		if x is Enemy and x != e and not x.is_in_group(BossPilsalAnswer.GROUP):
			x.queue_free()


## 사슬에 두 번 걸린다: 처음 0.5초 | 다음 0.5초 · 1.15초 (보통은 0.9초에 풀려 마지막 칸은 0.8초).
func _chain(main: Node, e: Enemy, p: Player, mode: int) -> void:
	var hit: EnemyAttackData = null
	for d in e.attack.patterns:
		if d.debuff:
			hit = d
	var late := 48 if mode == 0 else 69
	for turn in 2:
		p.cc_guard = CcGuard.new()
		var held := 0
		for f in 1800:
			_keep(main, e, p)
			var at := e.attack
			if BossDebuff.of(e):
				held += 1
				if held == 30:
					await _snap(turn, mode)
				elif held == late and turn == 1:
					await _snap(2, mode)
					break
			elif held > 0:
				break
			elif at.state == EnemyAttack.State.READY and not at.is_chaining() and not e.is_stunned():
				p.global_position = e.global_position + Vector2(0, 340)
				at.last_kind = -1
				AttackSwap.to(at, hit)
				at.hold_left = 0.0
				at._cooldown = 0.0
			await process_frame
		print("HBOARD waki mode %d turn %d held %d seen %s" % [mode, turn, held, GameSettings.hints_seen])
		BossDebuff.clear(e)
		for i in 60:
			_keep(main, e, p)
			await process_frame


## 큰 필살을 두 번 건다: 처음 | 다음 ('꺾어라!'가 지나간 1.4초 뒤).
func _pilsal(main: Node, e: Enemy, p: Player, mode: int) -> void:
	var bb := BossBigBeat.of(e)
	for turn in 2:
		var since := -1
		for f in 3600:
			_keep(main, e, p)
			if since >= 0:
				since += 1
				if since == 84:
					await _snap(turn, mode)
				if not BossPilsalAnswer.answering(e) and bb.state == BossBigBeat.State.WAIT:
					break
			elif BossPilsalAnswer.answering(e) and not e.has_meta(BossPilsalAnswer.SMALL):
				since = 0
			elif bb.state == BossBigBeat.State.WAIT:
				e.set_meta(BossBigBeat.COUNT, 0)
				bb.clock.pending = true
				bb.left = 0.0
			await process_frame
		print("HBOARD murong mode %d turn %d since %d seen %s" % [mode, turn, since, GameSettings.hints_seen])


func _snap(col: int, row: int) -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	img.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_board.blit_rect(img, Rect2i(Vector2i.ZERO, CELL), Vector2i(col, row) * CELL)
