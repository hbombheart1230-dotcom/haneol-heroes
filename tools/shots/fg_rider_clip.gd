extends SceneTree
## 4군 기마 중장의 효과 영상 (35): 진짜 판에서 기술을 차례로 쓰게 하고 예고부터 끝까지 두 틀에 한 장. 영웅은 제자리에서 맞는다 (체력만 크게: 무적이면 적이 안 친다).
## godot --path . --resolution 756x840 --fixed-fps 60 -s res://tools/shots/fg_rider_clip.gd -- <out 폴더> <적 id> <기술+기술…> [난이도 0~2]
## 기술 = run(달려오기만) 또는 patterns 차례 번호 또는 data/enemies/draw/sejong_saimdang_mid/<이름>. HH_RIDER_SIDE=1 이면 영웅 옆에서 온다 (아니면 위에서).
## 기술 charge = 이 적의 첫 돌진 (적 id는 +로 여럿, 차례로). 기술 뒤에 :miss = 달리는 동안 영웅이 비킴, :cut = 달리다 멈춰짐.
## 기술 pair = 물결이 흐르는 진짜 판에서 이 적이 몰이인 협공(FoePairs) 두 번 (짝 = 숲 용사), 몰이의 돌진 앞뒤만 찍는다.
## HH_STAGE = 전장 (비면 4군).
## f_000.jpg, 줄: RD <장> <기술> <상태> <맞기까지> draws <n>

var _n := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	DirAccess.make_dir_recursive_absolute(a[0])
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(7)
	VfxRng.seed_for_test(7)
	if a.size() > 3:
		SkillGrowthData.mode = int(a[3])
	var scene := load("res://scenes/main.tscn") as PackedScene  # 쥐고 있는 동안 판 설정(RunConfig)은 한 벌
	if a.size() > 3:  # 판이 서기 전에: 아직 안 열린 난이도도, 적 능력·성질·물결까지 그 단계로
		var first := scene.instantiate()
		first.run_config.difficulty_level = int(a[3])
		first.free()
	var main: Node = await ShotStage.open(self, StringName(OS.get_environment("HH_STAGE") if OS.has_environment("HH_STAGE") else "four_garrisons_1443"), &"sejong")
	var p := main.get_node("Player") as Player
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	for n: String in ["AutoAttack", "SkillCaster"]:
		var c := p.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 200:
		await process_frame
	if main.call("is_choosing"):
		(main.get("seal_choice") as SealChoice).pick(0)
	paused = false
	print("RD level %d mode %d" % [BossDraw.level_of(main), SkillGrowthData.mode])
	sp.active = false
	for e in sp.get_children():
		if e is Enemy:
			e.queue_free()
	p.health.max = 99999
	var spot := p.global_position
	for who in a[1].split("+"):
		var d := load("res://data/enemies/%s.tres" % who) as EnemyData
		for m in a[2].split("+"):
			if m == "run":
				await _ride(sp, p, spot, d, a[0])
			elif m == "pair":
				await _pair(main, sp, p, spot, d, a[0])
			else:
				await _move(sp, p, spot, d, String(m), a[0])
	print("RD done %d" % _n)
	quit()


## 기술 없이 달려오기만 (발굽이 땅과 맞나).
func _ride(sp: EnemySpawner, p: Player, spot: Vector2, d: EnemyData, out: String) -> void:
	var way := Vector2.LEFT if OS.get_environment("HH_RIDER_SIDE") == "1" else Vector2.UP
	var e := sp.spawn_at(d, spot + way * 330.0)
	e.health.max = 99999
	e.health.current = 99999
	for f in 190:
		p.health.current = 99999
		p.global_position = spot
		e.attack.hold(1.0)
		if f < 70:
			e.global_position = spot + way * 330.0
		FxLayer.numbers_hidden = true
		await RenderingServer.frame_post_draw
		if f >= 80 and f % 2 == 0:
			root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [out, _n], 0.85)
			print("RD %d run %d draws %d at %s v %.0f" % [_n, f, int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), e.global_position - spot, e.velocity.length()])
			_n += 1
	e.queue_free()
	for i in 50:
		p.global_position = spot
		await process_frame


func _move(sp: EnemySpawner, p: Player, spot: Vector2, d: EnemyData, id: String, out: String) -> void:
	var how := id.get_slice(":", 1) if id.contains(":") else ""
	id = id.get_slice(":", 0)
	var list: Array = d.patterns if not d.patterns.is_empty() else [d.attack]
	if id == "charge":  # 이 적의 첫 돌진 (졸병은 나온 뒤에야 버릇·성질이 붙여 준다)
		var born := sp.spawn_at(d, spot + Vector2(0, -330))
		list = born.attack.patterns.duplicate() if not born.attack.patterns.is_empty() else [born.attack.data]
		born.free()
		id = str(list.find_custom(func(x: EnemyAttackData) -> bool: return x.kind == EnemyAttackData.Kind.CHARGE))
	if id == "-1":
		push_error("돌진이 없는 적: %s" % d.id)
		return
	var atk := (list[int(id)] if id.is_valid_int() else load("res://data/enemies/draw/sejong_saimdang_mid/%s.tres" % id)) as EnemyAttackData
	atk = atk.duplicate() as EnemyAttackData
	atk.follow_up = null
	atk.hero_knock = 1
	if atk.kind == EnemyAttackData.Kind.PULL:
		atk.pull_distance = 0.0
	var far := clampf(maxf(atk.length, atk.radius * 1.3) * 0.72, 110.0, 300.0)
	var way := Vector2.LEFT if OS.get_environment("HH_RIDER_SIDE") == "1" else Vector2.UP
	var e := sp.spawn_at(d, spot + way * far)
	e.health.max = 99999
	e.health.current = 99999
	for i in 70:  # 등장이 끝날 때까지 붙잡아 둔다
		p.global_position = spot
		e.global_position = spot + way * far
		e.attack.hold(0.2)
		await process_frame
	e.attack.set_patterns([atk])
	e.attack.hold_left = 0.0
	e.attack._cooldown = 0.0
	e.attack.state = EnemyAttack.State.READY
	var told := false
	var after := 0
	for f in 420:
		p.health.current = 99999
		p.global_position = spot
		if e.attack.state == EnemyAttack.State.WINDUP:
			told = true
		elif told:
			after += 1
			if how == "miss":
				p.global_position = spot + way.orthogonal() * 170.0
			elif how == "cut" and after == 5:
				e._stop_charge()
			e.attack.hold(1.0)
			if after > 96:
				break
		else:
			e.attack.hold_left = 0.0
			e.global_position = spot + way * far
			e.attack.begin_windup(e.global_position, p)  # 차례·동시 공격 상한을 기다리지 않는다
			await process_frame
			continue
		FxLayer.numbers_hidden = true
		await RenderingServer.frame_post_draw
		if f % 2 == 0 and (after > 0 or e.attack.strike_left() < 0.5) and after < 74:
			root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [out, _n], 0.85)
			print("RD %d %s %s %.3f draws %d at %s" % [_n, id, "warn" if after == 0 else "hit+%d" % after, e.attack.strike_left(),
				int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), e.global_position - spot])
			_n += 1
	e.queue_free()
	for i in 50:
		p.global_position = spot
		await process_frame


## 진짜 협공 (36): 외침 → 몰이의 돌진 → 짝의 찌르기. 다른 적도 물결대로 나온다.
func _pair(main: Node, sp: EnemySpawner, p: Player, spot: Vector2, d: EnemyData, out: String) -> void:
	sp.active = true
	var e := sp.spawn_at(d, spot + Vector2.LEFT * 260.0)
	var o := sp.spawn_at(load("res://data/enemies/fg_forest_brave.tres") as EnemyData, spot + Vector2(0, -420))
	for x: Enemy in [e, o]:
		x.health.max = 99999
		x.health.current = 99999
	var pairs := FoePairs.attach(sp)
	pairs.pair(e, o)
	print("RP start hero level %d mode %d open %s herder %s" % [BossDraw.level_of(main), SkillGrowthData.mode, pairs.open(), pairs.herder == e])
	var was := -1
	var after := 99
	var runs := 0
	for f in 5400:
		if main.call("is_choosing"):
			(main.get("seal_choice") as SealChoice).pick(0)
		paused = false
		p.health.max = 99999
		p.health.current = 99999
		if runs == 1 and after < 40 and e.charge_run:  # 둘째는 비킨다
			p.global_position = spot + e.attack.aim_dir.orthogonal() * 240.0
		else:
			p.global_position = spot
		await RenderingServer.frame_post_draw
		if pairs.step != was:
			was = pairs.step
			print("RP %d step %s done %d delayed %d alive %d" % [f, FoePairs.Step.keys()[was], pairs.done, pairs.delayed, sp.alive_count()])
		if pairs.step == FoePairs.Step.HERD and e.attack.state == EnemyAttack.State.WINDUP:
			after = 0
		elif after < 99:
			after += 1
			if after == 98:
				runs += 1
		if after < 74 and f % 2 == 0:
			root.get_texture().get_image().save_jpg("%s/f_%03d.jpg" % [out, _n], 0.85)
			var fx := RiderFx.of(e)
			print("RP %d after %d own %s run %s draws %d at %s" % [_n, after, e.attack.data.has_meta(FoePairs.MINE), fx.run if fx else -1,
				int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)), e.global_position - spot])
			_n += 1
		if runs >= 2:
			break
	print("RP end runs %d done %d" % [runs, pairs.done])
	e.queue_free()
	o.queue_free()
