extends "res://tools/sim/game_autopilot.gd"
## 물결의 숨 전/후 영상 (12-25): 봇이 진짜 판을 처음부터 치르되 그 물결 전까지는 그리지 않고, 물결이 시작되면 secs초를 초당 30장으로 담는다.
## 앞 물결은 켬·끔이 같으므로 같은 씨앗이면 같은 자리에서 갈라진다. 영웅 체력은 틱마다 채운다 (끊기지 않게).
## capture.yml: fixed_fps=60, hh_env=HH_BOT=v16persona1[,HH_AP_NO_TIDE=1], args='<무대> <물결 번호> <씨앗> <초> {OUT}/<이름>'

var _dir := ""
var _want := 3
var _secs := 15.0
var _n := -1
var _times := ""


func plan() -> Dictionary:
	var a := OS.get_cmdline_user_args()
	return {"stage": a[0], "seeds": [int(a[2])], "miss": [0.0], "speed": 1, "portrait": true}


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_want = int(a[1]) - 1
	_secs = float(a[3])
	_dir = a[4]
	DirAccess.make_dir_recursive_absolute(_dir)
	RenderingServer.render_loop_enabled = false
	RenderingServer.frame_post_draw.connect(_shot)
	super()


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	super(m, bot, zh, tally, tap, miss, r)
	bot.player.health.current = bot.player.health.max
	var w: WaveRunner = m.spawner.waves
	if _n < 0 and w.index == _want and w.phase == WaveRunner.Phase.RUN:
		_n = 0
		RenderingServer.render_loop_enabled = true
		print("[breath-movie] wave %d at %.1fs, tide %s" % [_want + 1, m.state.elapsed, w.tide.sizes if w.tide else "off"])


func _shot() -> void:
	if _n < 0:
		return
	if _n % 2 == 0:
		var img := root.get_texture().get_image()
		img.resize(450, 800, Image.INTERPOLATE_BILINEAR)
		@warning_ignore("integer_division")
		img.save_png("%s/f_%03d.png" % [_dir, _n / 2])
		_times += "%d ms\n" % roundi(_n * 1000.0 / 60.0)
	_n += 1
	if _n >= int(_secs * 60.0):
		_n = -1
		_want = 99
		var f := FileAccess.open(_dir + "/times.txt", FileAccess.WRITE)
		f.store_string(_times)
		f.close()
		BossSim.reset_globals()
		quit()
