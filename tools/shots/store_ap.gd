extends "res://tools/sim/game_autopilot.gd"
## 스토어 화면 그림 촬영 (12-24, store/listing-29): 진짜 판을 자동 조작 봇이 하고, 고른 때부터 연속 칸을 큰 그림으로 남긴다 (고르는 건 사람 눈).
## 찍기 전까지는 4배속 + 그리지 않음 (빠름), 찍는 동안은 1배속 · 30칸/초로 돌며 EVERY칸마다 한 장만 그려 담는다.
## 게임 코드·자료는 그대로. 영웅 체력만 바닥에 닿기 전에 채운다 (도중에 지지 않게). 싸움 화면에는 시험판 글씨가 없다 (고르기·설정 화면에만 있음).
## 클라우드: capture.yml -f resolution=1440x2560 -f fixed_fps=30 -f hh_env=HH_AP_STAGE=..,HH_AP_HERO=..,HH_AP_SEEDS=11,HH_AP_MISS=0,HH_LANG=ko
## 인자: <출력 폴더> <waves|boss|frenzy|cards|major> <찍을 초> [waves: 몇째 물결(1부터) · boss: 나온 뒤 몇 초 · frenzy: 대장 광폭 뒤 몇 초 · cards·major: 몇 번째 고르기]
## env: HH_AP_SUMMON=1 (원정: 찍는 동안 주인 영웅 부르기), HH_SHOT_BOSS_HP=0.6 (찍기 시작할 때 대장 체력을 이 몫까지 깎고 시작)
## 결과: big/s_0000.jpg …, 작은 그림 small/t_0000.jpg …, meta.csv (칸, 판 초, 화면 안 적 수, 처치 수, 대장 거리·체력)

const EVERY := 3
const FPS := 30.0

var _out := ""
var _mode := "waves"
var _secs := 20.0
var _at := 1.0
var _rec := false
var _done := false
var _armed := false  # 이번 칸을 그려 담나
var _n := 0
var _frame := 0
var _boss_t := 0.0
var _choices := 0
var _main: Node
var _csv := PackedStringArray(["i,elapsed,on_screen,kills,boss_dist,boss_hp"])
var _summon := OS.get_environment("HH_AP_SUMMON") == "1"


func plan() -> Dictionary:
	var d := _env_plan()
	d["speed"] = 4
	return d


func _arg(i: int, def: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[i] if a.size() > i else def


func _initialize() -> void:
	_out = _arg(0, "user://store")
	_mode = _arg(1, "waves")
	_secs = float(_arg(2, "20"))
	_at = float(_arg(3, "1"))
	for d in ["big", "small"]:
		DirAccess.make_dir_recursive_absolute(_out.path_join(d))
	RenderingServer.frame_post_draw.connect(_on_drawn)
	process_frame.connect(_on_frame)
	super()


func _settings(hero_path: String) -> void:
	super(hero_path)
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.tips_enabled = false  # 처음 안내 띠 (화면을 가림)
	GameSettings.save_settings()


func _on_node_added(n: Node) -> void:
	super(n)
	if n is SealChoice:
		n.ready.connect(func() -> void: (n as SealChoice).cards.visibility_changed.connect(_on_cards.bind(n)))


## 그림이 나오게 게임 시계(GameTime.clock)만 비운다 (시뮬 표시라 효과를 안 그림). 싸움·내닫기 시계는 틱 시계 그대로.
func _clocks() -> void:
	super()
	GameTime.clock = Callable()


func _skill_tick(c: SkillCaster) -> bool:
	if c and c.is_counter_open():
		c.cast(SkillCaster.Slot.COUNTER)
		return true
	return false


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _done:
		return
	_main = m
	bot.dash_attack = true
	var h: Node = bot.player.health
	if h.current < h.max * 0.35:
		h.current = int(h.max * 0.75)
	if not _rec:
		_wait_for(m, bot)
	else:
		var b := _boss(m)
		if b:  # 찍는 동안 대장이 쓰러져 장면이 끊기지 않게
			b.health.current = maxi(b.health.current, int(b.health.max * 0.06))
	if _rec and _summon and m.hud and m.hud.summon_button:
		m.hud.summon_button.summon()
	super(m, bot, zh, tally, tap, miss, r)


func _wait_for(m: Node, bot: StageSim) -> void:
	var w: WaveRunner = m.spawner.waves
	match _mode:
		"waves":
			if w and w.phase == WaveRunner.Phase.RUN and w.index >= int(_at) - 1 and _alive(m) >= 5:
				_start(m)
		"boss":
			var b := _boss(m)
			if b == null:
				return
			_boss_t += 1.0 / 60.0
			if _boss_t >= _at:
				var part := OS.get_environment("HH_SHOT_BOSS_HP")
				if part != "":
					b.health.current = mini(b.health.current, int(b.health.max * float(part)))
				_start(m)
		"frenzy":
			var f := _boss(m)
			if f == null:
				return
			if BossFrenzy.on(f):
				_boss_t += 1.0 / 60.0
			else:  # 광폭이 켜질 때까지 체력을 낮춰 둔다 (쓰러지지는 않게)
				f.health.current = clampi(f.health.current, 1, int(f.health.max * 0.09))
			if _boss_t >= _at:
				_start(m)


## 패 고르기: 봇은 다음 틱에 첫 장을 집으므로, 화면은 연 채 '고르는 중' 표시만 비워 봇이 못 집게 하고 펼쳐지는 모습부터 담는다 (판은 멈춘 그대로).
func _on_cards(sc: SealChoice) -> void:
	if not sc.cards.visible or not sc.is_open() or _rec or not _mode in ["cards", "major"]:
		return
	if (_mode == "major") != sc.major:
		return
	_choices += 1
	if _choices >= int(_at):
		_start(current_scene)
		sc.choices = [] as Array[UpgradeDef]


func _start(m: Node) -> void:
	_rec = true
	K = 1
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	GameTime.set_base(1.0)
	print("[store] rec start %s elapsed %.1f wave %d size %s" % [_mode, m.state.elapsed, m.spawner.waves.index + 1, str(root.size)])


func _alive(m: Node) -> int:
	var view := _view()
	var n := 0
	for e in m.spawner.get_children():
		if e is Enemy and not (e as Enemy).health.is_dead() and view.has_point((e as Enemy).global_position):
			n += 1
	return n


func _view() -> Rect2:
	var t := root.get_canvas_transform().affine_inverse()
	return t * Rect2(Vector2.ZERO, root.get_visible_rect().size)


func _boss(m: Node) -> Enemy:
	for e in m.spawner.get_children():
		if e is Enemy and (e as Enemy).data and (e as Enemy).data.is_boss and not (e as Enemy).health.is_dead():
			return e
	return null


func _on_frame() -> void:
	_frame += 1
	_armed = _rec and not _done and _frame % EVERY == 0
	RenderingServer.render_loop_enabled = _armed or _frame < 30


func _on_drawn() -> void:
	if not _armed:
		return
	_armed = false
	var img := root.get_texture().get_image()
	img.save_jpg("%s/big/s_%04d.jpg" % [_out, _n], 0.95)
	img.resize(360, 360 * img.get_height() / img.get_width(), Image.INTERPOLATE_BILINEAR)
	img.save_jpg("%s/small/t_%04d.jpg" % [_out, _n], 0.8)  # 고르기용 작은 그림 (이것만 받아 보고 큰 그림은 고른 것만)
	if is_instance_valid(_main):
		var b := _boss(_main)
		_csv.append("%d,%.2f,%d,%d,%.0f,%.2f" % [_n, _main.state.elapsed, _alive(_main), _main.state.kills,
			_main.player.global_position.distance_to(b.global_position) if b else -1.0, float(b.health.current) / b.health.max if b else -1.0])
	_n += 1
	if _n >= int(_secs * FPS / EVERY):
		_finish()


func _finish() -> void:
	_done = true
	_rec = false
	RenderingServer.render_loop_enabled = true
	var f := FileAccess.open(_out + "/meta.csv", FileAccess.WRITE)
	f.store_string("\n".join(_csv))
	f.close()
	print("[store] done %d size %s" % [_n, str(root.get_texture().get_size())])
	BossSim.reset_globals()
	if current_scene:
		current_scene.queue_free()
	for i in 5:
		await process_frame
	quit(0)
