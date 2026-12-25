extends SceneTree
## 영웅 머리·윗몸 흔들림 재기 + 가까운 영상 (12-25 "세종 평타나 모션이 이상, 머리 건들거림"):
## 서서 평타 셋 → 걸으며 평타 → 달리기만 → 평타 셋·마무리 → 마무리 뒤 걷기 → 쉬기 → 자동 평타를 프레임마다 png로 + [head] 줄
## (칸 구간 동작 | 머리 돌기·숙임·기움, 자리 | 가슴 | 엉덩이, 도·cm, 몸이 보는 쪽 기준).
## godot --path . --resolution 720x1280 --fixed-fps 60 -s res://tools/shots/hero_motion_clip.gd -- <출력 폴더> <영웅> [now|28|26] [칸 크기=260]
## 28 = 12-24 동작 자료 (tools/shots/motion_old/), 26 = 그 앞. 머리 잡기는 꺼진다. 같은 씨·같은 틀 수.

const FPS := 60.0
const FRAMES := 700
const STAGES := {&"yi_sun_sin": &"hansan_1592", &"sejong": &"gyeongbokgung_1433", &"gwanggaeto": &"manchuria_395"}
const BONES: Array[StringName] = [&"Head", &"Spine", &"Hips"]

var _tick := 0
var _hits := 0
var _part := ""
var _finish_f := -1
var _pose := {}
var _sk: Skeleton3D
var _to_model := Basis.IDENTITY


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out := a[0]
	var hero := StringName(a[1])
	var crop := int(a[3]) if a.size() > 3 else 260
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.settings_path = OS.get_user_data_dir() + "/motion_clip_%d.cfg" % OS.get_process_id()
	seed(4)
	if a.size() > 2 and a[2] != "now":
		set_meta(&"keep_live", _old_data(hero, a[2]))
	process_frame.connect(func() -> void: _tick += 1)
	GameTime.clock = func() -> int: return int(_tick * 1000.0 / FPS)
	var main: Node = await ShotStage.open(self, STAGES.get(hero, &"gyeongbokgung_1433"), hero)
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
	var caster := player.get_node("SkillCaster") as SkillCaster
	var atk := caster.auto_attack()
	var foe := sp.spawn_at(load("res://data/enemies/waegun_heavy.tres") as EnemyData, spot + Vector2(170, 10))
	foe.health.max = 9999999
	foe.health.current = 9999999
	foe.attack = null
	foe.speed_mult = 0.0
	player.facing = Vector2.RIGHT
	atk.melee_windup.connect(func(_d: Vector2) -> void: _hits += 1)
	atk.ranged_windup.connect(func(_d: Vector2) -> void: _hits += 1)
	caster.skill_started.connect(func(_s: int, _d: SkillDef) -> void: _hits += 1; _finish_f = -2)
	var rig: Node = player.get_node("PlayerView").get("rig")
	_watch(rig)
	_dump(rig, out)
	for i in 30:
		await process_frame
	for f in FRAMES:
		_step(f, player, caster, atk, foe, 95.0 if not player.hero.kit.ranged_taps else 170.0)
		await RenderingServer.frame_post_draw
		_log(f, rig)
		var img := root.get_texture().get_image()
		var at := root.get_canvas_transform() * player.global_position
		var size := Vector2i(crop, crop)
		var c := (Vector2i(at) - size / 2 + Vector2i(0, -40)).clamp(Vector2i.ZERO, img.get_size() - size)
		img.get_region(Rect2i(c, size)).save_png("%s/f_%03d.png" % [out, f])
		await process_frame
	GameTime.clock = Callable()
	quit()


## 옛 판의 동작 자료를 읽힌 자료에 메모리에서만 덮는다.
func _old_data(hero: StringName, build: String) -> Live3DHeroData:
	var d: Live3DHeroData = load("res://data/live3d/%s.tres" % hero)
	var was: Live3DHeroData = load("res://tools/shots/motion_old/%s_%s.tres" % [hero, build])
	for p in was.get_property_list():
		if int(p["usage"]) & PROPERTY_USAGE_SCRIPT_VARIABLE:
			d.set(p["name"], was.get(p["name"]))
	return d


## 틀 번호 → 손 입력. 구간마다 손 수를 세어 셋(또는 마무리까지 넷)에서 멈춘다.
func _step(f: int, player: Player, caster: SkillCaster, atk: AutoAttack, foe: Enemy, far: float) -> void:
	if f < 580:
		atk.hold_auto(0.2)  # 580부터는 자동 평타 (같은 던지기가 이어질 때 튀는지)
	player.move_input = Vector2.ZERO
	var part := "stand" if f < 95 else "walk_hit" if f < 200 else "run" if f < 310 else "finish" if f < 460 else "idle" if f < 580 else "auto"
	if part != _part:
		_part = part
		_hits = 0
		caster.combo.streak = 0
		caster.combo.step = 0
	var want := 0
	match part:
		"stand":
			want = 3 if f >= 8 else 0
		"walk_hit":
			player.move_input = Vector2.RIGHT
			want = 3 if f >= 103 else 0
		"run":
			player.move_input = Vector2.LEFT if f < 245 else Vector2.DOWN if f < 265 else Vector2.UP if f < 285 else Vector2.RIGHT
		"finish":
			want = 4 if f >= 318 else 0
			if _finish_f == -2:
				_finish_f = f
			if _finish_f > 0 and f > _finish_f + 22 and f < _finish_f + 55:
				player.move_input = Vector2.LEFT
	if part != "run":
		foe.global_position = player.global_position + Vector2(far, 10)
	if _hits < want and atk.can_manual(caster.tap_gap()):
		caster.combo_tap()


## 뼈 자세는 고치는 부품(SkeletonModifier3D)까지 다 끝난 뒤에 읽는다 (skeleton_updated).
func _watch(rig: Node) -> void:
	var model := rig.pivot.get_child(0) as Node3D
	_sk = model.find_children("*", "Skeleton3D", true, false)[0]
	var n: Node = _sk
	while n != model and n is Node3D:
		_to_model = (n as Node3D).transform.basis.orthonormalized() * _to_model
		n = n.get_parent()
	_sk.skeleton_updated.connect(func() -> void:
		for b in BONES:
			var i := _sk.find_bone(b)
			var g := _sk.get_bone_global_pose(i)
			var r := _to_model * g.basis.orthonormalized() * _sk.get_bone_global_rest(i).basis.orthonormalized().inverse() * _to_model.inverse()
			_pose[b] = [r.get_euler(EULER_ORDER_YXZ) * 180.0 / PI, _to_model * g.origin])


func _log(f: int, rig: Node) -> void:
	var line := "[head] %d %s %s up=%.2f yaw=%.1f" % [f, _part, rig.body_anim(), rig.upper_weight(), rad_to_deg(rig.get("_yaw"))]
	for b in BONES:
		var e: Vector3 = _pose[b][0]
		var p: Vector3 = _pose[b][1]
		line += " | %.2f %.2f %.2f %.2f %.2f %.2f" % [e.y, e.x, e.z, p.x, p.y, p.z]
	print(line)


## 동작마다 뼈 돌기를 60틀로 (밖에서 고침을 미리 셈해 보려고).
func _dump(rig: Node, out: String) -> void:
	var lib: AnimationLibrary = (rig.tree as AnimationTree).get_animation_library(&"live")
	var res := {"to_model": var_to_str(_to_model), "bones": {}, "clips": {}}
	for i in _sk.get_bone_count():
		var q := _sk.get_bone_rest(i)
		var rq := q.basis.get_rotation_quaternion()
		res["bones"][_sk.get_bone_name(i)] = [_sk.get_bone_parent(i), [rq.x, rq.y, rq.z, rq.w], [q.origin.x, q.origin.y, q.origin.z], q.basis.get_scale().x]
	for k in lib.get_animation_list():
		var an := lib.get_animation(k)
		var tr := {}
		for t in an.get_track_count():
			if an.track_get_type(t) != Animation.TYPE_ROTATION_3D:
				continue
			var keys := []
			for j in int(an.length * 60.0) + 1:
				var v := an.rotation_track_interpolate(t, j / 60.0)
				keys.append([snappedf(v.x, 0.0001), snappedf(v.y, 0.0001), snappedf(v.z, 0.0001), snappedf(v.w, 0.0001)])
			tr[String(an.track_get_path(t).get_concatenated_subnames())] = keys
		res["clips"][k] = tr
	var file := FileAccess.open(out + "/clips.json", FileAccess.WRITE)
	file.store_string(JSON.stringify(res))
	file.close()
