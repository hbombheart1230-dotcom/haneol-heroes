extends SceneTree
## 적 사기 영상 (메인 12-25, 둘째 판): 고정 60틀(--fixed-fps 60)로 찍고 30틀로 줄여 낸다. 영웅은 공격을 못 하게 치운다.
##   flinch = 졸병 12이 영웅에게서 150~320px 넓게 서 있고(카메라를 멀리), 화면 가운데 중장이 쓰러짐. old = 움찔 없음(반경 0), new = 움찔
##   beat   = 북잡이 하나 + 졸병 6. old = 박자 없이 늘 ×1.3, new = 박자 (몸짓 → 낮춤 → ×1.5 몰려옴 → 쉼)
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/foe_morale_clip.gd -- <out 폴더> <flinch|beat> <old|new> [찍는 초=6] [띠 기다림 초=12]
## 프레임 f_000.png… (30틀 간격) + times.txt. 전/후는 따로 찍어 나란히 붙인다 (capture.yml raw=true).

func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var mode: String = a[1]
	var old: bool = a[2] == "old"
	var secs := float(a[3]) if a.size() > 3 else 6.0
	var wait := float(a[4]) if a.size() > 4 else 12.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(11)
	GameSettings.tips_enabled = false  # 안내 띠 끔
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var home := player.global_position
	for n in ["AutoAttack", "SkillCaster"]:  # 영웅은 서 있되 아무것도 치지 않는다 (지우면 다른 노드가 잃은 길을 찾아 헤맨다)
		var nd := player.get_node_or_null(n)
		if nd:
			nd.process_mode = Node.PROCESS_MODE_DISABLED
	var tc := main.get_node_or_null("TouchController")
	if tc:
		tc.process_mode = Node.PROCESS_MODE_DISABLED
	for c in sp.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	if old and mode == "flinch":
		TroopFlinch.data().flinch_radius = 0.0  # 예전: 쓰러져도 둘레가 움찔하지 않는다
	var soldier: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	var crowd: Array[Enemy] = []
	var lead: Enemy
	if mode == "flinch":
		lead = sp.spawn_at(load("res://data/enemies/waegun_elite.tres"), home + Vector2(0, -170))
		for i in 12:
			var ang := TAU * (float(i) + 0.5) / 12.0
			var r := 150.0 + 170.0 * float((i * 5) % 12) / 11.0
			crowd.append(sp.spawn_at(soldier, home + Vector2.from_angle(ang) * r))
	else:
		lead = sp.spawn_at(load("res://data/enemies/waegun_drummer.tres"), home + Vector2(0, -330))
		for i in 6:
			crowd.append(sp.spawn_at(soldier, home + Vector2(-90.0 + 36.0 * i, -150.0 - 40.0 * (i % 2))))
	lead.health.max = 99999999  # 영웅이 없으니 쓰러지는 때는 아래에서만
	lead.health.current = lead.health.max
	var spots := {}
	for c in crowd:
		spots[c] = c.global_position
	if mode == "flinch":
		spots[lead] = lead.global_position
	if old and mode == "beat":
		lead.set_physics_process(false)
	var wait_frames := int(wait * 60.0)
	for i in wait_frames:
		await process_frame
		_plant(spots)
	var hold := mode == "flinch"
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var total := int(secs * 60.0)
	var fired := false
	for f in total:
		await RenderingServer.frame_post_draw
		if hold:
			_plant(spots)
		if mode == "flinch" and not fired and f >= 90 and is_instance_valid(lead):
			fired = true
			hold = false
			lead.health.kill()
		if old and mode == "beat":
			for c in crowd:
				if is_instance_valid(c):
					c.boost(1.3, 0.25)
		if f % 2 == 0:
			shots.append(root.get_texture().get_image())
			var rush := 0
			for c in crowd:
				if is_instance_valid(c) and c.speed_scale() > 1.0:
					rush += 1
			lines.append("%d ms rush %d beat %s" % [int(f * 1000.0 / 60.0), rush, BeatBuff.busy(lead) if is_instance_valid(lead) else false])
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	quit()


func _plant(spots: Dictionary) -> void:
	for c: Variant in spots:
		if is_instance_valid(c):
			(c as Enemy).global_position = spots[c]
