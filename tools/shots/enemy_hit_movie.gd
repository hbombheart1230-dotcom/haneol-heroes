extends SceneTree
## 맞은 적의 몸 쪽 영상 (12-23): 실제 main, 영웅이 연타 셋 + 마무리 기술(해룡참 등)로 대장(평소·휘청·기꺾)·중장·정예·졸병 무리를 친다.
## 새 클래스를 쓰지 않는다 (고치기 전 커밋에서도 돈다). 장면마다 맞는 몸 둘레 한 장(sheet_<n>.png)과 [enemy-movie] 줄 (그리기 호출 최대).
## godot --path . --resolution 405x720 --write-movie <out.avi> --fixed-fps 60 -s res://tools/shots/enemy_hit_movie.gd -- <출력> <무대> <영웅> <장면+장면…>
##   장면 = armor | stagger | groggy | one:<적 자료 이름> | crowd:<적 자료 이름>

const FRAMES := 170
const CELL := 230

var sp: EnemySpawner
var player: Player
var caster: SkillCaster
var boss: Enemy
var home := Vector2.ZERO


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(5)
	GroggyBurstData.get_default().attack = null  # 기꺾 끝 밀쳐내기는 뺀다 (두 칸 같은 조건)
	var main := await ShotStage.open(self, StringName(a[1]), StringName(a[2]))
	for i in 60:
		await process_frame
	sp = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	var empty: Array[StageHazardData] = []
	for h in get_nodes_in_group(StageHazards.GROUP):
		(h as StageHazards).setup(empty)
	sp.waves.phase = WaveRunner.Phase.BOSS
	for c in sp.breather.get_connections():
		sp.breather.disconnect(c["callable"])
	boss = sp.spawn_boss()
	player.health.max = 99999
	player.health.current = 99999
	player.get_node("AutoAttack").set_physics_process(true)
	home = player.global_position
	for i in 330:
		_hold(boss, true)
		await process_frame
	print("[enemy-movie] scenes start at %.2f boss %s" % [Engine.get_process_frames() / 60.0, boss.data.id])
	var n := 0
	for s in a[3].split("+"):
		await _scene(s, "%s/sheet_%d.png" % [a[0], n])
		n += 1
	quit()


func _gap(e: Enemy) -> float:
	if e.data.look_size >= 250.0:  # 거인: 발치에 바짝 (몸 그림보다 부딪히는 몸이 작다)
		return e.body_radius * e.size_mult + 45.0
	return e.body_radius * EnemySprite.look(e) * 0.8 + 40.0


## 맞는 몸은 제자리 (넉백·공격 없이 몸만 보이게), 영웅은 그 아래에서 위를 보고 친다.
func _hold(e: Enemy, clear: bool) -> void:
	player.health.current = player.health.max
	player.set_move_input(Vector2.ZERO)
	if not is_instance_valid(e):
		return
	e.global_position = home + Vector2(0, -90)
	e.velocity = Vector2.ZERO
	e.health.current = int(e.health.max * 0.9)
	player.global_position = e.global_position + Vector2(0, _gap(e))
	player.facing = Vector2.UP
	if e.attack:
		e.attack.hold(1.0)
	if clear:
		for o in get_nodes_in_group(Enemy.GROUP):
			if o != e and o != boss and o is Enemy and not (o as Enemy).health.is_dead():
				(o as Enemy).queue_free()


func _scene(spec: String, path: String) -> void:
	var f := spec.split(":")
	var e: Enemy = boss
	var crowd := f[0] == "crowd"
	if f.size() > 1:
		boss.visible = false
		boss.set_physics_process(false)
		boss.global_position = home + Vector2(0, -3000)
		boss.remove_from_group(Enemy.GROUP)
		var d := load("res://data/enemies/%s.tres" % f[1]) as EnemyData
		if crowd:
			player.global_position = home
			e = null
			for i in 14:
				sp.spawn_at(d, home + Vector2.from_angle(-PI * 0.5 + (i % 7 - 3) * 0.28) * (95.0 + 55.0 * (i / 7)))
		else:
			e = sp.spawn_at(d, home + Vector2(0, -90))
			for i in 40:
				_hold(e, true)
				await process_frame
	var sheet := Image.create(CELL * 9, CELL * 2, false, Image.FORMAT_RGBA8)
	var draws := 0
	var shot := 0
	var hits0 := Feedback.hit_serial
	if f[0] == "groggy":
		BossPilsalAnswer.break_now(e)
		for i in 30:
			_hold(e, true)
			await process_frame
	for i in FRAMES:
		if f[0] == "stagger" and i % 55 == 0:
			BossBreak.open(e)
		if crowd:
			player.health.current = player.health.max
			player.set_move_input(Vector2.ZERO)
		else:
			_hold(e, true)
		if i >= 10 and i % 2 == 0 and i < 120:
			caster.combo_tap()
		await process_frame
		draws = maxi(draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		if i >= 18 and (i - 18) % 6 == 0 and shot < 18:
			await RenderingServer.frame_post_draw
			var img := root.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			var at := (e.get_global_transform_with_canvas().origin if e else player.get_global_transform_with_canvas().origin + Vector2(0, -80)) * Vector2(img.get_size()) / root.get_visible_rect().size
			var c := (Vector2i(at) - Vector2i(CELL / 2, CELL * 2 / 3)).clamp(Vector2i.ZERO, img.get_size() - Vector2i(CELL, CELL))
			sheet.blit_rect(img, Rect2i(c, Vector2i(CELL, CELL)), Vector2i((shot % 9) * CELL, (shot / 9) * CELL))
			shot += 1
	sheet.save_png(path)
	print("[enemy-movie] %s hits %d draws max %d ends at %.2f" % [spec, Feedback.hit_serial - hits0, draws, Engine.get_process_frames() / 60.0])
	if f.size() > 1:
		for o in get_nodes_in_group(Enemy.GROUP):
			if o is Enemy:
				(o as Enemy).queue_free()
		for i in 10:
			await process_frame
