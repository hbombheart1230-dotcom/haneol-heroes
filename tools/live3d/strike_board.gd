extends SceneTree
## 3D 적 공격 방향 판 (12-29 "등을 보이고 친다" 전수): 적의 공격마다 걷기·예비·치는 순간·거두기 네 칸을 한 장으로. 영웅은 늘 화면 오른쪽.
## 동작은 게임이 쓰는 묶음(Live3DLibrary: 구간·박자·turn) 그대로. 창 모드(GPU): -s res://tools/live3d/strike_board.gd -- <출력.png>

const Lib := preload("res://scripts/art/live3d/live3d_library.gd")
const PX := 150
const ACROSS := 5  # 한 줄에 적 몇
const GAP := 6
const TO_HERO := 90.0  # 앞(+Z) → 화면 오른쪽(+X)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var foes: Array[Array] = []  # [적, 공격]
	for f in ResourceLoader.list_directory("res://data/enemies"):
		if not f.ends_with(".tres"):
			continue
		var e := load("res://data/enemies/" + f) as EnemyData
		if e and ResourceLoader.exists("res://data/live3d/%s.tres" % e.id):
			for h in _hits(e):
				foes.append([e, h])
	var vp := SubViewport.new()
	vp.size = Vector2i(PX, PX)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.55, 0.6, 0.55)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	vp.add_child(env)
	var sheet := Image.create((PX * 4 + GAP) * ACROSS, (PX + GAP) * ceili(foes.size() / float(ACROSS)), false, Image.FORMAT_RGBA8)
	for i in foes.size():
		var at := Vector2i(i % ACROSS * (PX * 4 + GAP), i / ACROSS * (PX + GAP))
		await _row(foes[i][0], foes[i][1], vp, cam, sheet, at)
		print("[strike] %d,%d %s" % [i / ACROSS, i % ACROSS, (foes[i][0] as EnemyData).id])
	sheet.save_png(OS.get_cmdline_user_args()[0])
	quit()


## 그 적이 쓰는 공격 (기본·무늬·단계 무늬) 가운데 3D 동작이 다른 것 하나씩.
func _hits(e: EnemyData) -> Array[EnemyAttackData]:
	var out: Array[EnemyAttackData] = []
	var seen := {}
	var all: Array[EnemyAttackData] = [e.attack]
	all.append_array(e.patterns)
	for p in e.phases:
		all.append_array(p.patterns)
	for h in all:
		if h and not seen.has(_key(e, h)):
			seen[_key(e, h)] = true
			out.append(h)
	return out


func _key(e: EnemyData, h: EnemyAttackData) -> String:
	var d := load("res://data/live3d/%s.tres" % e.id) as Live3DHeroData
	return String(h.live_anim) if not d.clip(String(h.live_anim)).is_empty() else String(h.anim)


func _row(e: EnemyData, h: EnemyAttackData, vp: SubViewport, cam: Camera3D, sheet: Image, at: Vector2i) -> void:
	var d := load("res://data/live3d/%s.tres" % e.id) as Live3DHeroData
	cam.size = d.ortho_size * 1.3
	cam.transform = Transform3D(Basis.looking_at(d.cam_target - d.cam_pos, Vector3.UP), d.cam_pos)
	var model: Node3D = (load(d.model_path) as PackedScene).instantiate()
	model.rotation_degrees.y = TO_HERO
	vp.add_child(model)
	var ap := AnimationPlayer.new()
	model.add_child(ap)
	ap.root_node = ap.get_path_to(model)
	var lib := Lib.get_or_build(d, model, {})
	ap.add_animation_library(&"", lib)
	var key := _key(e, h)
	var n := lib.get_animation(key).length if lib.has_animation(key) else 0.0
	var hit := _strike(e, h, d.clip(key), n)
	var shots := [["run", 0.0], [key, hit * 0.5], [key, hit], [key, lerpf(hit, n, 0.6)]]
	for c in shots.size():
		var k := String(shots[c][0])
		if not lib.has_animation(k):
			continue
		ap.play(k)
		ap.seek(float(shots[c][1]), true)
		ap.pause()
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		sheet.blit_rect(img, Rect2i(0, 0, PX, PX), at + Vector2i(c * PX, 0))
	model.free()


## 치는 순간 (자른 동작 안의 초): 3D만의 동작 = times[strike_i], 아니면 시트의 맞닿는 칸.
func _strike(e: EnemyData, h: EnemyAttackData, clip: Dictionary, n: float) -> float:
	var times: Array = clip.get("times", [])
	if clip.has("strike_i") and int(clip["strike_i"]) < times.size():
		return clampf(float(times[int(clip["strike_i"])]) - float(clip.get("start", 0.0)), 0.0, n)
	var s := e.sprite_sheet
	var a := String(h.anim)
	return n * (s.strike_frame(a) + 0.5) / s.frame_count(a) if s and s.frame_count(a) > 0 else n * 0.6
