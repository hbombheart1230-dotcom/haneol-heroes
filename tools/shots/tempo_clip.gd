extends SceneTree
## 영웅 동작 빠르기 영상 (12-24 "빨리감기 느낌" 전후): 서기 → 평타 3타 → 마무리 두 바퀴 → 옆·아래 달리기 → 달리며 평타 → 내닫기 → 기 모으기를
## 프레임마다 png로 (영웅 둘레 CROP). 같은 씨·같은 틀 수라 옛 커밋과 나란히 놓을 수 있다. 줄마다 [tempo] 틀·동작·동작 시각·사건.
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/tempo_clip.gd -- <출력 폴더> <영웅> [빠른 칼 장수=0] [판=full|updown|crowd] [old]
## updown = 위·아래 적에게 한 바퀴씩, crowd = 적 열둘 가운데서, old = 12-24 앞 동작 자료로 (같은 판 앞뒤 견주기).

const FPS := 60.0
const CROP := Vector2i(420, 420)
const STAGES := {&"yi_sun_sin": &"hansan_1592", &"sejong": &"gyeongbokgung_1433", &"gwanggaeto": &"manchuria_395"}

var _tick := 0
var _ev := ""
var _scene := "full"


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var hero := StringName(a[1])
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/tempo_clip_%d.cfg" % OS.get_process_id()
	seed(4)
	_scene = a[3] if a.size() > 3 else "full"
	if a.size() > 4 and a[4] == "old":
		_old_data(hero)
	process_frame.connect(func() -> void: _tick += 1)
	GameTime.clock = func() -> int: return int(_tick * 1000.0 / FPS)  # 멈칫이 그림 틀 수대로
	var main: Node = await ShotStage.open(self, STAGES.get(hero, &"hansan_1592"), hero)
	var player := main.get_node("Player") as Player
	player.grant_invulnerability(99999.0)
	var sp := main.get_node("EnemySpawner") as EnemySpawner
	sp.waves.phase = WaveRunner.Phase.BOSS
	for n in main.find_children("*", "Node", true, false):
		if n is StageHazards or n is BattleEvent or n is AllyShow:
			n.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 200:
		await process_frame
	for c in sp.get_children():
		if c is Enemy:
			c.queue_free()
	var spot := ShotStage.brazier_spot(main) + Vector2(0, 200)
	ShotStage.move_hero(main, spot)
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := caster.auto_attack()
	if a.size() > 2:
		var k := pow(0.83, int(a[2]))
		atk.stats().melee_interval *= k
		atk.stats().ranged_interval *= k
		player.hero.kit.quick_cards = float(a[2])
	var ranged: bool = player.hero.kit.ranged_taps
	var foe := sp.spawn_at(load("res://data/enemies/waegun_heavy.tres") as EnemyData, spot + Vector2(150 if ranged else 95, 10))
	foe.health.max = 9999999
	foe.health.current = 9999999
	foe.attack = null
	foe.speed_mult = 0.0
	player.facing = Vector2.RIGHT
	if _scene == "crowd":
		for i in 11:
			var m := sp.spawn_at(load("res://data/enemies/waegun_soldier.tres") as EnemyData, spot + Vector2.from_angle(TAU * (i + 0.5) / 11.0) * (110.0 + 45.0 * (i % 3)))
			m.health.max = 9999999
			m.health.current = 9999999
			m.attack = null
	atk.melee_windup.connect(func(_d: Vector2) -> void: _ev += "start%d " % atk.chain_step)
	atk.ranged_windup.connect(func(_d: Vector2) -> void: _ev += "throw%d " % atk.ranged_step)
	atk.melee_swung.connect(func(_d: Vector2, _h: int) -> void: _ev += "CONTACT ")
	atk.projectile_fired.connect(func(_p: Projectile) -> void: _ev += "CONTACT ")
	caster.skill_started.connect(func(_s: int, d: SkillDef) -> void: _ev += "skill:%s " % d.id)
	for i in 20:
		await process_frame
	var times := PackedStringArray()
	var home := foe.global_position
	for f in (500 if _scene == "full" else 200):
		_script_step(f, player, caster, atk)
		if _scene == "updown":
			foe.global_position = player.global_position + Vector2(0, -1 if f < 100 else 1) * (150.0 if ranged else 95.0)
		elif f < 210:
			foe.global_position = home
		await RenderingServer.frame_post_draw
		_log(f, player)
		var img := root.get_texture().get_image()
		var at := root.get_canvas_transform() * player.global_position
		var c := (Vector2i(at) - CROP / 2 + Vector2i(0, -30)).clamp(Vector2i.ZERO, img.get_size() - CROP)
		img.get_region(Rect2i(c, CROP)).save_png("%s/f_%03d.png" % [out, f])
		times.append(str(int(f * 1000.0 / FPS)))
		await process_frame
	var tf := FileAccess.open(out + "/times.txt", FileAccess.WRITE)
	tf.store_string("\n".join(times))
	tf.close()
	GameTime.clock = Callable()
	quit()


## 12-24 앞의 동작 자료 (한 배율로 눌러 담던 것): 읽힌 자료를 메모리에서만 바꾼다.
func _old_data(hero: StringName) -> void:
	var d: Live3DHeroData = load("res://data/live3d/%s.tres" % hero)
	var dir := "res://assets/live3d/%s/anims/" % hero
	var was := {&"yi_sun_sin": {
			"attack": ["web_weaponcombo1", [0.33, 0.5, 0.66, 0.8, 0.93, 1.07]],
			"attack2": ["doublecomboattack", [1.1, 1.3, 1.5, 1.83, 1.92, 2.02]],
			"attack3": ["web_weaponcombo1", [1.73, 2.0, 2.27, 2.47, 2.55, 2.6]]},
		&"sejong": {"throw": ["magesoellcast4", [], 0.0, 2.2], "throw2": ["magesoellcast3", [], 0.4, 1.4],
			"throw3": ["magesoellcast6", [], 0.2, 1.3], "cast_tap": ["chargedspellcast1", [], 1.5, 3.3]}}
	d.run_side_mult = 1.0
	d.walk_casts = false
	for i in d.clips.size():
		var w: Array = (was.get(hero, {}) as Dictionary).get(d.clips[i]["key"], [])
		if w.is_empty():
			continue
		var c := {"key": d.clips[i]["key"], "file": dir + w[0] + ".res", "loop": false}
		if not (w[1] as Array).is_empty():
			c["times"] = w[1]
			c["start"] = w[1][0]
			c["end"] = w[1][-1]
		else:
			c["start"] = w[2]
			c["end"] = w[3]
		d.clips[i] = c
	set_meta(&"keep_live", d)  # 캐시에서 풀리지 않게


## 틀 번호 → 손 입력.
func _script_step(f: int, player: Player, caster: SkillCaster, atk: AutoAttack) -> void:
	atk.hold_auto(0.2)  # 손 탭만 (자동 평타가 박자를 흐리지 않게)
	player.move_input = Vector2.ZERO
	if f >= 215 and f < 250:
		player.move_input = Vector2.LEFT
	elif f >= 250 and f < 280:
		player.move_input = Vector2.DOWN
	elif f >= 280 and f < 340:
		player.move_input = Vector2.RIGHT
	if (f >= 10 and f < 190) or (_scene == "full" and f >= 285 and f < 335):
		if atk.can_manual(caster.tap_gap()):
			caster.combo_tap()
	if f == 355:
		player.request_dash(Vector2.LEFT)
	if f == 395:
		caster.on_press(0, f / FPS)
	if f == 460:
		caster.on_release(0, f / FPS)


func _log(f: int, player: Player) -> void:
	var view := player.get_node("PlayerView") as PlayerView
	var rig: Node = view.get("rig")
	var anim: String = rig.body_anim() if rig else ""
	var tree: AnimationTree = rig.tree if rig else null
	var up: String = rig.get("_upper") if rig and rig.upper_weight() > 0.0 else ""
	print("[tempo] %d %s %.3f up=%s %.3f v=%.0f %s" % [f, anim, float(tree.get("parameters/body_%s/current_position" % anim)) if tree else -1.0,
		up, float(tree.get("parameters/upper_%s/current_position" % up)) if up != "" else -1.0, player.walk_velocity().length(), _ev])
	_ev = ""
	var fx := view.get_node_or_null(^"BladeTrailFx") as BladeTrailFx
	if fx and not fx._pts.is_empty():
		var q: Dictionary = fx._pts[-1]
		print("[trail] %d %d %.1f %.1f %.1f %.1f" % [f, int(float(q["t"]) * 1000.0), q["tip"].x, q["tip"].y, q["base"].x, q["base"].y])
