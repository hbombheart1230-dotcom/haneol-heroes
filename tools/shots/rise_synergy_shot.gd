extends SceneTree
## 시험판 13 "경복궁에서 솟아오르기·짝패가 안 보임" 확인 (실제 main):
##  1) 판을 그대로 굴려 첫 무리가 솟는 순간(먹 번짐)을 찍는다 — rise_a (솟기 시작 0.12초), rise_b (0.3초).
##  2) 물결을 멈추고 짝 두 패를 준 뒤 그 무대 잡몹 다섯에게 표식 기술 → 덤 기술 순으로 쏘고 찍는다 — mark, bonus.
##  결과 줄: [rise] 솟은 수·걸어 든 수, [syn] 켜진 짝 id, 덤 기술 피해 합.
## godot --path . --resolution 1080x1920 -s res://tools/shots/rise_synergy_shot.gd -- <출력 폴더> <무대 id> <영웅 id> <패1> <패2> <표식 칸> <덤 칸>
## 칸: TAP DASH CHARGE COUNTER (세종 별빛 글자 = star_more jeong_wide CHARGE TAP, 순신 젖은 바다 = pado_more haeil_big DASH CHARGE)

var main: Node
var out_dir := ""
var risen := 0
var walked := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	out_dir = a[0]
	var stage := StringName(a[1])
	var hero := StringName(a[2])
	DirAccess.make_dir_recursive_absolute(out_dir)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings.cfg"  # 사용자 설정을 건드리지 않게
	GameSettings.title_seen = true
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.stage_picked = true
	GameSettings.stage_id = stage
	GameSettings.hero_id = hero
	GameSettings.tutorial_done = true
	GameSettings.tutorial_enabled = false
	GameSettings.hero_picked = true
	GameSettings.opening_seen = true
	GameSettings.story_enabled = false
	GameSettings.hero_stages = {hero: stage}
	GameSettings.save_settings()
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	var bloom: Array = []
	sp.child_entered_tree.connect(func(n: Node) -> void:
		if n is SpawnEntry.RiseBloom:
			bloom.append(n)
		elif n is Enemy:
			(func() -> void:  # 솟기 표시는 만든 다음에 붙으므로 한 박자 뒤에 센다
				if is_instance_valid(n) and SpawnEntry.rising(n):
					risen += 1
				else:
					walked += 1).call_deferred())
	for i in 10:
		await process_frame
	player.grant_invulnerability(999.0)
	await _until(func() -> bool: return not bloom.is_empty(), 20.0)
	print("[rise] first bloom at %.2fs after start, blooms=%d" % [float(Time.get_ticks_msec()) / 1000.0, bloom.size()])
	await _wait(0.12)
	await _shot("rise_a")
	await _wait(0.18)
	await _shot("rise_b")
	await _wait(6.0)
	print("[rise] %s/%s risen=%d walked_or_warned=%d" % [stage, hero, risen, walked])
	# 2) 짝패
	sp.set_process(false)
	sp.set_physics_process(false)
	for c in sp.get_children():
		if c is Enemy:
			c.queue_free()
	await _close_picks()
	main.build.apply(_pick(StringName(a[3])))
	main.build.apply(_pick(StringName(a[4])))
	var ids: Array = SynergyState.active.map(func(s: SynergyDef) -> String: return String(s.id))
	print("[syn] active=%s" % str(ids))
	var foe: EnemyData = (sp.waves.data.waves[0] as WaveData).enemies[0]
	var p: Vector2 = player.global_position
	var foes: Array[Enemy] = []
	for i in 5:
		var e := sp.spawn_at(foe, p + Vector2(-110 + i * 55, -170 + (i % 2) * 60))
		e.health.max = 9999
		e.health.current = 9999
		e.set_physics_process(false)
		foes.append(e)
	player.facing = Vector2.UP
	var caster: SkillCaster = player.get_node("SkillCaster")
	caster.cast(SkillCaster.Slot.get(a[5]), 1.0)
	await _wait(0.6)
	await _shot("mark")
	var hp := 0
	for e in foes:
		hp += e.health.current
	caster.cast(SkillCaster.Slot.get(a[6]), 1.0)
	await _wait(0.25)
	await _shot("bonus")
	await _wait(1.5)
	var after := 0
	for e in foes:
		after += e.health.current if is_instance_valid(e) else 0
	var marked := foes.filter(func(e: Enemy) -> bool: return is_instance_valid(e) and not e.get_meta_list().filter(func(k: StringName) -> bool: return String(k).begins_with("syn")).is_empty()).size()
	print("[syn] %s/%s bonus_damage=%d marked_meta_left=%d" % [stage, hero, hp - after, marked])
	quit()


func _pick(id: StringName) -> UpgradeDef:
	for u in main.build.hero.upgrade_pool.upgrades:
		if u.id == id:
			return u
	push_error("no card " + String(id))
	return null


func _close_picks() -> void:
	var sc := main.get("seal_choice") as SealChoice
	var guard := 0
	while sc and guard < 10:
		if sc.is_open():
			sc.pick(0)
		await _wait(0.3)
		guard += 1
		if not sc.is_open():
			break


func _until(cond: Callable, limit: float) -> void:
	var t := 0.0
	while t < limit and not bool(cond.call()):
		await process_frame
		t += 1.0 / 60.0


func _shot(name: String) -> void:
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out_dir.path_join(name + ".png"))
	print("shot ", name)


func _wait(seconds: float) -> void:
	await create_timer(seconds, true, false, true).timeout
