extends SceneTree
## 칼바람 그림자 전후 영상 (사용자 12-23): 시전하고 가만히 → 시전하고 걸어 나감(진짜 터치 끌기) → 시전하고 내닫음, 세 장면을 이어 약 8초.
## 전 = leave_input 0 (떠남 끔 = 예전 그대로), 후 = 지금. 같은 씨앗·같은 자리. <폴더>/before·after에 f_000.png… + times.txt.
## 장면마다 칼질 구간의 그리기 호출을 "KALSHADOW <판> <장면> draws <평균> max <최대>"로, 그림자 그림만 뺀 판(noshadow)은 숫자만.
## --fixed-fps 30으로 찍는다 (느린 클라우드 러너에서도 게임 시간이 고르게): capture.yml -f fixed_fps=30.
## godot --path . --fixed-fps 30 --resolution 720x1280 -s res://tools/shots/kalbaram_shadow_gif.gd -- <출력 폴더> [기술 단계=2] [판=before,after,noshadow (+로 이음)]

const SCENES := ["stay", "walk", "dash"]
const SECONDS := 2.7
const START := 0.35
const AT := Vector2(360, 900)

var main: Node
var player: Player
var caster: SkillCaster
var spawner: EnemySpawner
var ctrl: TouchController
var home := Vector2.ZERO
var stick := AT


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	GameSettings.settings_path = OS.get_user_data_dir() + "/probe_settings_%d.cfg" % OS.get_process_id()
	ShotStage.skip_menus()
	GameSettings.enemy_hp_bars = false
	for tip in TipList.get_default().tips:  # 첫 안내 띠가 그림자를 가리지 않게
		GameSettings.tips_seen.append(String(tip.id))
	GameSettings.save_settings()
	FightRng._rng.seed = 5  # 항아리 자리가 실행마다 같게
	main = load("res://scenes/main.tscn").instantiate()
	root.add_child(main)
	await process_frame
	spawner = main.get_node("EnemySpawner") as EnemySpawner
	player = main.get_node("Player") as Player
	caster = player.get_node("SkillCaster") as SkillCaster
	ctrl = main.get_node("TouchController") as TouchController
	for i in 150:  # 판 시작 간판이 걷히게
		await physics_frame
		player.health.current = player.health.max
	if spawner.waves:
		spawner.waves.phase = WaveRunner.Phase.BOSS
	spawner.active = false
	home = player.global_position
	var storm := caster.kit.charge as BladeStormSkill
	storm.vfx_level = int(a[1]) if a.size() > 1 else 2
	var leave := storm.leave_input
	var shadow := storm.look.shadow
	for mode: String in (a[2] if a.size() > 2 else "before+after+noshadow").split("+"):
		storm.leave_input = 0.0 if mode == "before" else leave
		storm.look.shadow = null if mode == "noshadow" else shadow
		await _film(mode, "" if mode == "noshadow" else "%s/%s" % [a[0], mode])
	quit()


func _film(mode: String, out: String) -> void:
	if out != "":
		DirAccess.make_dir_recursive_absolute(out)
	var times := PackedStringArray()
	var n := 0
	for sc: String in SCENES:
		await _reset()
		var t := 0.0
		var step := 0
		var draws: Array[int] = []
		while t < SECONDS:
			step = _act(sc, t, step)
			await RenderingServer.frame_post_draw
			if t > START + 0.3 and t < START + 1.5:
				draws.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
			if out != "":
				root.get_texture().get_image().save_png("%s/f_%03d.png" % [out, n])
				times.append("%d" % roundi(n * 1000.0 / 30.0))
				n += 1
			await process_frame
			player.health.current = player.health.max
			t += root.get_process_delta_time()
		_touch(false)
		var sum := 0
		for d in draws:
			sum += d
		print("KALSHADOW %s %s draws %.1f max %d hero_moved %.0f" % [mode, sc, sum / maxf(draws.size(), 1.0), draws.max(),
			player.global_position.distance_to(home)])
	if out != "":
		var f := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
		f.store_string("\n".join(times) + "\n")


## 장면 한 프레임: 시전 → 0.25초 뒤 새 손가락을 대고 끌어 걷기 (오른쪽 → 아래 → 왼쪽으로 돌며), 또는 내닫기 둘.
func _act(sc: String, t: float, step: int) -> int:
	if step == 0 and t >= START:
		caster.reset_cooldown(SkillCaster.Slot.CHARGE)
		caster.cast(SkillCaster.Slot.CHARGE, 1.0)
		return 1
	var since := t - START - 0.25
	if since < 0.0 or sc == "stay":
		return step
	if sc == "dash":
		if step == 1:
			player.request_dash(Vector2(0.75, 0.66))
			return 2
		if step == 2 and since > 0.45:
			player.request_dash(Vector2.LEFT)
			return 3
		return step
	if step == 1:
		stick = AT
		_touch(true)
		stick = AT + Vector2(44, 0)  # 같은 프레임에 바로 끈다: 누름 판정은 실제 시계라 느린 러너에선 다음 프레임이 이미 '꾹'
		_drag()
		return 2
	if since < 1.5:
		var want := AT + Vector2.from_angle(clampf(since * 2.6 - 0.2, 0.0, PI)) * 60.0
		stick = stick.move_toward(want, 22.0)
		_drag()
	elif step == 2:
		_touch(false)
		return 3
	return step


func _drag() -> void:
	var e := InputEventScreenDrag.new()
	e.index = 0
	e.position = stick
	ctrl.handle_event(e, Time.get_ticks_usec() / 1_000_000.0)


func _touch(on: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = 0
	e.position = stick
	e.pressed = on
	ctrl.handle_event(e, Time.get_ticks_usec() / 1_000_000.0)


## 같은 자리·같은 씨앗·같은 적 (앞쪽 부채 안 여섯, 제자리).
func _reset() -> void:
	for i in 40:
		await physics_frame
	for c in spawner.get_children():
		if c is Enemy:
			c.free()
	seed(7)
	VfxRng.seed_for_test(7)
	player.halt()
	caster.dash_auto.walk.reset()  # 걸음 기운: 긴 내닫기로 그림자가 화면 밖에 나가지 않게
	player.global_position = home
	player.facing = Vector2.UP
	caster.aim.active = true
	caster.aim.dir = Vector2.UP
	var cam := player.get_node_or_null("Camera2D") as Camera2D
	if cam:
		cam.reset_smoothing()
	var st := load("res://data/stages/hansan_1592.tres") as StageTheme
	var d: EnemyData = st.waves.waves[0].enemies[0]
	for i in 6:
		var e := spawner.spawn_at(d, home + Vector2.from_angle(lerpf(-PI * 0.88, -PI * 0.12, i / 5.0)) * (225.0 + 55.0 * (i % 2)))
		if e:
			e.speed_mult = 0.0
			e.health.max = 99999
			e.health.current = 99999
	for i in 20:
		await physics_frame
	player.dash.charges = player.dash.max_charges
