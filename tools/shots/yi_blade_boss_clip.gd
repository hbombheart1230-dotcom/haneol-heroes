extends SceneTree
## 순신 해룡참 앞뒤 비교 영상 (12-23 메인 '계속 나오는 느낌'): 겹물결 3 + 빠른 칼 3 + 거듭 베기를 가진 순신이 큰 적을 10초 탭 연타(0.2초)로 친다.
## 프레임 → <출력 폴더>/f_000.png…, times.txt (두 칸에 한 칸 저장). 표시: s = 해룡참 시작, h = 피해.
## godot --path . --resolution 720x1280 -s res://tools/shots/yi_blade_boss_clip.gd -- <출력 폴더> [secs=10] [slow=1.0]

const CROP := Vector2i(480, 480)
const TAP_GAP := 0.2


func _initialize() -> void:
	_run()


func _run() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var secs := float(a[1]) if a.size() > 1 else 10.0
	var slow := float(a[2]) if a.size() > 2 else 1.0
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = "user://yi_blade_clip_none.cfg"
	var main: Node = await ShotStage.open(self, &"noryang_1598", &"yi_sun_sin")
	await _wait(3.2)
	var hud := main.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var player := main.get_node("Player") as Player
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := player.get_node("AutoAttack") as AutoAttack
	var build: RunBuild = main.build
	for pr: Array in [[&"haeryong_deep", 3], [&"blade", 3], [&"major_whirl", 1]]:
		var u := BossRush.find(player.hero, pr[0] as StringName)
		if u == null:
			print("CLIP card not found ", pr[0])
			continue
		for i in int(pr[1]):
			build.apply(u)
	var spot := ShotStage.dark_spot(main, 700.0)  # 어두운 바닥: 그림이 묻히지 않게
	ShotStage.move_hero(main, spot)
	player.grant_invulnerability(999.0)
	player.facing = Vector2.RIGHT
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var hurt := [0]
	for foe: Array in [[Vector2(150, 0), true], [Vector2(70, -200), false], [Vector2(200, 190), false]]:  # 큰 적 하나 + 졸병 둘, 떨어뜨려
		var path := "res://data/enemies/waegun_elite.tres" if foe[1] else "res://data/enemies/waegun_soldier.tres"
		var e := sp.spawn_at(load(path), spot + (foe[0] as Vector2))
		e.health.max = 9999999
		e.health.current = 9999999
		e.data = e.data.duplicate()
		e.data.move_speed = 0.0
		e.data.attack = null
		e.set_physics_process(false)  # 허수아비: 공격·예고·걷기 없음
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void:
			if applied > 0:
				hurt[0] += 1)
	var casts := [0]
	caster.skill_started.connect(func(slot: int, _d: SkillDef) -> void:
		if slot == SkillCaster.Slot.TAP:
			casts[0] += 1)
	await _wait(0.3)
	var lines: PackedStringArray = []
	var shots: Array[Image] = []
	Engine.time_scale = slow
	var clock := [0.0]
	physics_frame.connect(func() -> void: clock[0] += 1.0 / Engine.physics_ticks_per_second * Engine.time_scale)
	var tap_t := 0.0
	var last_hurt := 0
	var last_casts := 0
	var k := 0
	while clock[0] < secs:
		if is_equal_approx(Engine.time_scale, 1.0) and slow != 1.0:
			Engine.time_scale = slow
		if clock[0] >= tap_t:
			tap_t = clock[0] + TAP_GAP
			caster.combo_tap()
		await RenderingServer.frame_post_draw
		k += 1
		if k % 2 == 0:
			var tag := ""
			if casts[0] > last_casts:
				tag += "s"
				last_casts = casts[0]
			if hurt[0] > last_hurt:
				tag += "h"
				last_hurt = hurt[0]
			var img := root.get_texture().get_image()
			var center := Vector2i(player.get_global_transform_with_canvas().origin + Vector2(100, 0))
			var r := Rect2i(center - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
			shots.append(img.get_region(r))
			lines.append("%d %s" % [int(clock[0] * 1000.0), tag])
	Engine.time_scale = 1.0
	for i in shots.size():
		shots[i].save_png("%s/f_%03d.png" % [out, i])
	var f := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("YICLIP frames=%d hurt=%d haeryong=%d" % [shots.size(), hurt[0], casts[0]])
	quit()


func _wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sec * 1000.0):
		await process_frame
