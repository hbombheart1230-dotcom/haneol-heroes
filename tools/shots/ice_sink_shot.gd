extends SceneTree
## 모용희 기꺾: 얼음에 빠진 몸 (PilsalIceSink). 꺼지기 직전부터 솟을 때까지 12칸, 보통 크기와 거인 크기.
## godot --path . --fixed-fps 60 --resolution 540x960 -s res://tools/shots/ice_sink_shot.gd -- <out>   → n_00.png … (보통), g_00.png … (거인)
## 줄 ISINK: 칸마다 물 높이에서 잰 뼈 높이 (키의 몫, +가 물 위). 가장 낮은 상반신 뼈가 물 위인지 본다.

const AT := [0.02, 0.1, 0.2, 0.3, 0.45, 0.7, 1.1, 1.6, 2.1, 2.6, 3.0, 3.3, 3.6]  # 꺼진 뒤 초
const SHOW := ["Hips", "Spine", "Spine01", "Spine02", "neck", "Head", "LeftArm", "RightArm", "LeftForeArm", "RightForeArm", "LeftHand", "RightHand", "LeftUpLeg", "LeftLeg", "LeftFoot", "RightFoot"]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	for t in TipList.get_default().tips:
		GameSettings.mark_tip_seen(t.id)
	seed(5)
	var main: Node = await ShotStage.open(self, &"yodong_402", &"gwanggaeto")
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	for i in 240:
		_hold(e, p)
		await process_frame
	if OS.get_cmdline_user_args().size() > 1 and OS.get_cmdline_user_args()[1] == "sweep":
		await _sweep(e, p, out)
		quit()
		return
	await _once(e, p, out, "n")
	e.health.current = e.health.max
	GiantForm.start(e)
	for i in 400:
		_hold(e, p)
		await process_frame
	print("ISINK 거인 %s 배율 %.2f" % [GiantForm.grown(e), e.art_mult])
	await _once(e, p, out, "g")
	quit()


## 숙임 정도마다: 안 내린 채 골반 높이를 재고, 물이 골반에 닿게 내려 찍는다 → s_<숙임>.png
func _sweep(e: Enemy, p: Player, out: String) -> void:
	var how := (load("res://data/combat/pilsal_answer/murongxi_seals.tres") as PilsalAnswerData).ice_sink
	for pose: float in [1.0, 0.8, 0.65, 0.5, 0.35, 0.2]:
		how.pose = pose
		how.depth = 0.0
		PilsalIceSink.crack(e, how)
		BossPilsalAnswer.break_now(e)
		var low := 9.0
		for i in 150:
			_hold(e, p)
			await process_frame
			if i > 50 and i <= 110:  # 버티는 동안 가장 낮은 골반
				low = minf(low, _height(e, "Hips"))
			if i == 110:
				print("ISINK 숙임 %.2f 골반 %.3f · 안 내린 높이 %s" % [pose, low, _bones(e)])
				how.depth = maxf(low, 0.0) / (1.0 + how.bob)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/s_%03d.png" % [out, roundi(pose * 100.0)])
		print("ISINK 숙임 %.2f 깊이 %.3f · 내린 높이 %s" % [pose, how.depth, _bones(e)])
		for k in 160:
			_hold(e, p)
			await process_frame


func _height(e: Enemy, bone: String) -> float:
	var b := Live3DBonePoints.new(EnemySprite3D.rig_of(e), PackedStringArray([bone]))
	return (e.global_position.y + 4.0 - b.to_node(e.get_parent() as Node2D, e, b.px(0)).y) / PilsalIceSink._tall(e) if b.ready() else 0.0


func _once(e: Enemy, p: Player, out: String, tag: String) -> void:
	var how := (load("res://data/combat/pilsal_answer/murongxi_seals.tres") as PilsalAnswerData).ice_sink
	for i in 3:
		PilsalIceSink.crack(e, how)
		for k in 15:
			_hold(e, p)
			await process_frame
	BossPilsalAnswer.break_now(e)
	if PilsalIceSink.of(e) == null:
		print("ISINK %s 얼음 없음" % tag)
		return
	var n := PilsalIceSink.of(e)
	var t := 0.0
	var i := 0
	while i < AT.size():
		_hold(e, p)
		await RenderingServer.frame_post_draw
		if t >= AT[i]:
			root.get_texture().get_image().save_png("%s/%s_%02d.png" % [out, tag, i])
			print("ISINK %s %.2f초 빠진 몫 %.2f 물줄 %s" % [tag, t, n.k_now() if is_instance_valid(n) else 0.0, _bones(e)])
			i += 1
		t += 1.0 / 60.0
	for k in 60:
		_hold(e, p)
		await process_frame


## 물 높이(발 자리 + 4px)에서 잰 뼈 높이 ÷ 보이는 키.
func _bones(e: Enemy) -> String:
	var b := Live3DBonePoints.new(EnemySprite3D.rig_of(e), PackedStringArray(SHOW))
	if not b.ready():
		return "뼈 없음"
	var tall := PilsalIceSink._tall(e)
	var s := ""
	for i in SHOW.size():
		if b.ids[i] >= 0:
			s += "%s %.2f " % [SHOW[i], (e.global_position.y + 4.0 - b.to_node(e.get_parent() as Node2D, e, b.px(i)).y) / tall]
	return s


## 영웅은 대장 아래쪽에, 다른 적은 치운다.
func _hold(e: Enemy, p: Player) -> void:
	for c in e.get_parent().get_children():
		if c is Enemy and c != e:
			c.queue_free()
	p.health.current = p.health.max
	e.health.current = maxi(e.health.current, int(e.health.max * 0.6))
	if e.attack:
		e.attack.hold_left = 9.0
	e.global_position = Vector2(0, -60)
	p.global_position = Vector2(0, 150)
