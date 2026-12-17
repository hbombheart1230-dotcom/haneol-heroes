extends SceneTree
## 광개토 평타·뇌진격 몸 동작 미리보기 (동작 안 가 12-16, air_juggle_gif.gd에서 띄우기 빼고): 만주 장면에서
## 2타 → 3타 → 마무리 뇌진격 → 2타를 잰 박자(2→3 0.53, 3→마무리 0.67, 마무리→2 0.55)로 하는 동안 프레임을 <출력 폴더>/f_000.png…와 times.txt로.
## 왜군 졸병 다섯 + 정예 하나 (움직이지 않음). GIF는 tools/shots/frames_to_gif.py. 표시: s = 탭, h = 적이 피해를 입음.
## godot --path . --resolution 720x1280 -s res://tools/shots/gw_combo_gif.gd -- <출력 폴더> [slow=0.25] [2d]
## 2d: 3D를 끄고 구운 시트로 그린다 (3D 없는 기기의 예비 그림 확인).

const CROP := Vector2i(720, 720)
## 동작 시각 (게임 초): 2타 → 3타 → 마무리 뇌진격 → 2타.
## 자동 평타가 탭을 먹지 않게 자동은 멈추고 동작을 바로 부른다 (TapChain과 같은 cast·manual_strike).
const TAPS := [0.2, 0.73, 1.4, 1.95]
const SECONDS := 2.6


func _initialize() -> void:
	_run()


func _run() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var slow := float(a[1]) if a.size() > 1 else 0.25
	DirAccess.make_dir_recursive_absolute(out)
	if a.size() > 2 and a[2] == "2d":
		ProjectSettings.set_setting("hh/art/live3d", false)
	GameSettings.settings_path = "user://gw_combo_gif_none.cfg"  # 내 저장(마지막 영웅)이 고른 영웅을 덮어쓰지 않게 — 없는 파일
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	await _wait(3.2)
	var hud := main.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var player := main.get_node("Player") as Player
	print("GWGIF hero=%s" % player.hero.id)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := player.get_node("AutoAttack") as AutoAttack
	atk.hold_auto(999.0)
	var spot := ShotStage.brazier_spot(main) + Vector2(-80, 160)
	ShotStage.move_hero(main, spot)
	player.grant_invulnerability(999.0)
	player.facing = Vector2.RIGHT
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.active = false
	var hurt := [0]
	var spots := [Vector2(95, -10), Vector2(140, 50), Vector2(150, -70), Vector2(200, 10), Vector2(110, 100), Vector2(215, -60)]
	for i in spots.size():
		var path := "res://data/enemies/waegun_elite.tres" if i == 5 else "res://data/enemies/waegun_soldier.tres"
		var e := sp.spawn_at(load(path), spot + (spots[i] as Vector2))
		e.health.max = 99999
		e.health.current = 99999
		e.data = e.data.duplicate()
		e.data.move_speed = 0.0
		e.health.damaged.connect(func(_a: Variant, _b: Variant, _c: Variant, _d: Variant, _e: Variant, applied: int) -> void:
			if applied > 0:
				hurt[0] += 1)
	await _wait(0.3)
	var lines: PackedStringArray = []
	var shots: Array[Image] = []
	Engine.time_scale = slow
	var clock := [0.0]  # 게임 시각 (물리 걸음 delta 합): 명중 멈춤이 time_scale을 1로 되돌려도 어긋나지 않게
	physics_frame.connect(func() -> void: clock[0] += 1.0 / Engine.physics_ticks_per_second * Engine.time_scale)
	var next := 0
	var last_hurt := 0
	while clock[0] < SECONDS:
		if is_equal_approx(Engine.time_scale, 1.0):
			Engine.time_scale = slow  # 명중 멈춤이 끝나며 1로 되돌린 것을 다시 느리게
		var game_t: float = clock[0]
		var tag := ""
		if next < TAPS.size() and game_t >= float(TAPS[next]):
			_move(caster, atk, next)
			next += 1
			tag = "s"
		await RenderingServer.frame_post_draw
		if hurt[0] > last_hurt:
			tag += "h"
			last_hurt = hurt[0]
		var img := root.get_texture().get_image()
		var center := Vector2i(player.get_global_transform_with_canvas().origin + Vector2(60, -130))  # 영웅 오른쪽 위: 적과 영웅이 함께
		var r := Rect2i(center - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		shots.append(img.get_region(r))
		lines.append("%d %s" % [int(clock[0] * 1000.0), tag])
	Engine.time_scale = 1.0
	for k in shots.size():
		shots[k].save_png("%s/f_%03d.png" % [out, k])
	var f := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	print("GWGIF frames=%d hurt=%d" % [shots.size(), hurt[0]])
	quit()


func _move(caster: SkillCaster, atk: AutoAttack, i: int) -> void:
	match i:
		0, 3: atk.manual_strike(2, false)
		1: atk.manual_strike(3, false)
		2:
			caster.cast(SkillCaster.Slot.TAP, 0.0, caster.kit.combo_finisher_mult, caster.kit.tap.cooldown)


func _wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sec * 1000.0):
		await process_frame
