extends SceneTree
## 간판 기술 난이도판 캡처 (BossLevels): 그 무대 우두머리에게 간판 기술 하나를 난이도 0·1·2로 시키고 3.5초 찍는다.
## 영웅은 체력을 크게 줘 죽지 않게 (무적이면 끌리거나 밀리지 않으므로), 예고 동안만 제자리에 붙잡는다.
## 만주 = 이어 달리는 말 돌진(밀치기), 경복궁 = 막아 두기 돌진(벽), 초충도 = 혀 끌기 뒤 늪(독), 한산 = 갈고리.
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_level_shot.gd -- <out 폴더> <무대 id> <난이도 0|1|2>

const HERO := {&"hansan_1592": &"yi_sun_sin", &"manchuria_395": &"gwanggaeto", &"gyeongbokgung_1433": &"sejong", &"chochungdo": &"shin_saimdang"}
## 우두머리 자리와 영웅 자리 (우두머리 기준 아래쪽).
const HERO_AT := {&"hansan_1592": Vector2(0, 540), &"manchuria_395": Vector2(60, 260), &"gyeongbokgung_1433": Vector2(140, 420), &"chochungdo": Vector2(0, 420)}


func _initialize() -> void:
	_run()


func _pick(stage: StringName, pats: Array) -> EnemyAttackData:
	for p: EnemyAttackData in pats:
		if p.level_up == null and not (p.follow_up and p.follow_up.level_up):
			continue
		match stage:
			&"manchuria_395":
				if p.kind == EnemyAttackData.Kind.CHARGE and p.follow_up and p.follow_up.push_distance > 0.0:
					return p
			&"gyeongbokgung_1433":
				if p.kind == EnemyAttackData.Kind.CHARGE and p.path_walls and p.follow_up == null:
					return p
			&"chochungdo":
				if p.kind == EnemyAttackData.Kind.PULL and p.patch_at_mouth and p.follow_up == null:
					return p
			_:
				if p.kind == EnemyAttackData.Kind.PULL and p.follow_up == null:
					return p
	return null


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1])
	var level := int(a[2]) if a.size() > 2 else 0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	seed(3)
	var main: Node = await ShotStage.open(self, stage, HERO.get(stage, &"yi_sun_sin"))
	for i in 200:
		await process_frame
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.health.max = 100000
	player.health.current = 100000
	sp.difficulty_mode = level
	sp.boss_data = BossLevels.apply(sp.boss_data, level)
	sp.waves.phase = WaveRunner.Phase.BOSS
	sp.active = true
	var e := sp.spawn_boss()
	var home := Vector2(0, -300)
	var hero: Vector2 = home + HERO_AT.get(stage, Vector2(0, 400))
	for i in 220:
		await process_frame
		if is_instance_valid(e):
			e.global_position = home
			if e.attack:
				e.attack.hold_left = 9.0
		player.global_position = hero
		player.health.current = 100000
	var all: Array = e.attack.patterns.duplicate()
	for ph in e.data.phases:
		all.append_array(ph.patterns)
	var pick := _pick(stage, all)
	e.attack.hold_left = 0.0
	e.attack.data = pick
	e.attack.state = EnemyAttack.State.READY
	e.attack.begin_windup(e.global_position, player)
	EnemyActions.on_windup(e)
	var shots: Array[Image] = []
	var lines := PackedStringArray()
	var t0 := Time.get_ticks_msec()
	var released := false
	var hp0 := player.health.current
	while Time.get_ticks_msec() - t0 < 3500:
		await RenderingServer.frame_post_draw
		if is_instance_valid(e) and e.attack.state == EnemyAttack.State.READY and not e.attack.is_chaining():
			e.attack.hold_left = 9.0  # 한 번(이어치기 포함)만
			released = true
		if not released and e.attack.state == EnemyAttack.State.WINDUP and not e.attack.is_chaining():
			player.global_position = hero
		if stage != &"chochungdo":
			player.health.current = 100000
		var img := root.get_texture().get_image()
		img.resize(360, 640, Image.INTERPOLATE_BILINEAR)
		shots.append(img)
		lines.append(str(Time.get_ticks_msec() - t0))
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var fl := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	fl.store_string("\n".join(lines))
	fl.close()
	var walls := 0
	for c in sp.get_children():
		if c is Enemy and pick and (c as Enemy).data == pick.path_walls:
			walls += 1
	print("[level-shot] %s level %d len %.0f push %.0f walls %d patch_hurt %.2f hero_hp_lost %d frames %d" % [stage, level,
		pick.length if pick else 0.0, (pick.follow_up.push_distance if pick and pick.follow_up else 0.0), walls,
		(pick.patch.hurt_frac if pick and pick.patch else 0.0), hp0 - player.health.current, shots.size()])
	quit()
