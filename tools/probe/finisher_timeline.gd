extends "res://tools/probe/haeryong_cost.gd"
## 4타 시간표 (12-18 메인 '4타 시간이 이상하게'): skill_gif 장면, 탭을 0.05초마다 눌러 대며(연타) 물리 틱 시계로
## 평타·마무리 시작·적 피해·효과 노드 생김/사라짐·히트스톱·그리기 호출·화면 덮임(첫 탭 직전 화면과 다른 픽셀 %)을 적는다.
## HH_YI_NOW=1 = 순신 효과 '지금', HH_HL=small|half|now = 해룡참 크기. 결과 줄: TL <t> <사건>, 끝에 TLSUM.

var _f0 := 0
var _base: Image
var _born := {}


func _now() -> float:
	return (Engine.get_physics_frames() - _f0) / 60.0


func _shoot(slot: SkillCaster.Slot, out: String, seconds: float, scale: float) -> void:
	if OS.get_environment("HH_YI_NOW") == "1":
		_gate = load("res://data/feel/yi_fx_gate.tres") as FxLookGate
		_gate.fresh = false
		FlipbookSwitch._d = load(FlipbookSwitch.PATH) as FlipbookSwitch
		FlipbookSwitch._d.on = false
	var fm := {"brush": YiFinisherFrame.Mode.BRUSH, "clean": YiFinisherFrame.Mode.CLEAN, "now": YiFinisherFrame.Mode.NOW}
	if fm.has(OS.get_environment("HH_FRAME")):
		YiFinisherFrame.get_default().mode = fm[OS.get_environment("HH_FRAME")]
	var lk: Array = LOOKS.get(OS.get_environment("HH_HL"), [])
	if not lk.is_empty():
		var l := HaeryongLook.get_default()
		l.dragon_every = lk[0]
		l.size_k = lk[1]
		l.linger_k = lk[2]
		l.twins = lk[3]
		l.rebeat_dragon = lk[4]
		l.rebeat_crest = lk[5]
		l.crest_count = lk[6]
		l.crest_alpha = lk[7]
	GameTime.set_base(1.0)
	for i in 20:
		await RenderingServer.frame_post_draw
	_base = root.get_texture().get_image()
	_f0 = Engine.get_physics_frames()
	caster.skill_started.connect(func(s: int, d: SkillDef) -> void: print("TL %.2f START slot %d %s" % [_now(), s, d.get_script().get_global_name() if d.get_script() else "?"]))
	caster.combo_count.connect(func(n: int) -> void: print("TL %.2f COMBO %d" % [_now(), n]))
	var atk := caster.auto_attack()
	if atk:
		atk.melee_swung.connect(func(_d: Vector2, h: int) -> void: print("TL %.2f SWING hits %d" % [_now(), h]))
	for e in spawner.get_children():
		if e is Enemy:
			(e as Enemy).health.damaged.connect(func(_a: Node, _b: int, _c: int, _i: int, _m: float, ap: int) -> void: print("TL %.2f DMG %d" % [_now(), ap]))
	node_added.connect(_on_fx_added)
	var next_tap := 0.0
	var taps := 0
	var cov_sum := 0.0
	var cov_max := 0.0
	var dsum := 0.0
	var n := 0
	var last_scale := 1.0
	while _now() < seconds:
		if _now() >= next_tap and taps < int(OS.get_environment("HH_TAPS") if OS.get_environment("HH_TAPS") != "" else "40"):
			var r := caster.combo_tap()
			taps += 1
			print("TL %.2f TAP -> %d" % [_now(), r])
			next_tap += 0.05
		await RenderingServer.frame_post_draw
		var sc := Engine.time_scale
		if absf(sc - last_scale) > 0.01:
			print("TL %.2f TIMESCALE %.2f" % [_now(), sc])
			last_scale = sc
		var dc := RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		var cov := _cover(root.get_texture().get_image())
		print("TL %.2f FRAME draws %d cover %.1f" % [_now(), dc, cov])
		dsum += dc
		cov_sum += cov
		cov_max = maxf(cov_max, cov)
		n += 1
	print("TLSUM frames %d draws_avg %.1f cover_avg %.1f cover_max %.1f" % [n, dsum / maxf(n, 1), cov_sum / maxf(n, 1), cov_max])


## 첫 탭 직전 화면과 RGB 차이가 큰 픽셀 비율 (%; 8px 격자로 표본).
func _cover(img: Image) -> float:
	var hit := 0
	var tot := 0
	var w := mini(img.get_width(), _base.get_width())
	var h := mini(img.get_height(), _base.get_height())
	for y in range(0, h, 8):
		for x in range(0, w, 8):
			var a := img.get_pixel(x, y)
			var b := _base.get_pixel(x, y)
			tot += 1
			if absf(a.r - b.r) + absf(a.g - b.g) + absf(a.b - b.b) > 0.25:
				hit += 1
	return 100.0 * hit / maxf(tot, 1)


func _on_fx_added(nd: Node) -> void:
	var s: Script = nd.get_script()
	var nm: String = s.get_global_name() if s else ""
	if nm == "" or not (nm.ends_with("Fx") or nm in ["SkillVfx", "DamageZone", "VfxStackNode"]):
		return
	var id := nd.get_instance_id()
	var t0 := _now()
	print("TL %.2f FX+ %s" % [t0, nm])
	nd.tree_exiting.connect(func() -> void: print("TL %.2f FX- %s life %.2f" % [_now(), nm, _now() - t0]))
