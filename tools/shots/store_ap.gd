extends "res://tools/sim/game_autopilot.gd"
## 스토어 화면 그림 촬영 (12-24 store/listing-29, 판 30은 store/listing-30): 진짜 판을 자동 조작 봇이 하고, 고른 때부터 연속 칸을 큰 그림으로 남긴다 (고르는 건 사람 눈).
## 찍기 전까지는 4배속 + 그리지 않음 (빠름), 찍는 동안은 1배속 · 30칸/초로 돌며 EVERY칸마다 한 장만 그려 담는다.
## 게임 코드·자료는 그대로. 영웅 체력만 바닥에 닿기 전에 채운다 (도중에 지지 않게). 싸움 화면에는 시험판 글씨가 없다 (고르기·설정 화면에만 있음).
## 클라우드: capture.yml -f resolution=1440x2560 -f fixed_fps=30 -f hh_env=HH_AP_STAGE=..,HH_AP_HERO=..,HH_AP_SEEDS=11,HH_AP_MISS=0,HH_LANG=ko
## 인자: <출력 폴더> <waves|time|boss|frenzy|cards|major> <찍을 초> [waves: 몇째 물결(1부터) · boss: 나온 뒤 몇 초 · frenzy: 대장 광폭 뒤 몇 초 · cards·major: 몇 번째 고르기]
## env: HH_AP_SUMMON=1 (원정: 찍는 동안 주인 영웅 부르기), HH_SHOT_BOSS_HP=0.6 (찍기 시작할 때 대장 체력을 이 몫까지 깎고 시작)
##      영상: HH_SHOT_EVERY=1, HH_SHOT_FPS=60 (--fixed-fps 60과 같게) → 모든 칸. HH_SHOT_FIT=1 = 창이 화면보다 크면 9:16으로 줄여 맞춤
##      HH_SHOT_KILL=1 = 정한 기술(CAST)이 나가면 대장이 그 한 방에 쓰러짐 (끝내기, 모드 frenzy). 판이 끝나도 정한 초까지 찍음
##      HH_SHOT_NO_COMBO=1 = 연타 글씨 끔 (잘라 쓸 장면)
##      HH_SHOT_NO_BARS=1 = 적 체력 막대 끔 · HH_SHOT_BEST=1 = 기술이 막 나간 볼 만한 칸만 담음 (받기 가벼움)
##      HH_SHOT_PICK=0.8: 큰 변형 패를 0.8초 보여 준 뒤 가운데를 고르고 싸움까지 이어 찍음 (waves로 앞 물결부터 찍으면 고르기 전후가 한 줄로)
##      HH_SHOT_MP4=1: ffmpeg가 있으면 다 찍고 clip.mp4로 묶은 뒤 큰 그림을 지움 (없으면 그대로 둠)
## 소리: fix/sound-29의 FeedbackAudio.probe가 있으면 난 소리를 snd.txt에 (시각 = 영상 초). 꼴은 tools/audit/sound_trace.gd와 같아 tools/audio/mix_trace.py가 읽는다.
##      장면의 상태 (패·기술·아군): promo_state.gd의 HH_SHOT_BUILD·HH_SHOT_CAST·HH_SHOT_ALLY·HH_SHOT_SUMMON · HH_SHOT_FOES=5: 화면 안 적이 이만큼일 때 찍기 시작 (waves)
##      대장 등장 카드부터: 모드 boss, 넷째 인자 0. 콘티 장면마다의 명령은 python tools/shots/promo_shots.py
## 결과: big/s_0000.jpg …, 작은 그림 small/t_0000.jpg …, meta.csv (StoreMarks). 칸 추리기: python tools/shots/store_pick.py <결과 폴더> <장면>

## 화면 크기 후보 (HH_SHOT_FIT=1): 창이 화면보다 커서 줄어들면 다음 것으로 (갤럭시북 화면이 낮다). 모두 9:16.
const SIZES: Array[Vector2i] = [Vector2i(1080, 1920), Vector2i(900, 1600), Vector2i(720, 1280), Vector2i(540, 960)]
const Clock := preload("res://tools/shots/promo_clock.gd")
const State := preload("res://tools/shots/promo_state.gd")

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
var _csv := PackedStringArray([StoreMarks.HEAD])
var _marks := StoreMarks.new()
var _every := maxi(int(OS.get_environment("HH_SHOT_EVERY")), 1) if OS.get_environment("HH_SHOT_EVERY") != "" else 3
var _fps := float(OS.get_environment("HH_SHOT_FPS")) if OS.get_environment("HH_SHOT_FPS") != "" else 30.0
var _pick_at := float(OS.get_environment("HH_SHOT_PICK")) if OS.get_environment("HH_SHOT_PICK") != "" else 0.0
var _best := OS.get_environment("HH_SHOT_BEST") == "1"
var _snd := PackedStringArray()
var _held: Array[UpgradeDef] = []
var _foes := maxi(int(OS.get_environment("HH_SHOT_FOES")), 1) if OS.get_environment("HH_SHOT_FOES") != "" else 5
var _state := State.new()
var _near_r := float(OS.get_environment("HH_SHOT_NEAR_R")) if OS.get_environment("HH_SHOT_NEAR_R") != "" else 230.0
var _eased := 0.0  # 물결을 기다린 초: 6초마다 바라는 적 수를 하나씩 낮춤 (끝내 안 찍히지 않게)
var _kill := OS.get_environment("HH_SHOT_KILL") == "1"
var _summon := OS.get_environment("HH_AP_SUMMON") == "1"


func plan() -> Dictionary:
	var d := _env_plan()
	d["speed"] = 4
	return d


## 찍는 도중 판이 끝나도 (대장을 쓰러뜨린 뒤) 정한 초까지 담고 나서 치운다.
func _one(st: StageTheme, hero_path: String, s: int, miss: float) -> Dictionary:
	var r: Dictionary = await super(st, hero_path, s, miss)
	while _rec and not _done:
		await process_frame
	return r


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
	physics_frame.connect(_film)
	print("[store] every %d fps %.0f" % [_every, _fps])
	Clock.apply()
	(load("res://tools/shots/store_look.gd") as GDScript).call("apply")  # 출시 빌드와 같은 모습
	(load("res://scripts/fx/feedback_audio.gd") as GDScript).set("probe", _on_sound)  # 그 칸이 없는 판이면 아무 일 없음
	Engine.physics_jitter_fix = 0.0
	if OS.get_environment("HH_SHOT_FIT") == "1":
		_fit()
	super()


## 소리 부탁 한 줄 (거르기 전): 멈춤·느린 시간이 있어도 영상과 맞게 칸 수로 센 초를 적는다.
func _on_sound(kind: StringName, gap: float, pitch: float, db: float, key: bool) -> void:
	if _rec:
		_snd.append("[snd] %.3f %d %s %.3f %.3f %.1f - %d" % [_n * _every / _fps, _n, kind, gap, pitch, db, int(key)])


## 테두리 없는 창으로 큰 것부터 (테두리 있는 창은 윈도우가 화면 크기로 줄인다).
func _fit() -> void:
	root.borderless = true
	for s in SIZES:
		root.size = s
		for i in 3:
			await process_frame
		if root.size == s:
			print("[store] window %s" % str(s))
			return
	print("[store] window NOT 9:16: %s" % str(root.size))


func _settings(hero_path: String) -> void:
	super(hero_path)
	GameSettings.intro_seen = true
	GameSettings.seen_stories = PackedStringArray(["gwanggaeto", "sejong", "shin_saimdang", "yi_sun_sin"])
	GameSettings.tips_enabled = false  # 처음 안내 띠 (화면을 가림)
	if OS.get_environment("HH_SHOT_NO_COMBO") == "1":  # 설정에 있는 '연타 글씨' 끄기: 잘라 쓸 그림에서 글씨가 반쯤 잘리지 않게
		GameSettings.combo_text = false
	if OS.get_environment("HH_SHOT_NO_BARS") == "1":  # 설정에 있는 '적 체력 막대' 끄기
		GameSettings.enemy_hp_bars = false
	GameSettings.save_settings()


func _on_node_added(n: Node) -> void:
	super(n)
	if n is SealChoice:
		n.ready.connect(func() -> void: (n as SealChoice).cards.visibility_changed.connect(_on_cards.bind(n)))


## 그림이 나오게 게임 시계(GameTime.clock)만 비운다 (시뮬 표시라 효과를 안 그림). 싸움·내닫기 시계는 틱 시계 그대로.
func _clocks() -> void:
	super()
	GameTime.clock = Callable()
	_film()


## 그림 시각 = 판 시각 (물리 틱): 멈춤·컷인·등장 카드가 영상 속에서 제 길이로 흐른다.
func _film() -> void:
	if _g0 >= 0:
		GameTime.film_ms = _wall_ms()


func _skill_tick(c: SkillCaster) -> bool:
	if c and c.is_counter_open():
		c.cast(SkillCaster.Slot.COUNTER)
		return true
	return false


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _done:
		return
	_main = m
	_marks.watch(m.player, bot.caster)
	bot.dash_attack = true
	var h: Node = bot.player.health
	if h.current < h.max * 0.35:
		h.current = int(h.max * 0.75)
	if not _rec:
		_wait_for(m, bot)
	else:
		State.hush(m)
		var b := _boss(m)
		if b and _kill and _state.fired and not _guarded(b):  # 정한 기술이 나가면 그 한 방에 쓰러진다 (광폭 뒤에만 쓰러질 수 있어 모드는 frenzy)
			b.health.current = 1
		elif b:  # 찍는 동안 대장이 쓰러져 장면이 끊기지 않게
			b.health.current = maxi(b.health.current, int(b.health.max * 0.06))
		if not m.is_choosing():
			_state.tick(m, bot.caster, _in_view(m), 1.0 / 60.0)
	if _rec and _summon and m.hud and m.hud.summon_button:
		m.hud.summon_button.summon()
	if _rec and _state.stay_left > 0.0:
		m.player.set_move_input(Vector2.ZERO)
		return
	super(m, bot, zh, tally, tap, miss, r)


func _wait_for(m: Node, bot: StageSim) -> void:
	var w: WaveRunner = m.spawner.waves
	match _mode:
		"waves":
			if w and w.phase == WaveRunner.Phase.RUN and w.index >= int(_at) - 1:
				_eased += 1.0 / 60.0
				if _alive(m) >= maxi(_foes - int(_eased / 6.0), 5) and _framed(m):
					_start(m)
		"time":  # 물결이 없는 판 (끝없는 싸움): 시작하고 몇 초 뒤, 적이 찼을 때
			if m.state.elapsed >= _at and _alive(m) >= _foes and _framed(m):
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
				if not _kill or not _guarded(f):
					_boss_t += 1.0 / 60.0
				if _kill:  # 기다리는 동안 먼저 쓰러지지 않게
					f.health.current = maxi(f.health.current, int(f.health.max * 0.2))
			else:  # 광폭이 켜질 때까지 체력을 낮춰 둔다 (쓰러지지는 않게)
				f.health.current = clampi(f.health.current, 1, int(f.health.max * 0.09))
			if _boss_t >= _at and (not _kill or _in_reach(m, f)):
				_start(m)


## 광폭 외침·단계 바뀜의 '무적': 끝내기는 이것이 풀린 뒤에만 된다.
func _guarded(b: Enemy) -> bool:
	return b.phase_invuln > 0.0 or BossFrenzyRoar.roaring(b)


## 끝내기를 찍을 만한 자리: 대장이 화면 안쪽에 있고 영웅이 곁에.
func _in_reach(m: Node, b: Enemy) -> bool:
	return Rect2(0.15, 0.18, 0.7, 0.5).has_point(StoreMarks._at(b, root)) and b.global_position.distance_to(m.player.global_position) < 240.0


## 패 고르기: 봇은 다음 틱에 첫 장을 집으므로, 화면은 연 채 '고르는 중' 표시만 비워 봇이 못 집게 하고 펼쳐지는 모습부터 담는다 (판은 멈춘 그대로).
func _on_cards(sc: SealChoice) -> void:
	if not sc.cards.visible or not sc.is_open():
		return
	if _rec and sc.major and _pick_at > 0.0:
		print("[store] major at %.2f" % (_n * _every / _fps))
		_hold(sc)
		return
	if _rec or not _mode in ["cards", "major"]:
		return
	if (_mode == "major") != sc.major:
		return
	_choices += 1
	if _choices >= int(_at):
		_start(current_scene)
		_hold(sc)


func _hold(sc: SealChoice) -> void:
	_held = sc.choices
	sc.choices = [] as Array[UpgradeDef]
	if _pick_at > 0.0:
		_pick_later(sc)


func _pick_later(sc: SealChoice) -> void:
	for i in int(_pick_at * _fps):
		await process_frame
	if is_instance_valid(sc) and not _done:
		sc.choices = _held
		sc.pick(mini(1, _held.size() - 1))


func _start(m: Node) -> void:
	if not _mode in ["cards", "major"]:
		_state.begin(m)
	State.clean(m)
	_rec = true
	K = 1
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	GameTime.set_base(1.0)
	print("[store] rec start %s elapsed %.1f wave %d size %s" % [_mode, m.state.elapsed, m.spawner.waves.index + 1, str(root.size)])


## 정한 기술·아군을 찍는 장면은 영웅이 화면 가운데쯤이고 적 셋 이상이 곁일 때부터 (전장 가장자리에서 시작하지 않게).
func _framed(m: Node) -> bool:
	if OS.get_environment("HH_SHOT_NEAR") == "" and OS.get_environment("HH_SHOT_CAST") == "" and OS.get_environment("HH_SHOT_ALLY") == "" and OS.get_environment("HH_SHOT_SUMMON") == "":
		return true
	var near := _in_view(m).filter(func(e: Enemy) -> bool: return e.global_position.distance_to(m.player.global_position) < _near_r)
	return Rect2(0.36, 0.38, 0.28, 0.26).has_point(StoreMarks._at(m.player, root)) and near.size() >= maxi(int(OS.get_environment("HH_SHOT_NEAR")) - int(_eased / 6.0), 3)


func _alive(m: Node) -> int:
	return _in_view(m).size()


## 화면 안에 살아 있는 적.
func _in_view(m: Node) -> Array:
	var view := _view()
	return m.spawner.get_children().filter(func(e: Node) -> bool:
		return e is Enemy and not (e as Enemy).health.is_dead() and view.has_point((e as Enemy).global_position))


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
	_armed = _rec and not _done and _frame % _every == 0
	RenderingServer.render_loop_enabled = _armed or _frame < 30


func _on_drawn() -> void:
	if not _armed:
		return
	_armed = false
	if _best and not _worth():
		_next()
		return
	var img := root.get_texture().get_image()
	img.save_jpg("%s/big/s_%04d.jpg" % [_out, _n], 0.95)
	if _every == 1 and _n % 6 != 0:  # 영상: 작은 그림은 초당 열 장이면 된다
		_next()
		return
	img.resize(360, 360 * img.get_height() / img.get_width(), Image.INTERPOLATE_BILINEAR)
	img.save_jpg("%s/small/t_%04d.jpg" % [_out, _n], 0.8)  # 고르기용 작은 그림 (이것만 받아 보고 큰 그림은 고른 것만)
	_next()


## 볼 만한 칸인가 (HH_SHOT_BEST=1): 방금 기술이 나갔고 영웅이 화면 가운데쯤, 적이 여덟 넘게 (대장이 있으면 대장도 화면 안).
func _worth() -> bool:
	if not is_instance_valid(_main) or _marks._since(_marks._skill_f) > 0.7:
		return false
	var h := StoreMarks._at(_main.player, root)
	var b := _boss(_main)
	if absf(h.x - 0.5) > 0.32 or h.y < 0.25 or h.y > 0.78:
		return false
	return Rect2(0.1, 0.2, 0.8, 0.6).has_point(StoreMarks._at(b, root)) if b else _alive(_main) >= 8


func _next() -> void:
	if is_instance_valid(_main):
		_csv.append(_marks.row(_n, _main, root, _boss(_main), _alive(_main)))
	_n += 1
	if _n >= int(_secs * _fps / _every):
		_finish()


func _finish() -> void:
	_done = true
	_rec = false
	(load("res://scripts/fx/feedback_audio.gd") as GDScript).set("probe", Callable())  # 람다를 남긴 채 끝내면 double free
	RenderingServer.render_loop_enabled = true
	physics_frame.disconnect(_film)
	GameTime.film_ms = -1
	var f := FileAccess.open(_out + "/meta.csv", FileAccess.WRITE)
	f.store_string("\n".join(_csv))
	f.close()
	f = FileAccess.open(_out + "/snd.txt", FileAccess.WRITE)
	f.store_string("\n".join(_snd))
	f.close()
	if OS.get_environment("HH_SHOT_MP4") == "1":
		_encode()
	print("[store] done %d size %s" % [_n, str(root.get_texture().get_size())])
	BossSim.reset_globals()
	if current_scene:
		current_scene.queue_free()
	for i in 5:
		await process_frame
	quit(0)


## 큰 그림 → clip.mp4 (x264, 눈에 띄는 뭉개짐 없게 crf 14). 묶였을 때만 큰 그림을 지운다.
func _encode() -> void:
	var out: Array = []
	var rc := OS.execute("ffmpeg", ["-v", "error", "-y", "-framerate", "%d" % int(_fps / _every), "-i", _out + "/big/s_%04d.jpg",
		"-vf", "scale=out_range=tv,format=yuv420p", "-c:v", "libx264", "-crf", OS.get_environment("HH_SHOT_CRF") if OS.get_environment("HH_SHOT_CRF") != "" else "14", "-preset", "medium", _out + "/clip.mp4"], out, true)
	print("[store] ffmpeg rc %d %s" % [rc, "".join(out).left(300)])
	if rc == 0 and FileAccess.file_exists(_out + "/clip.mp4"):
		for n in DirAccess.get_files_at(_out + "/big"):
			DirAccess.remove_absolute(_out + "/big/" + n)
