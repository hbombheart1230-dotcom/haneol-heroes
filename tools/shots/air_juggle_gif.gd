extends SceneTree
## 띄워서 패기 미리보기 (광개토 안 B, 12-16): 실제 만주 장면에서 광개토가 탭 연타로 2타·3타 → 마무리 뇌진격(끌어 모아 띄움)
## → 2타(공중 다시 띄움) → 3타(내리꽂기)를 하는 동안 그린 프레임을 <출력 폴더>/f_000.png…와 times.txt로 남긴다.
## 왜군 졸병 다섯 + 정예 하나 (정예는 안 뜸). GIF는 tools/shots/frames_to_gif.py. 표시: s = 탭, h = 적이 피해를 입음.
## 찍는 동안 게임을 slow배 느리게 (창 읽기가 느려 칸이 모자라서). 시각은 물리 걸음으로 센 게임 초. HH_AP_AIR_JUGGLE=0이면 끈 쪽.
## godot --path . --resolution 720x1280 -s res://tools/shots/air_juggle_gif.gd -- <출력 폴더> [slow=0.25]

const CROP := Vector2i(720, 720)
## 동작 시각 (게임 초): 마무리 뇌진격(끌어 모아 띄움) → 2타(공중 다시 띄움) → 3타(내리꽂기). 재본 박자 0.37·0.53 근처.
## 자동 평타가 탭을 먹지 않게 자동은 멈추고 동작을 바로 부른다 (TapChain과 같은 cast·manual_strike).
var TAPS := [0.2, 0.57, 1.1]
var SECONDS := 2.2
## HH_SHOT_BEAT=1: 실제 박자 (12-17 띄우기 박자): 뇌진격 → 1타 → 2타 → 3타, 평타 간격 0.645초 (0.7 × 0.921).
## HH_AIR_BEAT=0|1: 시험 스위치 '띄우기 박자' 지금/가.
var _steps := [2, 3]


func _initialize() -> void:
	_run()


func _run() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var slow := float(a[1]) if a.size() > 1 else 0.25
	var full := a.size() > 2 and a[2] == "full"  # 화면 전체 (폰 세로 720x1280 그대로)
	DirAccess.make_dir_recursive_absolute(out)
	if OS.get_environment("HH_SHOT_BEAT") == "1":
		TAPS = [0.2, 0.55, 1.195, 1.84]
		SECONDS = 2.9
		_steps = [1, 2, 3]
	if OS.get_environment("HH_AIR_BEAT") != "":
		TestToggles.force(&"air_beat", int(OS.get_environment("HH_AIR_BEAT")))
	print("AIRGIF air float=%.2f drop_after=%.2f" % [AirJuggle.data().float_time, AirJuggle.data().drop_after])
	GameSettings.settings_path = "user://air_juggle_gif_none.cfg"  # 내 저장(마지막 영웅)이 고른 영웅을 덮어쓰지 않게 — 없는 파일
	var main: Node = await ShotStage.open(self, &"manchuria_395", &"gwanggaeto")
	await _wait(3.2)
	var hud := main.get_node_or_null("HUD") as CanvasLayer
	if hud:
		hud.visible = false
	var player := main.get_node("Player") as Player
	print("AIRGIF hero=%s view=%s" % [player.hero.id, player.get_node("PlayerView").get_script().resource_path if player.has_node("PlayerView") else "?"])
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := player.get_node("AutoAttack") as AutoAttack
	atk.hold_auto(999.0)
	var spot := player.global_position if full else ShotStage.brazier_spot(main) + Vector2(-80, 160)  # 전체 화면: 판 시작점 (카메라가 경기장 끝에 걸려 영웅이 화면 위에 붙지 않게)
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
	var heights: PackedStringArray = []  # 적마다 공중 높이 (px) — heights.txt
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
		var center := Vector2i(player.get_global_transform_with_canvas().origin + Vector2(60, -130))  # 영웅 오른쪽 위: 뜬 적 머리 위 여백
		var r := Rect2i(Vector2i.ZERO, img.get_size()) if full else Rect2i(center - CROP / 2, CROP).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
		shots.append(img.get_region(r))
		lines.append("%d %s" % [int(clock[0] * 1000.0), tag])
		var hs := PackedStringArray()
		for e: Enemy in sp.get_tree().get_nodes_in_group("enemies"):
			hs.append("%d" % AirJuggle.height(e))
		heights.append(" ".join(hs))
	Engine.time_scale = 1.0
	for k in shots.size():
		shots[k].save_png("%s/f_%03d.png" % [out, k])
	var f := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	f.store_string("\n".join(lines))
	f.close()
	var hf := FileAccess.open(out + "/heights.txt", FileAccess.WRITE)
	hf.store_string("\n".join(heights))
	hf.close()
	print("AIRGIF frames=%d hurt=%d" % [shots.size(), hurt[0]])
	quit()


func _move(caster: SkillCaster, atk: AutoAttack, i: int) -> void:
	if i == 0:
		caster.cast(SkillCaster.Slot.TAP, 0.0, caster.kit.combo_finisher_mult, caster.kit.tap.cooldown)
	else:
		atk.manual_strike(int(_steps[i - 1]), false)


func _wait(sec: float) -> void:
	var t := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t < int(sec * 1000.0):
		await process_frame
