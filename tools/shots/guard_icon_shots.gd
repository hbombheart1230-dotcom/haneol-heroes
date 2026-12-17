extends SceneTree
## 머리 위 막힘 방패 앞뒤 낱장 (12-17): 한산 와키자카 + 세운 군기를 순신이 친다 (막는 상태) → 왜군 무사(중장, 정면 막기)를 앞에서 친다
## → 잡몹 무리를 쳐서 맞음 번쩍. 시험 스위치 '막힘 표시' 값은 자료 파일 그대로, old면 '지금' 값 (방패 끔, min_tier 3, 실루엣 1).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/guard_icon_shots.gd -- <out> [old]
## 결과 <out>/g<nnn>.png (2칸마다, 절반 크기): 0~74 우두머리, 75~134 중장, 135~194 잡몹.

const BOSS := "res://data/enemies/waegun_commander.tres"
const FLAG := "res://data/enemies/waegun_flag.tres"
const HEAVY := "res://data/enemies/waegun_heavy.tres"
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


func _frames(n: int) -> void:
	for i in n:
		await process_frame
		if i % 2 == 0:
			await _shot()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	var old := a.size() > 1 and a[1] == "old"
	if old:
		GuardIconData.get_default().on = false
		BossFlashData.get_default().min_tier = 3
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	if old:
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
	await _frames(150)  # 5초: 막는 상태로 친다
	e.free()
	w.free()
	var h := sp.spawn_at(load(HEAVY) as EnemyData, player.global_position + Vector2(0, -120), Callable(), true)
	h.attack.hold(9999.0)
	for i in 20:
		await process_frame
	h.move_speed = 0.0  # 제자리에서 영웅 쪽을 보고 막는다 (겹치면 앞뒤가 없다)
	player.global_position = h.global_position + Vector2(0, 120)
	await _frames(120)  # 4초: 중장 정면 막기
	h.free()
	var g := load(GRUNT) as EnemyData
	for k in 5:
		sp.spawn_at(g, player.global_position + Vector2(-70 + 35 * k, -80 - 8 * k), Callable(), true)
	await _frames(120)  # 4초: 잡몹 무리 맞음 번쩍
	print("GI done %d" % _k)
	quit()
