extends SceneTree
## 중장·정예 체력 막대가 바닥마다 읽히는지 (사용자 12-25 "중장 피통 잘 안보여"): 한산 갑판·만주 흙·요동 언 강·묵포도 흰 종이.
## godot --path . --rendering-driver opengl3 --resolution 1080x2400 --fixed-fps 60 -s res://tools/shots/mid_bars_ground.gd -- <출력 폴더>
## 무대마다 새 프로세스로 찍는다 (한 프로세스에서 이어 열면 앞 무대 바닥이 남는다).
## 출력: <무대>_apart.png (벌려 섬, 졸병·정예와 섞임), <무대>_close.png (막대가 겹치고 영웅이 겨눈 중장 막대 자리에), 줄 [mid-ground] 그리기 호출.

const GROUNDS := {
	"hansan_1592": ["waegun_elite", "waegun_gunner_captain", "waegun_drummer", "waegun_captain", "waegun_soldier"],
	"manchuria_395": ["elite_warrior", "khitan_bow_captain", "khitan_shaman", "elite_warrior_captain", "chaser"],
	"yodong_402": ["yodong_archer", "yodong_horn", "yodong_rider", "yodong_elite_captain", "yodong_soldier"],
	"mukpodo_garden": ["mk_beast", "mk_frog", "mk_mantis_chief", "mk_ink_mantis", "chaser"]}
const APART := [Vector2(-170, -200), Vector2(20, -290), Vector2(190, -170)]
const CLOSE := [Vector2(-25, 0), Vector2(0, 0), Vector2(30, -8)]


func _initialize() -> void:
	_run()


func _run() -> void:
	var out: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/mid_ground_%d.cfg" % OS.get_process_id()
	var a := OS.get_cmdline_user_args()
	if a.size() > 1:
		await _one(out, a[1], GROUNDS[a[1]])
		quit()
		return
	for stage: String in GROUNDS:
		var said: Array = []
		OS.execute(OS.get_executable_path(), ["--path", ProjectSettings.globalize_path("res://"), "--rendering-driver", "opengl3", "--resolution", "1080x2400",
			"--fixed-fps", "60", "-s", "res://tools/shots/mid_bars_ground.gd", "--", out, stage], said, true)
		for line: String in "".join(said).split("\n"):
			if line.contains("[mid-ground]") or line.contains("ERROR"):
				print(line)
	quit()


func _one(out: String, stage: String, ids: Array) -> void:
	seed(3)
	var main: Node = await ShotStage.open(self, StringName(stage), &"yi_sun_sin")
	GameSettings.enemy_hp_bars = true
	var p := main.get_node("Player") as Player
	p.grant_invulnerability(99999.0)
	(main.get_node("TouchController") as Node).process_mode = Node.PROCESS_MODE_DISABLED
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 200:
		await process_frame
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	var o := p.global_position
	var mids: Array[Enemy] = []
	for i in 3:
		mids.append(_still(sp, ids[i], o + APART[i]))
	var others: Array[Enemy] = []
	var spots: Array[Vector2] = [Vector2(-170, 70)]
	for i in 5:
		spots.append(Vector2(-200 + 100 * i, 200 + 30 * (i % 2)))
	for i in spots.size():
		others.append(_still(sp, ids[3 if i == 0 else 4], o + spots[i]))
	var aa := p.get_node("AutoAttack") as AutoAttack
	aa.set_physics_process(false)
	for i in 100:
		await process_frame
	for i in 3:
		_hp(mids[i], [0.8, 0.62, 0.45][i])
	for i in others.size():
		_hp(others[i], 0.7 - 0.08 * i)
	for shot: String in ["apart", "close"]:
		var at := o
		if shot == "close":  # 겨눈 중장의 막대가 영웅 몸에 걸치게
			at = o + Vector2(0, -EnemyNameTag.base_y(mids[1]))
		var draws := 0.0
		for f in 70:
			aa.keep.commit(p, aa.stats(), mids[1])
			p.global_position = o
			for i in 3:
				mids[i].global_position = (o + APART[i]) if shot == "apart" else (at + CLOSE[i])
			for i in spots.size():
				others[i].global_position = o + spots[i] + Vector2(0, 0 if shot == "apart" else 130)
			if f == 55:  # 막 맞은 순간: 깎인 자국
				_hp(mids[1], 0.42 if shot == "apart" else 0.25)
			await RenderingServer.frame_post_draw
			draws += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, stage, shot])
		print("[mid-ground] %s %s draws %.1f" % [stage, shot, draws / 70.0])


func _still(sp: EnemySpawner, id: String, at: Vector2) -> Enemy:
	var e := sp.spawn_at(load("res://data/enemies/%s.tres" % id) as EnemyData, at)
	e.speed_mult = 0.0
	if e.attack:
		e.attack.hold(9999.0)
	return e


func _hp(e: Enemy, r: float) -> void:
	e.health.current = maxi(roundi(e.health.max * r), 1)
