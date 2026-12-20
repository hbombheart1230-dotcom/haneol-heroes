extends SceneTree
## 붓 띠 공용 조각(BrushStrip) 합치기 전/후 같은 프레임 비교 (12-20): 효과 노드를 빈 화면에 직접 띄워
## 정해진 프레임마다 찍고 그 프레임 그리기 호출 수를 적는다. 전/후는 같은 명령을 다른 커밋에서 돌린다.
## godot --path . --resolution 720x720 --fixed-fps 60 -s res://tools/shots/brush_strip_board.gd -- <out> <quake|fan|trail_yi|trail_gw|crack>
## 결과: <out>/<scene>_<nnn>.png, 줄: BSDRAW <scene> <frame> <draw calls>

const FRAMES := [4, 8, 12, 18, 26, 36, 50]
const CENTER := Vector2(360, 360)

var _trail: BladeTrailFx
var _arc_t := 0.0


func _initialize() -> void:
	_run()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var out: String = a[0]
	var scene: String = a[1]
	DirAccess.make_dir_recursive_absolute(out)
	VfxRng.seed_for_test(7)
	seed(7)
	var bg := ColorRect.new()  # 한지 바탕 (붓 그림이 보이게) — 측정 판 배경일 뿐 전투 화면 아님
	bg.color = Color(0.93, 0.9, 0.82)
	bg.size = Vector2(720, 720)
	root.add_child(bg)
	for i in 10:
		await process_frame
	_spawn(scene)
	var f := 0
	while f <= FRAMES[-1]:
		if _trail:
			_feed_trail()
		await RenderingServer.frame_post_draw
		if f in FRAMES:
			var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			print("BSDRAW %s %d %d" % [scene, f, dc])
			root.get_texture().get_image().save_png("%s/%s_%03d.png" % [out, scene, f])
		f += 1
	quit(0)


func _spawn(scene: String) -> void:
	match scene:
		"quake":
			var fx := QuakeEarthFx.new()
			fx.data = load("res://data/vfx/skill/gw_earth/quake_earth.tres")
			fx.reach = 220.0
			fx.stage = 3
			fx._paths = QuakeEarthFx.plan(fx.data, 3, 220.0, 7)
			fx.position = CENTER
			root.add_child(fx)
			StrokeReveal.attach(fx, Vector2.RIGHT, 0.35)
		"fan", "crack":
			var fx := FanWaveFx.new()
			fx.data = load("res://data/heroes/fan/gwanggaeto_quake_fan.tres" if scene == "fan" else "res://data/heroes/fan/gwanggaeto_quake_ring_art.tres")
			fx.dir = Vector2.UP
			fx.reach = 260.0
			fx.count = maxi(fx.data.crests + 3, 1)
			if fx.data.crack_max > 0:
				fx.count = mini(fx.count, fx.data.crack_max)
			if fx.data.radial:
				fx.cracks = FanWaveFx.crack_layout(fx.data, fx.count)
			fx.position = CENTER
			root.add_child(fx)
			StrokeReveal.attach(fx)
		"trail_yi", "trail_gw":
			var d := BladeTrailFx.load_data()
			var id := "yi_sun_sin" if scene == "trail_yi" else "gwanggaeto"
			var fx := BladeTrailFx.new()
			fx.data = d
			var h: Dictionary = d.heroes.get(id, {})
			fx.color = h.get("color", d.color)
			fx.edge = h.get("edge", fx.edge)
			fx.rim_ink = float(h.get("rim_ink", 0.0))
			fx.share = float(h.get("blade_share", d.blade_share))
			fx.life = float(h.get("life", d.life))
			fx._fresh(h.get("fresh", {}))
			if fx.fresh_gate:
				fx.fresh_gate.fresh = true
			root.add_child(fx)
			_trail = fx


## 칼끝 호를 손으로 만들어 넣는다 (3D 뼈 대신): 반지름 200 호를 0.5초에 휩쓴다.
func _feed_trail() -> void:
	_arc_t += 1.0 / 60.0
	if _arc_t > 0.5:
		return
	var ang := lerpf(-2.4, 0.6, _arc_t / 0.5)
	var tip := CENTER + Vector2.from_angle(ang) * 200.0
	var base := CENTER + Vector2.from_angle(ang) * 200.0 * (1.0 - _trail.share * 2.5)
	_trail._pts.append({"tip": tip, "base": base, "t": _trail._clock})
