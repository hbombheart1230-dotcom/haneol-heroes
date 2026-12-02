extends SceneTree
## 광폭 순간 그리기 비용 (사용자 규칙 2026-12-02: 화면을 화려하게 바꾸는 조각은 전후 그리기 호출·도형 수를 붙인다):
## 한산 우두머리를 문턱 바로 위에서 쳐서 광폭을 켜고, 켜기 전 1초 / 외침 1.2초 / 그 뒤 2초 동안 프레임마다
## 그리기 호출 수·도형 수를 재어 평균·최대를 낸다. 영웅은 무적, 우두머리는 제자리.
## godot --path . --resolution 720x1280 -s res://tools/perf/frenzy_draw_perf.gd -- [out 폴더(무시)] [무대 id]
## 결과 줄: FRENZYDRAW <구간> frames <n> draws_avg <n> draws_max <n> prims_avg <n> prims_max <n>


func _initialize() -> void:
	_run()


func _sample(rows: Array, seconds: float) -> void:
	var t0 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t0 < int(seconds * 1000.0):
		await RenderingServer.frame_post_draw
		rows.append([RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])


func _report(name: String, rows: Array) -> void:
	if rows.is_empty():
		print("FRENZYDRAW %s frames 0" % name)
		return
	var d := 0.0
	var p := 0.0
	var dm := 0
	var pm := 0
	for r in rows:
		d += r[0]
		p += r[1]
		dm = maxi(dm, r[0])
		pm = maxi(pm, r[1])
	print("FRENZYDRAW %s frames %d draws_avg %.1f draws_max %d prims_avg %.0f prims_max %d" % [name, rows.size(), d / rows.size(), dm, p / rows.size(), pm])


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	var main: Node = await ShotStage.open(self, StringName(a[1] if a.size() > 1 else "hansan_1592"), &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(0, -130)
	var hold := func() -> void:
		if is_instance_valid(e):
			e.global_position = home
		player.global_position = Vector2(0, 130)
	for i in 200:
		await process_frame
		hold.call()
		if is_instance_valid(e) and e.attack:
			e.attack.hold_left = 9.0
	for c in sp.breather.get_connections():  # 강화 고르기 화면이 뜨지 않게 (재기만)
		sp.breather.disconnect(c["callable"])
	e.health.current = int(e.health.max * 0.34)
	e.health.damage(int(e.health.max * 0.02))  # 마지막 단계
	for i in 150:
		await process_frame
		hold.call()
	var before: Array = []
	await _sample(before, 1.0)
	var f := BossFrenzy.data_of(e)
	e.health.current = int(e.health.max * ((f.hp_frac if f else 0.25) + 0.02))
	e.health.damage(int(e.health.max * 0.03))  # 광폭
	var roar: Array = []
	await _sample(roar, 1.2)
	var after: Array = []
	await _sample(after, 2.0)
	# 같은 장면에서 새 그림만 껐다 켜기 (A-B-A): 광폭 금빛 고리·막대 테두리·'광폭' 글의 몫만 가른다
	var aura := e.get_node_or_null(^"BossFrenzyAura") as BossFrenzyAura if is_instance_valid(e) else null
	var ring_a := aura.ring_color.a if aura else 0.0
	var glow_w := f.bar_glow_width if f else 0.0
	var label := f.label if f else ""
	if aura:
		aura.ring_color.a = 0.0
	if f:
		f.bar_glow_width = 0.0
		f.label = ""
	var plain: Array = []
	await _sample(plain, 1.5)
	if aura:
		aura.ring_color.a = ring_a
	if f:
		f.bar_glow_width = glow_w
		f.label = label
	var again: Array = []
	await _sample(again, 1.5)
	_report("before", before)
	_report("roar", roar)
	_report("after", after)
	_report("after_plain", plain)
	_report("after_again", again)
	print("FRENZYDRAW frenzy_on %s" % str(BossFrenzy.on(e)) if is_instance_valid(e) else "FRENZYDRAW frenzy_on -")
	quit()
