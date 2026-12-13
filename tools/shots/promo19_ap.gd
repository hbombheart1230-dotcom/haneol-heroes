extends "res://tools/sim/game_autopilot.gd"
## 19.0 세로 광고 촬영 (promo/ad-19 가지만): 진짜 판을 자동 조작 봇이 실제 속도(K=1)로 하고, 고른 구간을 30fps 프레임으로 찍는다.
## 클라우드(capture.yml, HH_FIXED_FPS=30 → --fixed-fps 30)에서 PromoClock.fake로 실제 시각 = 그린 프레임 수 (컷인·소개 카드가 제 속도).
## 봇: 반격이 열리면 반격(3번), 내닫아 치기 켬(2번), 이야기 켬(영웅 대사 컷인·우두머리 소개 카드).
## env: HH_AP_STAGE, HH_AP_HERO, HH_AP_SEEDS(하나), HH_AP_MISS=0, HH_AP_SUMMON=1(찍는 동안 부르기 단추가 차면 바로 누름)
## 인자: <출력 폴더> <waves|boss> <찍을 초> [waves: 시작 초]
##   waves = 판 시작 뒤 [시작]초부터 찍음. boss = 4배속으로 달리다가 우두머리 차례(BOSS_WAIT·BOSS)부터 실제 속도로 찍음.

var _out := ""
var _mode := "waves"
var _secs := 30.0
var _from := 2.0
var _rec := false
var _n := 0
var _done := false
var _summon := OS.get_environment("HH_AP_SUMMON") == "1"  # 원정 판: 주인 영웅 부르기 (같이 싸우기)


func plan() -> Dictionary:
	var d := _env_plan()
	d["miss"] = [0.0]
	d["speed"] = 4 if _arg(1, "waves") == "boss" else 1
	return d


func _arg(i: int, def: String) -> String:
	var a := OS.get_cmdline_user_args()
	return a[i] if a.size() > i else def


func _initialize() -> void:
	PromoClock.fake = true
	_out = _arg(0, "user://promo")
	_mode = _arg(1, "waves")
	_secs = float(_arg(2, "30"))
	_from = float(_arg(3, "2"))
	DirAccess.make_dir_recursive_absolute(_out + "/frames")
	RenderingServer.frame_post_draw.connect(_on_drawn)
	super._initialize()
	SceneBeat.enabled = true  # 진짜 판처럼 장면 끝 박자도


func _settings(hero_path: String) -> void:
	super._settings(hero_path)
	GameSettings.story_enabled = true  # 영웅 대사 컷인 · 소개 카드
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.tips_seen = PackedStringArray()  # 처음 보는 판 (소개 카드)
	GameSettings.tips_enabled = false  # 처음 안내 띠는 끔 (싸움을 가림)
	GameSettings.enemy_hp_bars = false
	GameSettings.save_settings()


func _clocks() -> void:
	super._clocks()
	# 게임 시계 칸은 비운다: 비어 있어야 소개 카드가 '진짜 판'으로 뜬다 (BossIntroPlan.live). 기본 시계가 PromoClock이라 같은 시각.
	GameTime.clock = Callable()
	EnemyAttack.clock = Callable()
	DashStyleRunner.clock = Callable()


func _skill_tick(c: SkillCaster) -> bool:
	if c and c.is_counter_open():
		c.cast(SkillCaster.Slot.COUNTER)
		return true
	return false


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _done:
		return
	bot.dash_attack = true
	if not _rec and not _done:
		var w: WaveRunner = m.spawner.waves
		if _mode == "boss":
			if m.spawner.boss_spawned_once or (w and w.phase in [WaveRunner.Phase.BOSS_WAIT, WaveRunner.Phase.BOSS]):
				_speed(1)
				_start(m)
		elif m.state.elapsed >= _from:
			_start(m)
	if _rec and _summon:
		var b: HomeSummonButton = m.hud.summon_button if m.hud else null
		if b and b.summon():
			print("[promo] summon at elapsed %.1f" % m.state.elapsed)
	super._tick(m, bot, zh, tally, tap, miss, r)


func _speed(k: int) -> void:
	K = k
	Engine.physics_ticks_per_second = 60 * k
	Engine.max_physics_steps_per_frame = 8 * k
	GameTime.set_base(k)


func _start(m: Node) -> void:
	_rec = true
	print("[promo] rec start elapsed %.1f mode %s" % [m.state.elapsed, _mode])


func _on_drawn() -> void:
	if not _rec or _done:
		return
	var img := root.get_texture().get_image()
	if img.get_width() != 1080:
		img.resize(1080, 1920, Image.INTERPOLATE_LANCZOS)
	img.save_jpg("%s/frames/f_%05d.jpg" % [_out, _n], 0.93)
	_n += 1
	if _n % 150 == 0:
		print("[promo] frames %d" % _n)
	if _n >= int(_secs * 30.0):
		_done = true
		_rec = false
		_finish()


func _finish() -> void:
	print("[promo] done frames %d size %s" % [_n, str(root.get_texture().get_size())])
	GameTime.clock = Callable()
	EnemyAttack.clock = Callable()
	DashStyleRunner.clock = Callable()
	BossSim.reset_globals()
	if current_scene:
		current_scene.queue_free()
	for i in 5:
		await process_frame
	quit(0)
