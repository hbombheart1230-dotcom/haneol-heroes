extends SceneTree
## 튕겨내기 처치·사슬 gif (DeflectChain, 사용자 12-09 A): deflect_gif.gd와 같되 쏘는 적 곁에 원거리 적 둘을 더 세운다 (사슬 반경 안).
## 곁의 둘은 자리에 묶고 예고를 끊어 쏘지 않게. HH_AP_DEFLECT_OLD=1이면 처치·사슬·넓힘을 끈 '전' 장면 (같은 SHA 짝).
## godot --path . --resolution 720x1280 -s res://tools/shots/deflect_chain_gif.gd -- <출력 폴더> <무대 id> <영웅 id> <적 .tres> [시간 배율=0.5]

const CROP := Rect2i(0, 60, 720, 1020)
## 시작 간판이 사라질 때까지 기다리는 물리 틱, 쏘는 적과의 거리(px).
const SETTLE := 300
const GAP := 300.0
## 곁의 적 (영웅 기준 자리, .tres — 빈 칸 = 쏘는 적과 같은 것): 원거리 둘·원거리 정예 하나·근접 졸병 하나 (사슬 차례: 원거리 먼저, 근접은 튐).
const SIDES := [[Vector2(-160, -260), ""], [Vector2(-150, -420), "res://data/enemies/my_gun_leader.tres"], [Vector2(120, -480), ""],
	[Vector2(150, -330), "res://data/enemies/waegun_soldier.tres"]]
var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var scale := float(a[4]) if a.size() > 4 else 0.5
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = StringName(a[1])
	GameSettings.hero_id = StringName(a[2])
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	for i in SETTLE:  # 판 시작 간판이 사라지게
		await physics_frame
		_clear(null)
	DeflectOld.apply_if_asked()  # 짝 측정 '전' (HH_AP_DEFLECT_OLD=1, 시험 판만)
	var d := load(a[3]) as EnemyData
	var e := sp.spawn_at(d, player.global_position + Vector2(0, -GAP), Callable(), true)
	var sides: Array[Enemy] = []
	for sd: Array in SIDES:
		var sdata: EnemyData = d if str(sd[1]) == "" else load(str(sd[1])) as EnemyData
		sides.append(sp.spawn_at(sdata, player.global_position + (sd[0] as Vector2), Callable(), true))
	var arrows: Array = []
	e.get_parent().child_entered_tree.connect(func(n: Node) -> void:
		if n is EnemyArrow:
			arrows.append(n))
	var shots: Array[Image] = []
	var times := PackedInt32Array()
	var draws: Array[float] = []
	var dashed := false
	var left := -1
	Engine.time_scale = scale
	for f in 1500:
		await physics_frame
		if is_instance_valid(e):
			e.global_position = player.global_position + Vector2(0, -GAP)
		_clear(e if is_instance_valid(e) else null, sides)  # 물결 적은 치워 튕겨내기만 보이게
		for i in sides.size():
			var sv: Variant = sides[i]  # 풀린 적을 형 있는 변수에 넣지 않게
			if not is_instance_valid(sv):
				continue
			var sd := sv as Enemy
			if sd.health.is_alive() and not sd.has_meta(EnemyDeathPose.META):
				sd.global_position = player.global_position + ((SIDES[i] as Array)[0] as Vector2)
				if sd.attack and sd.attack.state == EnemyAttack.State.WINDUP:
					sd.attack.cancel()  # 곁의 둘은 쏘지 않음
		if not dashed:
			for ar in arrows:
				if is_instance_valid(ar) and (ar as Node2D).global_position.distance_to(player.global_position) < 90.0:
					player.request_dash(Vector2.UP)  # 쏜 적 쪽으로: 탄을 몸으로 뚫고 지나감
					dashed = true
					left = 120
					break
		if left >= 0:
			if left % 2 == 0:
				await process_frame
				shots.append(root.get_texture().get_image().get_region(CROP))
				times.append(GameTime.now_ms())
				draws.append(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
			left -= 1
			if left < 0:
				break
	Engine.time_scale = 1.0
	var t0 := times[0] if not times.is_empty() else 0
	var ft := FileAccess.open("%s/times.txt" % out, FileAccess.WRITE)
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
		ft.store_line(str(times[i] - t0))
	ft.close()
	var mx := 0.0
	var sum := 0.0
	for x in draws:
		sum += x
		mx = maxf(mx, x)
	var alive := sides.filter(func(x: Variant) -> bool: return is_instance_valid(x) and (x as Enemy).health.is_alive()).size()
	print("CHAIN side_alive %d shooter_alive %s" % [alive, str(is_instance_valid(e) and e.health.is_alive())])
	print("DEFLECT draws %.1f max %.0f frames %d dashed %s" % [sum / maxf(draws.size(), 1.0), mx, shots.size(), dashed])
	quit()


## 쏘는 적 keep 말고 모든 적을 화면 밖에 세워 둔다 (지우면 물결이 끝나 구역을 넘어간다).
func _clear(keep: Node, also: Array = []) -> void:
	var p := main.get_node("Player") as Node2D
	for n in root.get_tree().get_nodes_in_group(Enemy.GROUP):
		if n != keep and not also.has(n) and is_instance_valid(n) and not (n as Node).is_queued_for_deletion():
			var en := n as Enemy
			en.set_physics_process(false)
			en.global_position = p.global_position + Vector2(2000, 2000)
