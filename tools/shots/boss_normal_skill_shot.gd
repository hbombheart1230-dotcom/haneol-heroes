extends SceneTree
## 우두머리 보통 고정 기술 화면 (0.4.3): 무대를 굴려 우두머리를 부르고, 한 기술(.tres 안 id)만 쓰게 해서
## 예고 중 / 맞은 직후(당기기·밀치기·장판) / 이어치기 예고를 PNG로.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_normal_skill_shot.gd -- <출력 폴더> <무대 id> <영웅 id> <기술 id> <거리 px>
## 여섯째 인자로 공격 .tres 경로를 주면 그 기술을 쓴다 (우두머리 목록에 없는 어려움 기술 확인용).
## 영웅은 맞아야 하므로 무적 대신 체력을 크게 둔다.

var main: Node
var out_dir := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out_dir = a[0]
	var stage := StringName(a[1])
	var skill_id := String(a[3])
	var dist := float(a[4])
	DirAccess.make_dir_recursive_absolute(out_dir)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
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
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS  # 물결 건너뛰기
	await _wait(3.2)
	player.health.max = 99999
	player.health.current = 99999
	var boss := spawner.spawn_boss()
	var atk: EnemyAttackData = null
	var lists: Array = [boss.data.patterns]
	for ph: BossPhaseData in boss.data.phases:
		lists.append(ph.patterns)
	for l: Array in lists:
		for p: EnemyAttackData in l:
			if p.resource_scene_unique_id == skill_id:
				atk = p
	if a.size() > 5:
		atk = load(a[5]) as EnemyAttackData
	if atk == null:
		print("[skill-shot] no attack ", skill_id)
		quit(1)
		return
	await _wait(4.0)  # 등장 띠·이름 글이 빠질 때까지
	await _close_picks()
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED  # 평타로 다가가지 않게 (당기기·밀치기 거리가 보이게)
	boss.global_position = player.global_position + Vector2(0, -dist)
	boss.attack.set_patterns([atk])
	var tag := "%s_%s" % [String(stage), skill_id]
	await _until(func() -> bool: return boss.attack.state == EnemyAttack.State.WINDUP and boss.attack.data == atk, 8.0)
	await _wait(atk.windup * 0.6)
	print("[skill-shot] windup state ", boss.attack.state, " ", boss.attack.data.resource_scene_unique_id)
	await _shot(tag + "_1_windup")
	await _until(func() -> bool: return boss.attack.data != atk or boss.attack.state != EnemyAttack.State.WINDUP, 3.0)
	await _wait(0.12)
	await _shot(tag + "_2_strike")
	if atk.follow_up:
		await _until(func() -> bool: return boss.attack.data == atk.follow_up and boss.attack.state == EnemyAttack.State.WINDUP, 3.0)
		await _wait(atk.follow_up.windup * 0.5)
		await _shot(tag + "_3_follow")
	elif atk.fence or atk.spawn_on_strike:
		await _wait(0.6)
		await _shot(tag + "_3_after")
	elif atk.patch:
		await _wait(0.8)
		for g in get_nodes_in_group(GroundPatch.GROUP):
			print("[skill-shot] patch ", (g as Node2D).global_position.round(), " z ", (g as Node2D).z_index, " parent ", g.get_parent().name, " vis ", (g as Node2D).is_visible_in_tree(), " player ", player.global_position.round())
		await _shot(tag + "_3_patch")
	print("[skill-shot] done ", tag)
	quit()


func _close_picks() -> void:
	var sc := main.get("seal_choice") as SealChoice
	for i in 10:
		if sc == null or not sc.is_open():
			return
		sc.pick(0)
		await _wait(0.3)


func _until(cond: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not bool(cond.call()):
		await process_frame
		t += 1.0 / 60.0


func _shot(name: String) -> void:
	await process_frame
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
