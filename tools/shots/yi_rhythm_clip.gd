extends "res://tools/shots/hero_motion_clip.gd"
## 순신 칼질 리듬 재기 + 나란히 영상 (12-25 "빨리감기 작업하면서 리듬이 망가졌어"): 동작 자료를 바꿔 끼우며 같은 손 입력을 한 번에 —
## 손 평타 1-2-3 두 바퀴(가장 빠른 탭) → 자동 평타 → 파도격 → 칼바람 → 1-2-3-넷째 → 걸으며 1-2-3. 자료마다 <출력>/<판>/f_NNN.jpg + [beat] 줄
## (판 틀 구간 동작 | 몸 기준 칼끝 자리 cm | 가슴·엉덩이 돌기 | 멈칫 중 | 사건). 판 이름 dump = 영상 없이 원본 동작만 sources.json으로 (박자표를 밖에서 셈해 보려고).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/yi_rhythm_clip.gd -- <출력 폴더> [영웅=yi_sun_sin] 26 now ...
## 판 이름 = tools/shots/motion_old/yi_sun_sin_<판>.tres (26 = 판 23~27과 같은 자료), now = 지금 자료,
## leak·own = 지금 자료에 되찾기 끊기(release_own_swing)만 끄고·켠 것.

const SHOT := Vector2i(330, 440)
const SOURCES := ["doublecomboattack", "web_weaponcombo1", "righthandswordslash", "chargedupwardslash", "doublebladespin", "triplecomboattack", "web_weaponcombo", "idle"]
const END := 590

var _ev := ""
var _hero := &"yi_sun_sin"


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 2 and STAGES.has(StringName(a[1])):
		_hero = StringName(a[1])
		a.remove_at(1)
	GameSettings.settings_path = OS.get_user_data_dir() + "/yi_rhythm_%d.cfg" % OS.get_process_id()
	process_frame.connect(func() -> void: _tick += 1)
	GameTime.clock = func() -> int: return int(_tick * 1000.0 / FPS)
	var live: Live3DHeroData = load("res://data/live3d/%s.tres" % _hero)
	var now := live.duplicate(true)
	var main: Node = await ShotStage.open(self, STAGES[_hero], _hero)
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
	var spot := ShotStage.brazier_spot(main) + Vector2(-150, 200)
	ShotStage.move_hero(main, spot)
	var foe := sp.spawn_at(load("res://data/enemies/waegun_heavy.tres") as EnemyData, spot + Vector2(95, 10))
	foe.health.max = 9999999
	foe.health.current = 9999999
	foe.attack = null
	foe.speed_mult = 0.0
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := caster.auto_attack()
	atk.melee_windup.connect(func(_d: Vector2) -> void: _hits += 1; _ev += "start%d " % atk.chain_step)
	atk.melee_swung.connect(func(_d: Vector2, _h: int) -> void: _ev += "CONTACT ")
	caster.skill_started.connect(func(_s: int, d: SkillDef) -> void: _hits += 1; _ev += "skill:%s " % d.id)
	var view: Node = player.get_node("PlayerView")
	var bite := player.hero.blade_bite
	var stops := bite.stop_times.duplicate()
	for build in a.slice(1):
		if build in ["now", "dump", "leak", "own"]:
			_copy(now, live)
		else:
			_old_data(_hero, build)
		(load("res://scripts/art/live3d/live3d_library.gd") as GDScript).get("_cache").erase(live.resource_path)
		bite.stop_times = PackedFloat32Array([0.02, 0.02, 0.04]) if build == "26" else stops  # 판 27까지 3타 멈칫
		if build in ["leak", "own"]:  # 되찾기가 다음 타로 새는 것 (끄기·켜기)
			bite.release_own_swing = build == "own"
		view.call("refresh")
		await process_frame
		_to_model = Basis.IDENTITY
		_watch(view.rig)
		if build == "dump":
			_dump_sources(a[0], view)
			break
		DirAccess.make_dir_recursive_absolute("%s/%s" % [a[0], build])
		seed(4)
		player.facing = Vector2.RIGHT
		for i in 60:
			atk.hold_auto(0.2)
			await process_frame
		_ev = ""
		for f in END:
			_beat(f, player, caster, atk, foe, spot)
			await RenderingServer.frame_post_draw
			_line(build, f, player, view)
			var img := root.get_texture().get_image()
			var at := root.get_canvas_transform() * spot
			var c := (Vector2i(at) - SHOT / 2 + Vector2i(45, -50)).clamp(Vector2i.ZERO, img.get_size() - SHOT)
			img.get_region(Rect2i(c, SHOT)).save_jpg("%s/%s/f_%03d.jpg" % [a[0], build, f], 0.93)
			await process_frame
	GameTime.clock = Callable()
	quit()


func _copy(from: Live3DHeroData, to: Live3DHeroData) -> void:
	for p in from.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			to.set(p["name"], from.get(p["name"]))


## 틀 번호 → 손 입력. 손 평타는 여섯(1-2-3 두 바퀴)만, 넷째 기술은 안 나가게 연타 수를 비운다.
func _beat(f: int, player: Player, caster: SkillCaster, atk: AutoAttack, foe: Enemy, spot: Vector2) -> void:
	player.move_input = Vector2.ZERO
	var part := "tap" if f < 150 else "auto" if f < 290 else "pado" if f < 345 else "kal" if f < 420 else "four" if f < 520 else "walk"
	if part != _part:
		_part = part
		_hits = 0
		caster.combo.streak = 0
		caster.combo.step = 0
		if part == "pado":
			caster.cast(SkillCaster.Slot.DASH)
		elif part == "kal":
			caster.cast(SkillCaster.Slot.CHARGE, 1.0)
	player.global_position = spot
	foe.global_position = spot + Vector2(95, 10)
	if part != "four":
		caster.combo.streak = mini(caster.combo.streak, 2)
	if part == "walk":
		player.move_input = Vector2.RIGHT
	if part != "auto":
		atk.hold_auto(0.2)
	var want := 6 if part == "tap" and f >= 8 else 4 if part == "four" and f >= 428 else 3 if part == "walk" and f >= 530 else 0
	if _hits < want and atk.can_manual(caster.tap_gap()):
		caster.combo_tap()


## 몸(엉덩이·보는 쪽) 기준 칼끝 = 리듬, 화면의 칼끝 = 보이는 거리.
func _line(build: String, f: int, player: Player, view: Node) -> void:
	var fx := view.get_node_or_null(^"BladeTrailFx") as BladeTrailFx
	var tip := Vector3.ZERO
	var px := Vector2.ZERO
	if fx and fx._boned():
		var hand := _sk.get_bone_global_pose(_sk.find_bone(&"RightHand"))
		tip = _to_model * (hand * fx._tip)
		px = fx._to_world(_sk.global_transform * (hand * fx._tip)) - player.global_position
	var ch: Vector3 = _pose[&"Spine"][0]
	var hip: Vector3 = _pose[&"Hips"][0]
	print("[beat] %s %d %s %s | %.2f %.2f %.2f | %.1f %.1f | %.1f %.1f %.1f %.1f | stop=%.3f v=%.2f | %s" % [build, f, _part, view.rig.body_anim(),
		tip.x, tip.y, tip.z, px.x, px.y, ch.y, ch.x, hip.y, hip.x, view._hitstop_left, view.rig.body_speed(), _ev])
	_ev = ""


## 원본 동작의 뼈 돌기·자리 (60틀)와 뼈대: 밖에서 박자표·섞기를 그대로 셈해 칼끝 길을 미리 보려고.
func _dump_sources(out: String, view: Node) -> void:
	var fx := view.get_node(^"BladeTrailFx") as BladeTrailFx
	fx._boned()
	var res := {"tip": _nums(fx._tip), "to_model": _nums(_to_model.get_rotation_quaternion()), "bones": [], "clips": {}}
	for i in _sk.get_bone_count():
		var r := _sk.get_bone_rest(i)
		res["bones"].append([_sk.get_bone_name(i), _sk.get_bone_parent(i), _nums(r.basis.get_rotation_quaternion()), _nums(r.origin), _nums(r.basis.get_scale())])
	for s: String in SOURCES:
		var an := load("res://assets/live3d/%s/anims/%s.res" % [_hero, s]) as Animation
		var tr := {}
		for t in an.get_track_count():
			var turn := an.track_get_type(t) == Animation.TYPE_ROTATION_3D
			if not turn and an.track_get_type(t) != Animation.TYPE_POSITION_3D:
				continue
			var keys := []
			for j in int(an.length * 60.0) + 1:
				keys.append(_nums(an.rotation_track_interpolate(t, j / 60.0) if turn else an.position_track_interpolate(t, j / 60.0)))
			tr[("r:" if turn else "p:") + String(an.track_get_path(t).get_concatenated_subnames())] = keys
		res["clips"][s] = tr
	DirAccess.make_dir_recursive_absolute(out)
	var file := FileAccess.open(out + "/sources.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(res))
	file.close()


func _nums(v: Variant) -> Array:
	if v is Quaternion:
		return [snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001), snappedf(v.w, 0.0001)]
	return [snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001)]
