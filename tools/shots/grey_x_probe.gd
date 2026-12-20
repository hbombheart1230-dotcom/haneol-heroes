extends SceneTree
## 우두머리 위 '회색 X' 찾기 (12-16, 측정만): 와키자카를 세우고 영웅을 숨긴 채 후보 표시를 하나씩 띄워 그 자리를 2배로 찍는다.
##   0 BossArmorFx '막힘' 글 + 불똥   1 BossFlag 회색 먹 획 4   2 칼끝 불꽃(HitImpact tip spark, 흰 +)   3 방패 '막힘' 글자 불똥 4 반격 글자 불똥 (ImpactFx.hit_label)
## godot --path . --resolution 540x960 --fixed-fps 60 -s res://tools/shots/grey_x_probe.gd -- <out>
## 결과: <out>/c<후보>_<칸>.png (칸 0..3 = 0.03·0.1·0.2·0.35초), 화면 전체.

const BOSS := "res://data/enemies/waegun_commander.tres"
const AT := [2, 6, 12, 21]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	sp.boss_data = load(BOSS) as EnemyData
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	e.attack.hold(9999.0)
	for i in 200:
		await process_frame
	sp.active = false
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	player.set_physics_process(false)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	player.global_position = e.global_position + Vector2(0, 220)
	player.visible = false
	for n in main.find_children("*", "CanvasLayer", true, false):
		(n as CanvasLayer).visible = false
	FxLayer.numbers_hidden = true
	var fb := Feedback.instance
	for cand in 5:
		for i in 70:
			await process_frame
		var body := e.global_position + Vector2(0, -e.body_radius * EnemySprite.look(e) * 0.6)
		match cand:
			0: BossArmorFx.on_blocked_hit(e)
			1: BossFlag.on_blocked_hit(e)
			2: HitImpact.layer().add_spark(body + Vector2(-20, 10))
			3: ImpactFx.hit_label(fb, body, HitBonus.GUARD)
			4: ImpactFx.hit_label(fb, body, HitBonus.COUNTER)
		var f := 0
		var shot := 0
		while shot < AT.size():
			await RenderingServer.frame_post_draw
			if f == AT[shot]:
				var img := root.get_texture().get_image()
				img.save_png("%s/c%d_%d.png" % [out, cand, shot])
				shot += 1
			f += 1
	print("GREYX done flag_data %s" % str(BossFlag.data_of(e) != null))
	quit()
