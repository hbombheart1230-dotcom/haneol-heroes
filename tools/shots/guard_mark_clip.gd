extends SceneTree
## 막은 순간을 진짜 판에서: 떼 속 8초 → 대장 앞 8초 (막기는 다 쓰면 다시 채운다), 끝에 그리기 호출 (막기 전 / 막는 동안 가장 많을 때).
## godot --path . --resolution 720x1680 --fixed-fps 60 -s res://tools/shots/guard_mark_clip.gd -- <out> [영웅] [무대]
## 줄 [guard] 장면·막은 그림 번호·쪽 · [cost]. 전후 비교는 같은 도구를 두 판에서.

const SHOTS := 240

var _i := 0
var _dir := ""
var _times := PackedStringArray()


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_dir = a[0].path_join("clip")
	var hero := StringName(a[1]) if a.size() > 1 else &"yi_sun_sin"
	var stage := StringName(a[2]) if a.size() > 2 else &"noryang_1598"
	DirAccess.make_dir_recursive_absolute(_dir)
	Engine.max_physics_steps_per_frame = 1
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.tips_enabled = false
	seed(7)
	VfxRng.seed_for_test(7)
	var main: Node = await ShotStage.open(self, stage, hero)
	current_scene = main
	for i in 300:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var p := main.get_node("Player") as Player
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = false
	p.hero = p.hero.duplicate() as HeroData
	p.hero.guard_charges = 3
	var g := PlayerGuard.attach(p)
	var st := main.run_config.stage as StageTheme
	var grunts: Array = st.waves.waves[0].enemies
	for scene in ["crowd", "boss"]:
		_clear(sp)
		g.refill()
		for i in (12 if scene == "crowd" else 3):
			_hold(sp.spawn_at(grunts[i % grunts.size()], p.global_position + Vector2.from_angle(TAU * i / 12.0 + 0.3) * Vector2(170, 210)))
		if scene == "boss":
			_hold(sp.spawn_at(st.boss, p.global_position + Vector2(-120, -210)))
		for i in 40:
			await process_frame
		await _film(scene, p, g)
	_clear(sp)
	for i in 90:
		await process_frame
	g.refill()
	var before := 0
	for i in 20:
		before = maxi(before, await _draws())
	g.consume()
	var most := 0
	for i in 30:
		most = maxi(most, await _draws())
	print("[cost] draws before %d most %d" % [before, most])
	var fl := FileAccess.open(_dir.path_join("times.txt"), FileAccess.WRITE)
	fl.store_string("\n".join(_times))
	fl.close()
	quit()


func _draws() -> int:
	await RenderingServer.frame_post_draw
	return int(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))


func _hold(e: Enemy) -> void:
	e.health.max = 99999
	e.health.current = 99999


func _clear(sp: EnemySpawner) -> void:
	for c in sp.get_children():
		if c is Enemy:
			c.free()


func _film(scene: String, p: Player, g: PlayerGuard) -> void:
	var was := g.remaining()
	for f in SHOTS * 2:
		p.health.current = p.health.max
		if g.remaining() <= 0 and not p.is_invulnerable():
			g.refill()
			was = g.remaining()
		await RenderingServer.frame_post_draw
		if g.remaining() < was:
			print("[guard] %s frame %d left %d side %s" % [scene, _i, g.remaining(), (p.get_node(^"GuardStroke") as Node2D).position.round() if p.has_node(^"GuardStroke") else Vector2.ZERO])
		was = g.remaining()
		if f % 2 == 0:
			root.get_texture().get_image().save_png(_dir.path_join("f_%03d.png" % _i))
			_times.append("%d %d" % [_i * 33, _i])
			_i += 1
