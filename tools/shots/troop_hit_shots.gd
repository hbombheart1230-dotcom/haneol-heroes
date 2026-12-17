extends SceneTree
## 졸개·정예·중장 '친 순간' 앞뒤 낱장 (12-17): 무적 순신 앞에 병종 하나씩 세워 공격하게 둔다 — 졸병·총수·중갑·기병·정예·중장.
## 시험 스위치 '적군 효과' 값은 자료 파일 그대로, old면 '지금' (TroopHitData.on 끔).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/troop_hit_shots.gd -- <out> [old]
## 결과 <out>/t<nnn>.png (매 칸, 절반 크기) + 칠 때마다 "STRIKE <적 id> <칸>" 출력.

const FOES := ["waegun_soldier", "waegun_gunner", "waegun_heavy", "yodong_rider", "waegun_captain", "waegun_elite"]
var _out := ""
var _k := 0


func _initialize() -> void:
	_run()


func _shot() -> void:
	await RenderingServer.frame_post_draw
	var img := root.get_texture().get_image()
	img.resize(img.get_width() / 2, img.get_height() / 2, Image.INTERPOLATE_BILINEAR)
	img.save_png("%s/t%03d.png" % [_out, _k])
	_k += 1


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	DirAccess.make_dir_recursive_absolute(_out)
	if a.size() > 1 and a[1] == "old":
		TroopHitData.get_default().on = false
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d_%d.cfg" % [OS.get_process_id(), Time.get_ticks_usec()]
	seed(5)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	for i in 120:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	player.set_physics_process(false)  # 영웅은 서 있기만 (치지 않음 — 적이 죽지 않게)
	for n in ["AutoAttack", "SkillCaster"]:
		var c := player.get_node_or_null(n)
		if c:
			c.process_mode = Node.PROCESS_MODE_DISABLED
	sp.active = false
	for c in sp.get_children():
		if c is Enemy:
			c.free()
	for id in FOES:
		var d := load("res://data/enemies/%s.tres" % id) as EnemyData
		var off := Vector2(0, 260) if id == "waegun_gunner" else Vector2(0, 160)  # 영웅 아래 (위는 화면 위 칸에 가림)
		var e := sp.spawn_at(d, player.global_position + off, Callable(), true)
		var seen := TroopHitFx.strike_count
		var since := 99
		for i in 240:
			await process_frame
			since += 1
			if TroopHitFx.strike_count != seen:
				seen = TroopHitFx.strike_count
				since = 0
				print("STRIKE %s %d" % [id, _k])
			if since < 24:  # 친 뒤 24틀만 찍는다
				await _shot()
		if is_instance_valid(e):
			e.queue_free()
		for i in 30:
			await process_frame
	print("TH done %d" % _k)
	quit()
