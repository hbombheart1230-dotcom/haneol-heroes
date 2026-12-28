extends SceneTree
## 졸병 내려찍기 앞뒤 (34, BossElementSet.troop_floor): 제 전장 진짜 main에서 같은 적이 같은 자리를 두 번 친다 — 한 번은 바닥 종류 색(앞), 한 번은 전장 원소 색(뒤).
## --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/troop_floor_shot.gd -- <출력 폴더> <무대> <영웅> <적…>
##   → <출력>/<적>_<0앞|1뒤>_<친 뒤 틀>.png (둘레 420칸), 로그 "TFLOOR <적> <앞뒤> draws <가장 많을 때>"

const FRAMES := [0, 3, 7, 12, 18, 26]
const CELL := 420


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	DirAccess.make_dir_recursive_absolute(a[0])
	var main: Node = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 240:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.health.max = 999999
	p.set_physics_process(false)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	var empty: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):
		(h as StageHazards).setup(empty)
	var el := GroundHitFx.stage.element
	var own := el.troop_floor if el else null
	for id in a.slice(3):
		for side in 2:
			if el:
				el.troop_floor = own if side == 1 else null
			for c in get_nodes_in_group(Enemy.GROUP):
				c.queue_free()
			for i in 40:
				await process_frame
			VfxRng.seed_for_test(5)
			await _one(sp, p, id, side, a[0])
	quit()


func _one(sp: EnemySpawner, p: Player, id: String, side: int, out: String) -> void:
	var home := p.global_position
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, home + Vector2(0, -130), Callable(), true)
	if e == null:
		print("TFLOOR %s none" % id)
		return
	e.health.max = 999999
	var hit: EnemyAttackData = null
	for q: EnemyAttackData in e.attack.patterns + [e.attack.data]:
		if q and q.kind == EnemyAttackData.Kind.SLAM and hit == null:
			hit = q
	if hit == null:
		print("TFLOOR %s no slam" % id)
		return
	for i in 14:
		e.attack.hold(0.3)
		await process_frame
	e.attack.cancel()
	e.attack.data = hit
	e.attack.hold_left = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.on_windup(e)
	var at := e.attack.target_point
	var n := TroopHitFx.strike_count
	for i in 300:
		p.health.current = p.health.max
		await process_frame
		if TroopHitFx.strike_count != n:
			break
	var draws := 0
	for f in FRAMES[-1] + 1:
		await RenderingServer.frame_post_draw
		draws = maxi(draws, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)))
		if f in FRAMES:
			var img := root.get_texture().get_image()
			var c := Vector2i(root.get_canvas_transform() * at * Vector2(root.size) / root.get_visible_rect().size)
			c = (c - Vector2i.ONE * (CELL / 2)).clamp(Vector2i.ZERO, img.get_size() - Vector2i.ONE * CELL)
			img.get_region(Rect2i(c, Vector2i.ONE * CELL)).save_png("%s/%s_%d_%02d.png" % [out, id, side, f])
	print("TFLOOR %s %d draws %d" % [id, side, draws])
	if is_instance_valid(e):
		e.queue_free()
