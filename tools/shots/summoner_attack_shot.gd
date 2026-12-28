extends SceneTree
## 부르는 쪽 넷 (북잡이·무당·뿔나팔수·쇠똥벌레 북잡이) 직접 공격 예고 화면 (<출력>/summoner_<무대>.png).
## 무대마다 3물결 무리에서 둘레(aura)가 있는 적 하나만 세우고, 예고 중간에 찍는다.
## godot --path . --resolution 720x1280 -s res://tools/shots/summoner_attack_shot.gd -- <출력 폴더 절대 경로>

const STAGES := ["hansan_1592", "manchuria_395", "gyeongbokgung_1433", "chochungdo"]

var out_dir := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	out_dir = OS.get_cmdline_user_args()[0]
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"  # 사용자 설정을 건드리지 않게
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.hero_id = &"yi_sun_sin"
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	for id in STAGES:
		await _stage(id)
	quit()


func _stage(id: String) -> void:
	GameSettings.stage_id = StringName(id)
	GameSettings.hero_stages = {&"yi_sun_sin": StringName(id)}
	GameSettings.save_settings()  # main이 설정 파일을 다시 읽어도 이 무대로
	var main: Node = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	for i in 10:
		await process_frame
	var spawner := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS  # 물결 건너뛰기
	await _wait(3.2)
	player.grant_invulnerability(999.0)
	var summoner: EnemyData = null
	for e: EnemyData in (spawner.waves.data.waves[FoeHuntPlan.mid_wave(spawner.waves.data)] as WaveData).elite_group:
		if e.aura and e.attack:
			summoner = e
	if summoner == null:
		print("[summoner-shot] %s: no summoner with attack" % id)
	else:
		var m := spawner.spawn_elite(player.global_position + Vector2(0, -230), summoner)
		await _wait(2.6)  # 등장 띠가 빠질 때까지
		await _until(func() -> bool: return is_instance_valid(m) and m.attack.state == EnemyAttack.State.WINDUP, 10.0)
		await _wait(summoner.attack.windup * 0.6)
		await _shot("summoner_" + id)
		print("[summoner-shot] %s %s kind %d windup %s" % [id, summoner.id, summoner.attack.kind,
			str(is_instance_valid(m) and m.attack.state == EnemyAttack.State.WINDUP)])
	main.queue_free()
	await _wait(0.5)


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
