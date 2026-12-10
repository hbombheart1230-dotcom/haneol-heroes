extends SceneTree
## 우두머리 단계 바닥 보정(PhaseLook) 전·후 화면: 무대를 굴려 우두머리를 부르고, 한 기술(.tres 안 id)의 예고 중 화면을
## 지금 바닥 / 보정 바닥(look 경로)으로 한 장씩 PNG (묵포도도 "먹이 번진다"가 붉은 예고·적 그림을 가리지 않는지 그림 검사용).
## godot --path . --resolution 330x587 -s res://tools/shots/phase_look_shot.gd -- <출력 폴더> <무대 id> <영웅 id> <기술 id> <거리 px> <look 경로>
## v05 무대는 아직 고르기에 이어지지 않아, 기본 무대를 띄운 뒤 그 무대(.tres)의 우두머리 구역 바닥(ZoneLook)과 우두머리를 입힌다.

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
	var look := load(a[5]) as StageLook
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
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS
	await _wait(3.2)
	player.grant_invulnerability(9999.0)
	var aa := player.get_node_or_null("AutoAttack")
	if aa:
		aa.process_mode = Node.PROCESS_MODE_DISABLED
	var st := load("res://data/stages/%s.tres" % String(stage)) as StageTheme
	if st:  # 우두머리 구역 바닥·보정 그대로 (마지막 구역), 우두머리도 그 무대 것
		ZoneLook.apply(main.get_node_or_null("Arena") as Arena, st.zones[st.zones.size() - 1], st)
		sp.boss_data = st.boss
	var boss := sp.spawn_boss()
	var atk: EnemyAttackData = null
	for p in BossRuleCheck.all_attacks(boss.data):
		if p.resource_scene_unique_id == skill_id:
			atk = p
	if atk == null:  # 난이도 배율(DifficultyCurve)이 데이터를 복사하면 하위 리소스 id가 사라진다: 여러 자리 표시 기술 첫째로
		for p in BossRuleCheck.all_attacks(boss.data):
			if p.marks != null and (skill_id if skill_id == "control" else "multi") in p.draw_tags:  # 기술 자리에 control을 주면 제어 표시
				atk = p
				break
	if atk == null:
		print("[look-shot] no attack ", skill_id)
		quit(1)
		return
	await _wait(4.0)
	for k in 2:  # 같은 기술·같은 때(예고 0.7)에 한 장씩: 앞은 지금 바닥, 뒤는 보정 바닥
		if k == 1:
			PhaseLook.apply(sp, look, 0.0)
		boss.attack.cancel()
		boss.global_position = player.global_position + Vector2(0, -dist)
		boss.attack.set_patterns([atk])
		boss.attack.hold_left = 0.0
		await _until(func() -> bool: return boss.attack.state == EnemyAttack.State.WINDUP and boss.attack.data == atk, 8.0)
		await _wait(atk.windup * 0.7)
		await _shot("%s_%s" % [String(stage), "before" if k == 0 else "after"])
		await _until(func() -> bool: return boss.attack.state != EnemyAttack.State.WINDUP, 3.0)
		await _wait(2.5)
	print("[look-shot] done")
	quit()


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
