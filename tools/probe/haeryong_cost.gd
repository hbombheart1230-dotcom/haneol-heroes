extends "res://tools/shots/skill_gif.gd"
## 해룡참 비용 (12-18): skill_gif 장면 그대로, 그림을 찍지 않고 HH_GIF_RECAST초마다 다시 쓰며 프레임마다 그리기 호출·처리 시간을 잰다.
## HH_YI_NOW=1 = 순신 효과 '지금' (20.11과 같은 판). 결과 줄: HCOST draws_avg max frame_ms_avg p95 max nodes_max

var _gate: FxLookGate


const LOOKS := {"small": [3, 0.8, 1.0, false, false, false, 3, 0.75], "half": [1, 0.6, 0.5, false, false, false, 0, 1.0],
	"now": [1, 1.0, 1.0, true, true, true, 0, 1.0]}


func _shoot(slot: SkillCaster.Slot, _out: String, seconds: float, scale: float) -> void:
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
	if OS.get_environment("HH_RADIUS") != "":
		(player.hero.kit.tap as HaeryongSkill).radius = float(OS.get_environment("HH_RADIUS"))
	if OS.get_environment("HH_SAVE") == "1":
		if OS.get_environment("HH_BEATS") != "":
			(player.hero.kit.tap as HaeryongSkill).beats = int(OS.get_environment("HH_BEATS"))
		await super(slot, _out, seconds, scale)
		return
	if OS.get_environment("HH_YI_NOW") == "1":
		_gate = load("res://data/feel/yi_fx_gate.tres") as FxLookGate
		_gate.fresh = false
	GameTime.set_base(scale)
	if OS.get_environment("HH_BEATS") != "":
		(player.hero.kit.tap as HaeryongSkill).beats = int(OS.get_environment("HH_BEATS"))
	var recast := float(OS.get_environment("HH_GIF_RECAST")) if OS.get_environment("HH_GIF_RECAST") != "" else 1.0
	var t := 0.0
	var next := 0.0
	var ds: Array = []
	var ps: Array = []
	var nmax := 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var u0 := Time.get_ticks_usec()
	while t < seconds:
		if t >= next:
			_ring(8)
			caster.reset_cooldown(slot)
			caster.cast(slot, 1.0)
			next += recast
		await RenderingServer.frame_post_draw
		ds.append(RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
		var u := Time.get_ticks_usec()
		ps.append((u - u0) / 1000.0)
		u0 = u
		nmax = maxi(nmax, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)))
		t += get_process_frame_delta_safe() * scale
	var big: Array = []
	for i in ps.size():
		if ps[i] > 40.0:
			big.append("%d:%.0f" % [i, ps[i]])
	print("HSPIKES ", big)
	ds.sort()
	ps.sort()
	var n := maxi(ds.size(), 1)
	var dsum := 0.0
	var psum := 0.0
	for v in ds:
		dsum += v
	for v in ps:
		psum += v
	print("HCOST %s frames %d draws_avg %.1f max %d frame_ms_avg %.2f p95 %.2f max %.2f nodes_max %d" % [
		("now" if _gate else "new") + " " + OS.get_environment("HH_HL") + " beats " + OS.get_environment("HH_BEATS"), n, dsum / n, ds[-1], psum / n, ps[int(n * 0.95)], ps[-1], nmax])


func get_process_frame_delta_safe() -> float:
	return 1.0 / 60.0
