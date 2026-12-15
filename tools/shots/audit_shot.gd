extends SceneTree
## 단순 도형 점검용: 영웅 넷이 각자 무대에서 적 여럿 가운데 기술 넷(탭·내닫기·모으기·반격)을 쏠 때와 평소 장면을 1080x2400으로 찍는다.
## godot --path . -s res://tools/shots/audit_shot.gd -- <출력 폴더> <영웅 id> <무대 id>
## 파일: <영웅>_idle.png, <영웅>_<칸>_a.png (시전 직후) _b.png (조금 뒤)

var sv: SubViewport


func _initialize() -> void:
	_run()

func _frames(n: int) -> void:
	for i in n:
		await process_frame
	await RenderingServer.frame_post_draw


func _boot(stage: StringName, hero: StringName) -> Node:
	GameSettings.settings_path = GameSettings.test_path()
	DirAccess.remove_absolute(GameSettings.settings_path)  # 앞 장면에서 저장된 설정이 섞이지 않게
	GameSettings.hero_stages = {}
	GameSettings.hero_clears = {}
	GameSettings.title_seen = true
	GameSettings.opening_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.hero_picked = true
	GameSettings.hero_id = hero
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.tutorial_enabled = false
	GameSettings.tutorial_done = true
	GameSettings.story_enabled = false
	GameSettings.enemy_hp_bars = true
	sv = SubViewport.new()
	sv.size = Vector2i(1080, 2400)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(sv)
	var main: Node = load("res://scenes/main.tscn").instantiate()
	sv.add_child(main)
	await _frames(20)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	if sp.waves:
		sp.waves.phase = WaveRunner.Phase.BOSS  # 물결 건너뛰기
	await _frames(120)
	for i in 6:  # 강화 고르기가 열리면 닫고, 띠가 사라질 때까지
		if main.seal_choice and main.seal_choice.is_open():
			main.seal_choice.pick(0)
		await _frames(60)
	return main


func _shot(dir: String, name: String) -> void:
	await _frames(3)
	sv.get_texture().get_image().save_png("%s/%s.png" % [dir, name])


func _hurt(e: Enemy, frac: float) -> void:
	e.health.current = int(e.health.max * frac)



func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var dir: String = args[0]
	var hero := StringName(args[1])
	var main := await _boot(StringName(args[2]), hero)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(999.0)
	var c := player.global_position
	var offs := [Vector2(-170, -230), Vector2(30, -300), Vector2(200, -240), Vector2(-40, -140), Vector2(260, -60), Vector2(-240, 60), Vector2(120, -120), Vector2(-120, -330)]
	for i in offs.size():
		var e := sp.spawn_at(sp.pick_data(), c + offs[i], Callable(), true)
		if e:
			e.set_physics_process(false)
	for i in 4:
		if main.seal_choice and main.seal_choice.is_open():
			main.seal_choice.pick(0)
		await _frames(30)
	await _shot(dir, "%s_idle" % hero)
	var sc := player.get_node("SkillCaster") as SkillCaster
	for slot in [SkillCaster.Slot.TAP, SkillCaster.Slot.DASH, SkillCaster.Slot.CHARGE, SkillCaster.Slot.COUNTER]:
		sc.reset_cooldown(slot)
		player.global_position = c
		sc.cast(slot, 1.0 if slot == SkillCaster.Slot.CHARGE else 0.0)
		await _frames(6)
		await _shot(dir, "%s_s%d_a" % [hero, slot])
		await _frames(14)
		await _shot(dir, "%s_s%d_b" % [hero, slot])
		await _frames(50)
	quit()
