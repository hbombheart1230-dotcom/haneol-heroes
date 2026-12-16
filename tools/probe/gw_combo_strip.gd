extends SceneTree
## 광개토 평타·뇌진격 동작 줄 비교 (12-16 '덩실덩실' 진단): 안마다 동작 차례를 실시간 3D 리그로 칸마다 찍는다 (게임과 같은 카메라).
## 창 모드: godot --path . -s res://tools/probe/gw_combo_strip.gd -- <출력 png> [동작당 칸=4]
## 줄 = 안 (지금·가·나), 칸 = 동작마다 처음→끝을 고르게. 후보 구간은 아래 EXTRA (원본 파일·구간, 다른 모델 동작은 같은 뼈 경로만).

const PlayerView3D := preload("res://scripts/player/player_view_3d.gd")
const Rig := preload("res://scripts/art/live3d/live3d_rig.gd")
const A := "res://assets/live3d/"
const EXTRA := [
	{"key": "tc_cleave", "file": A + "gwanggaeto/anims/triplecomboattack.res", "start": 0.25, "end": 0.95},
	{"key": "tc_turn", "file": A + "gwanggaeto/anims/triplecomboattack.res", "start": 1.25, "end": 1.95},
	{"key": "tc_drive", "file": A + "gwanggaeto/anims/triplecomboattack.res", "start": 2.0, "end": 2.6},
	{"key": "mx_hammer", "file": A + "murongxi/anims/heavyhammerswing.res", "start": 0.5, "end": 1.75},
	{"key": "mx_slash", "file": A + "murongxi/anims/chargedslash.res", "start": 0.7, "end": 1.5},
	{"key": "mx_slam", "file": A + "murongxi/anims/chargedgroundslam.res", "start": 1.3, "end": 2.05},
	{"key": "mx_upcut", "file": A + "murongxi/anims/chargedupwardslash.res", "start": 0.4, "end": 0.8},
	{"key": "lunge", "file": A + "gwanggaeto/anims/leanforwardsprint.res", "start": 0.0, "end": 0.3},
]
const ROWS := [
	["지금", ["attack2", "attack3", "jump_leap", "attack3"]],
	["가 (띄우기 목표, 있는 동작)", ["mx_upcut", "mx_hammer", "lunge", "mx_slam"]],
	["나 (광개토 자기 동작 위주)", ["tc_cleave", "tc_turn", "lunge", "mx_slam"]],
]


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var per := int(a[1]) if a.size() > 1 else 4
	var hero: HeroData = load("res://data/heroes/gwanggaeto.tres")
	var live: Live3DHeroData = (load("res://data/live3d/gwanggaeto.tres") as Live3DHeroData).duplicate()
	var clips: Array[Dictionary] = live.clips.duplicate()
	var dur: Dictionary = PlayerView3D.durations(hero.sprite_sheet).duplicate()
	for c: Dictionary in clips:  # 칸 비교: 원본 길이 그대로 (게임은 시트 길이에 맞춰 빠르게 — 자세는 같다)
		if c.has("end"):
			dur[c["key"]] = float(c["end"]) - float(c.get("start", 0.0))
	for e: Dictionary in EXTRA:
		var c := e.duplicate()
		c["loop"] = false
		clips.append(c)
		dur[e["key"]] = float(e["end"]) - float(e["start"])
	live.clips = clips
	var bg := ColorRect.new()
	bg.color = Color(0.86, 0.72, 0.45)
	bg.size = Vector2(720, 1280)
	root.add_child(bg)
	var r: Node = Rig.new()
	root.add_child(r)
	r.setup(live, dur)
	var spr := Sprite2D.new()
	spr.texture = r.texture()
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/ink_live.gdshader")
	for k in live.ink:
		mat.set_shader_parameter(k, live.ink[k])
	spr.material = mat
	spr.position = Vector2(128, 256)
	root.add_child(spr)
	r.set_facing(Vector2(0.6, 0.8), 10.0)
	var cols := 0
	for row in ROWS:
		cols = maxi(cols, (row[1] as Array).size() * per)
	var cw := 180
	var ch := 240
	var out := Image.create(cw * cols, ch * ROWS.size(), false, Image.FORMAT_RGBA8)
	out.fill(Color(0.96, 0.94, 0.9))
	for ri in ROWS.size():
		var keys: Array = ROWS[ri][1]
		for ki in keys.size():
			var key: String = keys[ki]
			var d := float(dur.get(key, 1.0))
			for i in per:
				var t := d * i / float(maxi(per - 1, 1))
				r.play_body(key, true, t, 0.0)
				for k in 4:
					await process_frame
				await RenderingServer.frame_post_draw
				var img: Image = root.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				out.blit_rect(img, Rect2i(128 - cw / 2, 256 - ch / 2 - 20, cw, ch), Vector2i((ki * per + i) * cw, ri * ch))
		print("ROW %s %s" % [ROWS[ri][0], keys])
	out.save_png(a[0])
	quit()
