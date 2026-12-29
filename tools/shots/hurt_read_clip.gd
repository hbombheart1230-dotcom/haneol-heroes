extends "res://tools/sim/game_autopilot.gd"
## 맞은 순간이 보이나 (12-25 사용자 "언제 맞았는지를 잘 모르겠어"): 봇이 진짜 판을 도는 것을 60틀 그대로 찍는다. 전·후 가지에서 같은 인자면
## 같은 싸움이 나온다 (멈춤·번쩍 시각은 그린 칸으로: GameTime.film_ms). 고른 물결까지는 4배속 + 안 그림, 찍는 동안 1배속.
## capture.yml: script=res://tools/shots/hurt_read_clip.gd args="{OUT} <물결(1부터)> <초>" fixed_fps=60 resolution=540x960
##   hh_env=HH_AP_STAGE=manchuria_395,HH_AP_HERO=gwanggaeto,HH_AP_SEEDS=11,HH_AP_MISS=0.5,HH_BOT=v17sloppy,HH_HR_CARDS=1
## HH_HR_HITS=<씨앗>: 다 익힌 영웅은 15초에 한 번도 안 맞을 만큼 세서, 막기를 빼고 불규칙한 때(0.8~2.8초)에 가장 가까운 적의 타를 넣는다
##   (진짜 맞는 길 Player.apply_hit, 넷에 하나는 큰 맞음; 무적이면 게임 규칙대로 안 맞고 다음 틀에 다시). 때는 씨앗이 정해 찍는 사람도 모른다.
## HH_HR_FAST=1: 무적이 끝나는 대로 바로 또 (1초에 두 번 남짓, 규칙에서 가장 잦은 맞음 — 지옥처럼 몰아 맞는 장면).
## HH_HR_LONG=<초>: 영상이 끝난 뒤에도 그리지 않고 이만큼까지 이어 돌며 기록만 남긴다 (칸 번호는 이어진다).
## 결과: <OUT>/clip/f_0000.png + times.txt (영상) · <OUT>/truth/hits.csv (맞은 칸·피해·원인) · draws.csv (칸마다 그리기 횟수)
##   · truth/h<번호>_<칸>.png (맞기 바로 앞 -1, 맞은 칸 0, 0.05·0.1·0.2·0.35초). truth는 영상에서 맞은 수를 센 뒤에 연다.
##   · truth/tells.csv (칸마다 바닥 예고: 적 번호·이름·굵기 세기 near·테 진하기·영웅이 안인지·남은 초·달리는 중·영웅이 내닫는 중).

const STEPS := [0, 3, 6, 12, 21]

var _out := ""
var _wave_at := 5
var _secs := 15.0
var _rec := false
var _done := false
var _n := 0
var _frame := 0
var _main: Node
var _hits := PackedStringArray(["frame,kind,amount,max,cause,enemy,foe"])
var _draws := PackedStringArray(["frame,draws"])
var _want := {}  # 칸 → [이름, …]
var _before: Image
var _pend: Array = []
var _tells := PackedStringArray(["frame,foe,id,near,alpha,inside,left,running,dashing"])
var _long := 0
var _hit_n := 0
var _dice: RandomNumberGenerator
var _next_hit := 0


func plan() -> Dictionary:
	var d := _env_plan()
	d["speed"] = 4
	return d


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	_wave_at = int(a[1]) if a.size() > 1 else 5
	_secs = float(a[2]) if a.size() > 2 else 15.0
	_long = int(float(OS.get_environment("HH_HR_LONG")) * 60.0)
	for d in ["clip", "truth"]:
		DirAccess.make_dir_recursive_absolute(_out.path_join(d))
	RenderingServer.frame_post_draw.connect(_on_drawn)
	process_frame.connect(_on_frame)
	physics_frame.connect(_film)
	Engine.physics_jitter_fix = 0.0
	if OS.get_environment("HH_HR_CARDS") == "1":
		root.add_child.call_deferred((load("res://tools/sim/all_cards.gd") as GDScript).new())
	super()


func _film() -> void:
	if _g0 >= 0:
		GameTime.film_ms = _wall_ms()


## 그림이 나오게 게임 시계만 비운다 (시뮬 표시라 효과를 안 그림) — 대신 그린 칸 시각.
func _clocks() -> void:
	super()
	GameTime.clock = Callable()
	_film()


func _settings(hero_path: String) -> void:
	super(hero_path)
	GameSettings.tips_enabled = false
	GameSettings.save_settings()


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _done:
		return
	if _main != m:
		_main = m
		m.player.hurt.connect(func(a: int) -> void: _on_hurt("hurt", a))
		m.player.light_hurt.connect(func(a: int) -> void: _on_hurt("light", a))
	var h: Node = bot.player.health
	if h.current < h.max * 0.4:  # 지지 않게 (바닥에 닿기 전에 채움)
		h.current = int(h.max * 0.9)
	var w: WaveRunner = m.spawner.waves
	if not _rec and w and w.phase == WaveRunner.Phase.RUN and w.index >= _wave_at - 1 and not m.is_choosing() and bot.enemies().size() >= 5:
		_rec = true
		K = 1
		Engine.physics_ticks_per_second = 60
		Engine.max_physics_steps_per_frame = 8
		GameTime.set_base(1.0)
	if _rec and OS.get_environment("HH_HR_HITS") != "":
		_force(m.player, bot)
	super(m, bot, zh, tally, tap, miss, r)


func _force(p: Player, bot: StageSim) -> void:
	if _dice == null:
		_dice = RandomNumberGenerator.new()
		_dice.seed = int(OS.get_environment("HH_HR_HITS"))
		_next_hit = _n + _dice.randi_range(30, 120)
	var g := p.get_node_or_null(PlayerGuard.NODE_NAME)
	if g:
		g.free()
	if _n < _next_hit or p.is_invulnerable():
		return
	var by: Enemy = null
	for e: Enemy in bot.enemies():
		if by == null or e.global_position.distance_squared_to(p.global_position) < by.global_position.distance_squared_to(p.global_position):
			by = e
	if by == null or by.global_position.distance_to(p.global_position) > 260.0:
		return
	var was := HitLog.cur
	HitLog.cur = by
	p.apply_hit(roundi(p.health.max * (0.26 if _dice.randf() < 0.25 else 0.11)), &"melee")
	HitLog.cur = was
	_next_hit = _n + (_dice.randi_range(12, 30) if OS.get_environment("HH_HR_FAST") == "1" else _dice.randi_range(48, 168))


func _on_hurt(kind: String, amount: int) -> void:
	if _rec and not _done:
		var p: Player = _main.player
		var e := p.hit_log.src as Enemy if is_instance_valid(p.hit_log.src) else null
		_pend.append("%s,%d,%d,%s,%s,%d" % [kind, amount, p.health.max, p.hit_log.last, e.data.id if e and e.data else "-", e.get_instance_id() if e else 0])


func _on_frame() -> void:
	_film()
	_frame += 1
	var film := _n < int(_secs * 60.0)
	if _rec and not _done and not film:  # 영상 뒤: 기록만
		_note_tells()
		for x: String in _pend:
			_hits.append("%d,%s" % [_n, x])
		_pend.clear()
		_n += 1
		if _n >= _long:
			_finish()
	RenderingServer.render_loop_enabled = (_rec and film) or _frame < 30


func _note_tells() -> void:
	var p: Player = _main.player
	for e: Enemy in _main.get_tree().get_nodes_in_group(Enemy.GROUP):
		var rim := e.get_node_or_null(^"TelegraphRim") as CanvasItem
		if rim == null or e.attack == null or e.attack.is_shoot() or not EnemyArt.telling(e):
			continue
		_tells.append("%d,%d,%s,%d,%.2f,%d,%.3f,%d,%d" % [_n, e.get_instance_id(), e.data.id, TellFirst.near(e), rim.modulate.a, int(e.attack.contains(p.global_position)),
			minf(EnemyAttackPhase.strike_left(e.attack), 9.0), int(ChargeRun.running(e)), int(p.is_dashing())])


func _on_drawn() -> void:
	if not _rec or _done or _n >= int(_secs * 60.0):
		return
	_note_tells()
	var img := root.get_texture().get_image()
	img.convert(Image.FORMAT_RGB8)
	for x: String in _pend:
		_hits.append("%d,%s" % [_n, x])
		if x.begins_with("hurt") and _hit_n < 12:
			_hit_n += 1
			if _before:
				_before.save_png("%s/truth/h%02d_a-1.png" % [_out, _hit_n])
			for s: int in STEPS:
				_want[_n + s] = (_want.get(_n + s, []) as Array) + ["h%02d_b%02d" % [_hit_n, s]]
	_pend.clear()
	for name: String in _want.get(_n, []):
		img.save_png("%s/truth/%s.png" % [_out, name])
	_draws.append("%d,%d" % [_n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
	img.save_png("%s/clip/f_%04d.png" % [_out, _n])
	_before = img
	_n += 1
	if _n >= maxi(int(_secs * 60.0), _long):
		_finish()


func _finish() -> void:
	_done = true
	var times := PackedStringArray()
	for i in mini(_n, int(_secs * 60.0)):
		times.append(str(roundi(i * 1000.0 / 60.0)))
	_write("clip/times.txt", times)
	_write("truth/hits.csv", _hits)
	_write("truth/draws.csv", _draws)
	_write("truth/tells.csv", _tells)
	GameTime.film_ms = -1
	BossSim.reset_globals()
	if current_scene:
		current_scene.queue_free()
	for i in 5:
		await process_frame
	quit(0)


func _write(name: String, rows: PackedStringArray) -> void:
	var f := FileAccess.open(_out.path_join(name), FileAccess.WRITE)
	f.store_string("\n".join(rows) + "\n")
	f.close()
