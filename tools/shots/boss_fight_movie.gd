extends "res://tools/sim/game_autopilot.gd"
## 대장 싸움 영상 (12-22 시마즈 시안): 봇(사람처럼 치고 피함)이 대장 바로 판을 치르는 동안 광폭 전 10초와 광폭(외침 뒤) 10초를 담는다.
## 영웅 체력은 틱마다 채운다 (맞는 것은 그대로 보임, 도중에 지지 않게만). 광폭까지는 대장 체력을 초당 4%씩 깎는다.
## HH_AP_RUSH=1 --fixed-fps 60 --resolution 720x1280 -s res://tools/shots/boss_fight_movie.gd -- <출력 폴더>
##   → <출력>/pre, <출력>/frz 에 f_000.png… + times.txt ("ms 대장상태 그리기호출 도형수"), 큰 장 z_*.png

const SECS := 10.0
const EVERY := 1  # 진짜 60장/초 (ci/capture 26db3488가 times.txt대로 인코딩)
const BIG := [90, 210, 330, 450, 570]

var _out := ""
var _mode := "wait"
var _n := 0
var _t := 0.0
var _boss: Enemy
var _lines := PackedStringArray()
var _img := 0
var _far := 0
var _held: Resource
var _swing := 0  # 담은 평타 장 수 (z_swing_*: 휘두르기 직전 ~ 친 뒤 .2초, 원본 크기)


func plan() -> Dictionary:
	return {"stage": "noryang_1598", "hero": "yi_sun_sin", "seeds": [int(OS.get_environment("HH_MOVIE_SEED")) if OS.get_environment("HH_MOVIE_SEED") != "" else 11], "miss": [0.2], "speed": 1}


func _initialize() -> void:
	_out = OS.get_cmdline_user_args()[0]
	for d in ["pre", "frz"]:
		DirAccess.make_dir_recursive_absolute("%s/%s" % [_out, d])
	seed(11)
	var glow := OS.get_environment("HH_MOVIE_GLOW")  # 광폭 불빛 세기 견주기 (0~1, 비면 자료 값)
	if glow != "":
		_held = load("res://data/vfx/element/shimazu_fire.tres")
		var fr: Variant = _held.get("frenzy")
		if fr and fr.get("body_glow") != null:
			var c: Color = fr.body_glow
			fr.body_glow = Color(c, float(glow))
	var wisp := OS.get_environment("HH_WISP")  # 광폭 붓 기운 fine|bold (비면 자료 값)
	if wisp != "":
		_held = load("res://data/vfx/element/shimazu_fire.tres")
		_held.get("frenzy").set("wisps", load("res://data/vfx/element/frenzy/wisps_ember_%s.tres" % wisp))
	RenderingServer.frame_post_draw.connect(_grab)
	super()


## 그림이 나오게 게임 시계(GameTime.clock)만 비운다 (시뮬 표시라 효과를 안 그림). 싸움·내닫기 시계는 틱 시계 그대로.
func _clocks() -> void:
	super()
	GameTime.clock = Callable()


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _far > 0 and not paused and is_instance_valid(_boss):  # 광폭 첫 장면: 멀리(화면 밖)서 다가오는 동안 봇은 서 있다
		_far -= 1
		bot.player.set_move_input(Vector2.ZERO)
		_boss.attack.hold(0.1)  # 걷기만 견준다 (기술로 다가오지 않게)
		if bot.player.global_position.distance_to(_boss.global_position) < 170.0:
			print("[fight-movie] far reach %.2fs" % ((240 - _far) / 60.0))
			_far = 0
	else:
		super(m, bot, zh, tally, tap, miss, r)
	if paused or not m.state.is_playing():
		return
	bot.player.health.current = bot.player.health.max
	_boss = null
	for e: Enemy in bot.enemies():
		if e.data and e.data.is_boss:
			_boss = e
	if _boss == null:
		return
	_t += 1.0 / 60.0
	match _mode:
		"wait":
			if _boss.attack and _boss.attack.strikes > 0:
				_start("pre")
		"drop":
			if BossFrenzy.on(_boss):
				_boss.health.current = maxi(_boss.health.current, int(_boss.health.max * 0.3))
				if not BossFrenzyRoar.roaring(_boss) and _t > 1.0 and _boss.has_meta(BossFrenzy.META) and not _boss.has_meta(BossFrenzy.PENDING):
					var p := bot.player.global_position
					var side := Vector2(0, -1) if p.y > 0.0 else Vector2(0, 1)
					_boss.global_position = p + side * 900.0  # 화면 밖 (세로 반 587)
					_boss.attack.hold(0.6)
					_far = 240
					_start("frz")
			elif _t >= 1.0:
				_t = 0.0
				_boss.health.current = maxi(_boss.health.current - int(_boss.health.max * 0.04), 1)
				_boss.health.damage(1)
		"pre", "frz":
			_boss.health.current = maxi(_boss.health.current, int(_boss.health.max * (0.62 if _mode == "pre" else 0.3)))


func _start(mode: String) -> void:
	_mode = mode
	_n = 0
	_img = 0
	_lines = PackedStringArray()


func _grab() -> void:
	if _mode != "pre" and _mode != "frz":
		return
	var n := _n
	_n += 1
	var a: EnemyAttack = _boss.attack if is_instance_valid(_boss) else null
	if a and _swing < 40 and n % 2 == 0 and a.data.has_meta(&"commander_basic") and (a.windup_left() <= 0.16
			or (a.state == EnemyAttack.State.RECOVER and a.since_strike() < 0.2)):
		root.get_texture().get_image().save_png("%s/z_swing_%s_%03d.png" % [_out, _mode, n])
		_swing += 1
	if n % EVERY == 0:
		var img := root.get_texture().get_image()
		if n in BIG or (_mode == "frz" and n < 160 and n % 20 == 5):
			img.save_png("%s/z_%s_%03d.png" % [_out, _mode, n])
		img.resize(324, 576, Image.INTERPOLATE_BILINEAR)
		img.save_png("%s/%s/f_%03d.png" % [_out, _mode, _img])
		_img += 1
		_lines.append("%d %d %d %d" % [n * 1000 / 60, _boss.attack.state if is_instance_valid(_boss) and _boss.attack else -1,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
	if _n < int(SECS * 60.0):
		return
	var f := FileAccess.open("%s/%s/times.txt" % [_out, _mode], FileAccess.WRITE)
	f.store_string("\n".join(_lines))
	f.close()
	var b: Variant = _boss.attack.get("basic") if is_instance_valid(_boss) and _boss.attack else null
	print("[fight-movie] %s frames %d strikes %d basic %s" % [_mode, _img, _boss.attack.strikes if is_instance_valid(_boss) else -1, str(b.counts) if b else "-"])
	if _mode == "pre":
		_mode = "drop"
		_t = 0.0
		return
	_mode = "done"
	BossSim.reset_globals()
	quit()
