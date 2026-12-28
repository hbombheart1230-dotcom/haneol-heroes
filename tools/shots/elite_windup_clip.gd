extends SceneTree
## 정예·중장 예비동작 전/후 (36): 제 전장 진짜 main에서 졸병 무리 속의 적 하나가 가진 공격을 차례로 친다. 화면은 게임 크기 그대로.
## 같은 도구를 두 판에서 돌려 나란히 붙인다. --resolution 540x960 --fixed-fps 60
## -s res://tools/shots/elite_windup_clip.gd -- <출력> <무대> <영웅> <적> <졸병> [공격 수]
##   → <출력>/k_%03d.jpg, 줄마다 [windup] 틀 공격 상태 남은초 동작 칸

const GAP := 26  # 공격 사이 틀

var p: Player
var main: Node
var home := Vector2.ZERO
var _n := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	VfxRng.seed_for_test(5)
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	SkillGrowthData.mode = 0
	DirAccess.make_dir_recursive_absolute(a[0])
	main = await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 240:
		await _tick()
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	p = main.get_node("Player") as Player
	p.health.max = 999999
	sp.active = false
	sp.difficulty_mode = 0
	p.set_physics_process(false)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	var empty: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):
		(h as StageHazards).setup(empty)
	home = p.global_position
	var grunts: Array[Enemy] = []
	var gd := (load("res://data/enemies/%s.tres" % a[4]) as EnemyData).duplicate() as EnemyData
	gd.xp = 0
	for i in 12:  # 앞쪽 반원에 졸병 무리 (치지 않고 서성인다)
		var g := sp.spawn_at(gd, home + Vector2.from_angle(-PI * (0.02 + 0.96 * i / 11.0)) * (150.0 + 60.0 * (i % 3)), Callable(), true)
		g.health.max = 999999
		g.health.current = 999999
		grunts.append(g)
	var d := BossDraw.apply(load("res://data/enemies/%s.tres" % a[3]) as EnemyData, 7, -1, 0, 0).duplicate() as EnemyData
	d.xp = 0
	var list: Array = []
	var most := int(a[5]) if a.size() > 5 else 3
	for side: float in [1.0, -0.35]:  # 옆에서 치는 것, 위에서 내려오며 치는 것
		var e := sp.spawn_at(d, home + Vector2(190.0 * side, -60), Callable(), true)
		e.ai_seed = 2  # 늦게 치기 추첨이 실행마다 같게 (전후 견줌)
		e.health.max = 999999
		e.health.current = 999999
		list = e.attack.patterns.duplicate() if e.attack.patterns.size() > 0 else [e.attack.data]
		for k in mini(list.size(), most):
			await _strike(e, list[k], side, grunts, k)
		e.queue_free()
	quit()


func _strike(e: Enemy, q: EnemyAttackData, side: float, grunts: Array[Enemy], k: int) -> void:
	var far := maxf(q.min_range + 40.0, 260.0) if q.kind == EnemyAttackData.Kind.CHARGE else 130.0
	var at := home + (Vector2(far, -10) if side > 0.0 else Vector2(far * 0.35, -far * 0.94))
	for i in GAP:
		e.global_position = at
		e.velocity = Vector2.ZERO
		e.attack.hold(0.3)
		await _step(e, q, grunts, k, i > GAP - 14)
	e.attack.cancel()
	e.attack.data = q
	e.attack.hold_left = 0.0
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, p)
	EnemyActions.on_windup(e)
	var after := 0
	for i in 180:
		await _step(e, q, grunts, k, true)
		after += 0 if e.attack.state == EnemyAttack.State.WINDUP and after == 0 else 1
		if after > 30:
			break
	e.attack.cancel()


func _step(e: Enemy, q: EnemyAttackData, grunts: Array[Enemy], k: int, save: bool) -> void:
	for g in grunts:
		if is_instance_valid(g) and g.attack:
			g.attack.hold(0.3)
	await _tick()
	if not save:
		return
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_jpg("%s/k_%03d.jpg" % [OS.get_cmdline_user_args()[0], _n], 0.9)
	var rig := EnemySprite3D.rig_of(e)
	print("[windup] %d %d %s st=%d left=%.3f %s %d %s" % [_n, k, q.move_name.replace(" ", "_") if q.move_name != "" else "-", e.attack.state,
		minf(e.attack.strike_left(), 9.0), e.sprite_anim, e.sprite.frame, "%s %.2f" % [rig.body_anim(), rig.last_seek()] if rig else "-"])
	_n += 1


func _tick() -> void:
	if main.is_choosing():
		main.seal_choice.pick(0)
		paused = false
	if p:
		p.global_position = home
		p.health.current = p.health.max
	await process_frame
