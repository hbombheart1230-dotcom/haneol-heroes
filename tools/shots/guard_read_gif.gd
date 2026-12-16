extends SceneTree
## '회색 X'·막힘 읽기 앞뒤 gif 낱장 (12-16): 한산 와키자카 + 세운 군기, 순신이 자동 공격으로 우두머리를 친다 (막는 상태).
## 같은 판 뒤에 잡몹 무리를 쳐서 맞음 번쩍(한지 실루엣)도 담는다. 시험 스위치 '맞음 번쩍·막힘 표시'는 자료 파일 값 그대로.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/guard_read_gif.gd -- <out> [old]
## old를 주면 스위치 '지금' 값으로 (min_tier 3, silhouette_mix 1, block_read 끔). 결과 <out>/g<nnn>.png (2칸마다, 절반 크기).

const BOSS := "res://data/enemies/waegun_commander.tres"
const FLAG := "res://data/enemies/waegun_flag.tres"
const GRUNT := "res://data/enemies/waegun_soldier.tres"
var _out := ""
var _k := 0


func _initialize() -> void:
	_run()


func _shot() -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	img.save_png("%s/g%03d.png" % [_out, _k])
	_k += 1


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	if a.size() > 1 and a[1] == "old":
		BossFlashData.get_default().min_tier = 3
		(load(BossArmorFx.FLAG_PATH) as BossFlagData).block_read = false
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	if a.size() > 1 and a[1] == "old":
		Feedback.feel_data().reaction_data().silhouette_mix = 1.0
	for i in 120:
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
	for i in 150:
		await process_frame
	sp.active = false
	for c in sp.get_children():
		if c is Enemy and c != e:
			c.free()
	e.set_physics_process(false)
	var w := sp.spawn_at(load(FLAG) as EnemyData, e.global_position + Vector2(-190, 60))
	BossFrame.note_plant(e, w)
	BossPresence.on_plant(e, w)
	player.global_position = e.global_position + Vector2(40, 110)
	for i in 150:  # 5초: 막는 상태로 친다
		await process_frame
		if i % 2 == 0:
			await _shot()
	e.free()
	w.free()
	var g := load(GRUNT) as EnemyData
	for k in 5:
		sp.spawn_at(g, player.global_position + Vector2(-70 + 35 * k, -80 - 8 * k), Callable(), true)
	for i in 120:  # 4초: 잡몹 무리 맞음 번쩍
		await process_frame
		if i % 2 == 0:
			await _shot()
	print("GR done %d" % _k)
	quit()
