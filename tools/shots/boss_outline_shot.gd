extends SceneTree
## 우두머리 먹 테두리·발밑 고리·대비색 전·후 (알파 시험 "우두머리·중간 우두머리가 배경·몹보다 두드러지게", BossInk):
## 실제 main 장면 그 전장에서 우두머리 + 중간 우두머리 하나 + 잡몹 넷을 세우고
##   off     : 먹 테두리·고리·대비색 끔 (지금까지 모습)
##   on      : 켬 (data/feel/boss_ink.tres)
##   windup  : 켠 채 우두머리 예고 중 (고리가 옅어지고 예고가 보이는지)
## godot --path . --resolution 720x1280 -s res://tools/shots/boss_outline_shot.gd -- <out 폴더> <무대 id>

const MIDS := {&"hansan_1592": "waegun_gunner_captain", &"manchuria_395": "khitan_bow_captain",
	&"gyeongbokgung_1433": "jurchen_bow_captain", &"chochungdo": "cc_hopper_captain"}
const TRASH := {&"hansan_1592": "waegun_soldier", &"manchuria_395": "chaser",
	&"gyeongbokgung_1433": "jurchen_soldier", &"chochungdo": "cc_grasshopper"}

var main: Node


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var stage := StringName(a[1] if a.size() > 1 else "hansan_1592")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	main = await ShotStage.open(self, stage, &"yi_sun_sin")
	for i in 420:
		await process_frame
	var st: StageTheme = main.run_config.stage
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(9999.0)
	var at := player.global_position
	var d := BossInk.data()
	var keep := [d.boss_outline_alpha, d.mid_outline_alpha, d.boss_ring_alpha, d.mid_ring_alpha]
	var keep_col := BossInk.stage_color  # 대비색 (전장 데이터)
	for v: String in ["off", "on", "windup"]:
		for e in sp.get_children():
			if e is Enemy:
				e.free()
		var on: bool = v != "off"
		d.boss_outline_alpha = keep[0] if on else 0.0
		d.mid_outline_alpha = keep[1] if on else 0.0
		d.boss_ring_alpha = keep[2] if on else 0.0
		d.mid_ring_alpha = keep[3] if on else 0.0
		BossInk.stage_color = keep_col if on else Color(0, 0, 0, 0)
		EnemyLook._cache.clear()  # 재질을 새 값으로 다시
		var all: Array[Enemy] = []
		var b := sp.spawn_at(st.boss, at + Vector2(0, -330)) as Enemy
		all.append(b)
		all.append(sp.spawn_at(load("res://data/enemies/%s.tres" % MIDS[stage]), at + Vector2(-210, -120)) as Enemy)
		var td: EnemyData = load("res://data/enemies/%s.tres" % TRASH[stage])
		for p in [Vector2(170, -130), Vector2(230, -40), Vector2(-120, 20), Vector2(110, 60)]:
			all.append(sp.spawn_at(td, at + p) as Enemy)
		for e in all:
			if e and v != "windup":
				e.set_physics_process(false)
				e.target = null
		var waited := 0
		if v == "windup" and b:
			while waited < 900 and not (b.attack.state == EnemyAttack.State.WINDUP and b.attack.windup_ratio() > 0.55):
				await physics_frame
				waited += 1
		for i in 3 if v == "windup" else 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s_%s.png" % [out, stage, v])
		var m: ShaderMaterial = (b.sprite.material as ShaderMaterial) if b else null
		print("SHOT %s %s live3d=%s ink=%s ring=%s waited=%d" % [stage, v, EnemySprite3D.rig_of(b) != null if b else false,
			m.get_shader_parameter("ink_outline_alpha") if m else "-", BossInk.ring_alpha(b) if b else 0.0, waited])
	quit()
