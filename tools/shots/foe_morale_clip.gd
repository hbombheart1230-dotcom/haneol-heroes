extends SceneTree
## 적 사기 영상 (메인 12-25): 한산 진짜 장면, 글 띠(전장·물결 이름)가 끝난 뒤부터 찍는다.
##   flinch = 졸병 12이 영웅에게서 150~320px 넓게 서 있고, 화면 가운데에서 중장이 쓰러지면 둘레가 가까운 순서로 파도처럼 휘청
##   beat   = 전/후 나란히: 왼쪽 = 예전 (늘 ×1.3), 오른쪽 = 박자 (몸짓 → 낮춤 → ×1.5 몰려옴 → 쉼). 각각 졸병 6 + 북잡이
## godot --path . --resolution 720x1280 -s res://tools/shots/foe_morale_clip.gd -- <out 폴더> <flinch|beat> [찍는 초=5] [띠 기다림 초=7]
## 프레임 f_000.png… + times.txt (capture.yml gif_dir).


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var mode: String = a[1] if a.size() > 1 else "flinch"
	var secs := float(a[2]) if a.size() > 2 else 5.0
	var wait := float(a[3]) if a.size() > 3 else 7.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(11)
	var main: Node = await ShotStage.open(self, &"hansan_1592", &"yi_sun_sin")
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 99999
	player.health.current = 99999
	var home := player.global_position
	for c in sp.get_children():
		if c is Enemy:
			c.queue_free()
	await process_frame
	var soldier: EnemyData = load("res://data/enemies/waegun_soldier.tres")
	var crowd: Array[Enemy] = []
	var lead: Enemy = null
	var old_crowd: Array[Enemy] = []
	var old_lead: Enemy = null
	if mode == "flinch":
		lead = sp.spawn_at(load("res://data/enemies/waegun_elite.tres"), home + Vector2(0, -170))
		for i in 12:
			var ang := TAU * (float(i) + 0.5) / 12.0
			var r := 150.0 + 170.0 * float((i * 5) % 12) / 11.0
			crowd.append(sp.spawn_at(soldier, home + Vector2.from_angle(ang) * r))
	else:
		var drummer: EnemyData = load("res://data/enemies/waegun_drummer.tres")
		old_lead = sp.spawn_at(drummer, home + Vector2(-230, -330))
		lead = sp.spawn_at(drummer, home + Vector2(230, -330))
		for i in 6:
			var y := -120.0 - 60.0 * i
			old_crowd.append(sp.spawn_at(soldier, home + Vector2(-210 - 30.0 * (i % 2), y)))
			crowd.append(sp.spawn_at(soldier, home + Vector2(210 + 30.0 * (i % 2), y)))
	player.process_mode = Node.PROCESS_MODE_DISABLED  # 영웅의 자동 공격이 버퍼를 치지 않게
	if lead:
		lead.health.max = 99999999  # 영웅의 자동 공격에 먼저 쓰러지지 않게 (쓰러지는 순간은 아래에서 kill)
		lead.health.current = lead.health.max
	var all: Array[Enemy] = crowd + old_crowd
	var spots := {}
	for c in all:
		spots[c] = c.global_position
	if lead and mode == "flinch":
		spots[lead] = lead.global_position
	# 띠가 끝날 때까지 (flinch는 중장이 쓰러질 때까지) 제자리에 세워 둔다: 매 틀 처음 자리로 (솟는 동작은 그대로 끝남)
	var hold_until := Time.get_ticks_msec() + int(wait * 1000.0)
	while Time.get_ticks_msec() < hold_until:
		await process_frame
		_plant(spots)
	if old_lead:
		old_lead.set_physics_process(false)  # 예전: 박자 없이 늘 빠르게 (아래에서 매 틀 ×1.3)
	var hold := mode == "flinch"
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var k := 0
	var fired := false
	while Time.get_ticks_msec() - t0 < int(secs * 1000.0):
		await RenderingServer.frame_post_draw
		var ms := Time.get_ticks_msec() - t0
		if hold and not fired:
			_plant(spots)
		if mode == "flinch" and not fired and ms >= 1500 and is_instance_valid(lead):
			fired = true
			lead.health.kill()
			hold = false  # 휘청인 뒤 다시 덤벼든다
		for c in old_crowd:
			if is_instance_valid(c):
				c.boost(1.3, 0.25)
		k += 1
		if k % 2 == 0:
			var img := root.get_texture().get_image()
			img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
			shots.append(img)
			var rush := 0
			for c in crowd:
				if is_instance_valid(c) and c.speed_scale() > 1.0:
					rush += 1
			var dist := 0.0
			for c in crowd:
				if is_instance_valid(c):
					dist += c.global_position.distance_to(player.global_position) / maxf(crowd.size(), 1)
			lines.append("%d ms rush %d beat %s crowd_dist %.0f hero %s" % [ms, rush, BeatBuff.busy(lead) if is_instance_valid(lead) else false, dist, player.global_position.distance_to(home)])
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
