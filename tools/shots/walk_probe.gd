extends SceneTree
## 걷기 재기 (F3 "허공을 걷는 느낌"): 영웅을 오른쪽으로 계속 걷게 하고, 실시간 3D 리그의 발뼈를 화면(전장 px)으로 옮겨
## 디딘 발이 뒤로 가는 빠르기 대 실제 이동 빠르기 (1이면 발이 땅에 붙음, 1보다 작으면 발이 앞으로 미끄러짐 = 허공 걷기),
## 걷기 한 바퀴 시간, 엉덩이 위아래 흔들림(px)을 찍는다. 화면 캡처는 [out 폴더]가 있으면 연속 몇 장.
## godot --path . --resolution 720x1280 -s res://tools/shots/walk_probe.gd -- <영웅 id> [out 폴더 | -] [무대 id] [달리기 재생 배율 덮어쓰기]

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var hero := StringName(a[0])
	var out: String = a[1] if a.size() > 1 and a[1] != "-" else ""
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[2]) if a.size() > 2 else &"hansan_1592"
	GameSettings.hero_id = hero
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	for i in 200:  # 무대 이름·물결 띠가 빠질 때까지 (적은 안 나오게 먼저 끈다)
		await physics_frame
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var view := player.get_node("PlayerView")
	var rig = view.get("rig")
	if rig == null:
		print("[walk] %s no 3D rig" % hero)
		quit(1)
		return
	var skel := rig.find_child("Skeleton3D", true, false) as Skeleton3D
	var feet: Array[int] = []
	var hips := -1
	for i in skel.get_bone_count():
		var n := skel.get_bone_name(i).to_lower()
		if n.ends_with("foot") or n.ends_with("_foot") or n.ends_with("foot_l") or n.ends_with("foot_r") or n.ends_with("foot.l") or n.ends_with("foot.r"):
			feet.append(i)
		if hips < 0 and n.contains("hips"):
			hips = i
	var sprite := view.get("_sprite") as Node2D
	var cam: Camera3D = rig.get("_cam")
	var tc := main.get_node_or_null("TouchController")
	if tc:
		tc.process_mode = Node.PROCESS_MODE_DISABLED  # 손가락 입력이 매 장 이동을 0으로 덮지 않게
	if a.size() > 3:  # 재생 배율 덮어쓰기 (전·후 비교: 1.0 = 고치기 전)
		player.hero.run_anim_scale = float(a[3])
	print("[walk] hero ", player.hero.id)
	var dir := Vector2.RIGHT
	player.global_position = Vector2(-650, player.global_position.y)  # 전장 왼쪽에서 출발 (카메라가 끝에 멈추기 전에 다 찍게)
	player.set_move_input(dir)
	for i in 40:  # 다 빨라질 때까지
		await physics_frame
	var samples := []
	var shot := 0
	for f in 180:
		await physics_frame
		var k := sprite.global_scale.x
		var row := {"t": f / 60.0, "v": player.walk_velocity().x}
		var fs := []
		for b in feet:
			var gp := skel.global_transform * skel.get_bone_global_pose(b).origin
			var sp2 := cam.unproject_position(gp) * k
			fs.append(sp2)
		row["feet"] = fs
		if hips >= 0:
			row["hips"] = (cam.unproject_position(skel.global_transform * skel.get_bone_global_pose(hips).origin) * k).y
		samples.append(row)
		if out != "" and f % 3 == 0 and shot < 16:
			root.get_texture().get_image().get_region(Rect2i(160, 250, 400, 380)).save_png("%s/%s_%02d.png" % [out, String(hero), shot])
			shot += 1
	_report(hero, samples, feet.size(), player)
	quit()


## 발마다: 가장 낮은 자리(화면 y 큼)에 있는 동안(디딤) 화면 x가 뒤로 가는 빠르기 평균.
func _report(hero: StringName, s: Array, nfeet: int, player: Player) -> void:
	var speed := 0.0
	for r in s:
		speed += r["v"]
	speed /= s.size()
	var ratios := []
	var lifts := []
	for fi in nfeet:
		var ys := s.map(func(r: Dictionary) -> float: return (r["feet"][fi] as Vector2).y)
		var lo: float = ys.max()  # 화면 아래 = 땅
		var hi: float = ys.min()
		lifts.append(lo - hi)
		var back := 0.0
		var n := 0
		for i in range(1, s.size()):
			var p0: Vector2 = s[i - 1]["feet"][fi]
			var p1: Vector2 = s[i]["feet"][fi]
			if p1.y >= lo - (lo - hi) * 0.15:  # 디딤 (땅 가까이)
				back += (p0.x - p1.x) * 60.0
				n += 1
		ratios.append(back / maxf(n, 1) / maxf(speed, 1.0))
	var hy := s.map(func(r: Dictionary) -> float: return r.get("hips", 0.0))
	var bob: float = hy.max() - hy.min()
	print("[walk] %s speed %.0f px/s  feet %d  stance_back/speed %s  foot_lift_px %s  hips_bob_px %.1f  shadow a=%.2f s=%.2f  anim_scale %.2f" % [
		hero, speed, nfeet, str(ratios.map(func(x: float) -> String: return "%.2f" % x)),
		str(lifts.map(func(x: float) -> String: return "%.0f" % x)), bob, player.hero.shadow_alpha, player.hero.shadow_scale,
		player.get_node("PlayerView").call("run_anim_speed")])
