extends "res://tools/sim/game_autopilot.gd"
## 잡몹에게 '예고가 안 보인 채' 맞은 몫 (12-29, 35와 36 견주기). 봇이 진짜 판을 대장 앞까지 돌고, 영웅이 안에 선 근접 예고마다
## 치기 0.3초·0.1초 전에 그 예고와 그 몸을 숨긴 그림을 한 번씩 더 그려 화면에서 정말 보이는 점을 센다 (why_hit_clip의 재기 그대로, 숨기는 곳만 바닥 채움까지).
## 판은 안 바뀐다 (화면 쪽 항목만 껐다 켬). 대장·정예도 적지만 줄에 급(rank)이 있다. 영웅 체력은 바닥나기 전에 채운다.
## capture.yml: args="{OUT} <전장.전장.전장>" fixed_fps=60 resolution=540x960 timeout_min=38
##   hh_env=HH_AP_SEEDS=11_23_37,HH_AP_MISS=0.5,HH_BOT=v17sloppy,HH_UH_MIN=30 — 전장마다 Godot 하나씩 띄운다.
## 결과: <OUT>/<전장>_hits.csv (맞은 한 건, 앞은 이 도구 칸 뒤는 HitRecord 칸) · _tells.csv (잰 예고) · _runs.csv (씨앗마다 끝난 시각)

const WIN := 110
const STEP := 3
const AT := [0.3, 0.1]

var _out := ""
var _mine := false
var _kids: Array[int] = []
var _main: Node
var _t0 := 0
var _frame := 0
var _busy := false
var _pics := 0
var _hr := HitRecord.new()
var _in := {}  # 적 번호 → [예고 차례, 안에 든 틱]
var _m := {}  # 적 번호 → {serial, 0.3: [...], 0.1: [...]}
var _shot := {}  # 화살 번호 → 보이는 점
var _last_arrow := {}  # 쏜 적 번호 → 그 화살의 마지막 잰 값
var _hits: FileAccess
var _tells: FileAccess
var _runs: FileAccess


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	_out = a[0]
	_t0 = Time.get_ticks_msec()
	var kid := OS.get_environment("HH_UH_KID")
	if kid == "":
		for s in a[1].split("."):
			OS.set_environment("HH_UH_KID", s)
			OS.set_environment("HH_AP_STAGE", s)
			_kids.append(OS.create_process(OS.get_executable_path(), PackedStringArray(["--path", ".", "--rendering-driver", "opengl3", "--resolution", "540x960",
				"--fixed-fps", "60", "--log-file", "%s/%s.log" % [_out, s], "-s", "res://tools/shots/unseen_hits.gd", "--", _out])))
		process_frame.connect(_watch)
		return
	_mine = true
	_hits = FileAccess.open("%s/%s_hits.csv" % [_out, kid], FileAccess.WRITE)
	_tells = FileAccess.open("%s/%s_tells.csv" % [_out, kid], FileAccess.WRITE)
	_runs = FileAccess.open("%s/%s_runs.csv" % [_out, kid], FileAccess.WRITE)
	_hits.store_line("seed,foe_id,serial,in_sec,since,reg3,vis3,con3,body3,reg1,vis1,con1,body1,rim_a,others,arrow_px,atk,arad,aim_d,zero," + HitRecord.header())
	_tells.store_line("seed,t,foe,rank,id,serial,at,reg,vis,con,body,rim_a,others,kind,dist")
	_runs.store_line("seed,end_t,wave,boss,wall")
	process_frame.connect(_on_frame)
	physics_frame.connect(_film)
	Engine.physics_jitter_fix = 0.0
	super()


func plan() -> Dictionary:
	var d := _env_plan()
	d["speed"] = 2
	return d


func _watch() -> void:
	RenderingServer.render_loop_enabled = false
	OS.delay_msec(500)
	if not _kids.any(func(p: int) -> bool: return OS.is_process_running(p)):
		quit(0)


func _late() -> bool:
	var lim := float(OS.get_environment("HH_UH_MIN")) if OS.get_environment("HH_UH_MIN") != "" else 30.0
	return Time.get_ticks_msec() - _t0 > lim * 60000.0


func _film() -> void:
	if _g0 >= 0:
		GameTime.film_ms = _wall_ms()


func _clocks() -> void:  # 그림이 나오게 게임 시계만 비움 (hurt_read_clip과 같음)
	super()
	GameTime.clock = Callable()
	_film()


func _settings(hero_path: String) -> void:
	super(hero_path)
	GameSettings.tips_enabled = false
	GameSettings.save_settings()
	_limit = 0.0 if _late() else 900.0
	_in.clear(); _m.clear(); _shot.clear(); _last_arrow.clear()


func _tick(m: Node, bot: StageSim, zh: ZoneHop, tally: VsTally, tap: Array, miss: float, r: Dictionary) -> void:
	if _main != m:
		_main = m
		m.player.hurt.connect(_on_hurt)
		m.player.light_hurt.connect(_on_hurt)
	if _limit > 0.0 and (m.spawner.boss_spawned_once or _late()):  # 잡몹 몫만: 대장이 나오면 다음 씨앗
		_limit = 0.0
		_runs.store_line("%d,%.1f,%s,%d,%d" % [_game_seed, m.state.elapsed, tally.wave, int(m.spawner.boss_spawned_once), (Time.get_ticks_msec() - _t0) / 1000])
		_runs.flush()
	var h: Node = m.player.health
	if h.current < h.max * 0.4:
		h.current = int(h.max * 0.9)
	var list := _foes()
	_hr.tick(list, m.player, _view(), m.state.elapsed)
	for e: Enemy in list:
		var id := e.get_instance_id()
		var a := e.attack
		if a.state == EnemyAttack.State.WINDUP and not a.is_shoot() and a.contains(m.player.global_position):
			var was: Array = _in.get(id, [-1, 0])
			_in[id] = [a.windup_serial, int(was[1]) + 1 if int(was[0]) == a.windup_serial else 1]
		elif a.state == EnemyAttack.State.WINDUP:
			_in.erase(id)
	super(m, bot, zh, tally, tap, miss, r)


func _foes() -> Array:
	return _main.get_tree().get_nodes_in_group(Enemy.GROUP).filter(func(n: Node) -> bool: return n is Enemy and is_instance_valid(n) and (n as Enemy).attack != null and (n as Enemy).data != null)


func _view() -> Rect2:
	return root.get_canvas_transform().affine_inverse() * root.get_visible_rect()


## 세계 → 그림 점. 캔버스 좌표(720 폭)와 그림(540 폭)이 달라 그 비율까지 넣는다 (첫 확인 그림에서 영웅이 구석에 있었다).
func _to_img() -> Transform2D:
	return Transform2D.IDENTITY.scaled(Vector2(root.size) / root.get_visible_rect().size) * root.get_canvas_transform()


func _px(w: Vector2) -> Vector2:
	return _to_img() * w


func _on_frame() -> void:
	_film()
	_frame += 1
	RenderingServer.render_loop_enabled = _frame < 30
	if _busy or _limit <= 0.0 or _main == null or not is_instance_valid(_main) or _main != current_scene or paused or _main.is_choosing() or not _main.state.is_playing():
		return
	var p: Player = _main.player
	var list := _foes()
	for e: Enemy in list:
		var a := e.attack
		if a.state != EnemyAttack.State.WINDUP or a.is_shoot() or not a.contains(p.global_position):
			continue
		var d: Dictionary = _m.get(e.get_instance_id(), {})
		if d.get("serial", -1) != a.windup_serial:
			d = {"serial": a.windup_serial}
			_m[e.get_instance_id()] = d
		for at: float in AT:
			if a.windup_left() <= at and not d.has(at) and (at < 0.2 or a.windup_left() > 0.1):
				d[at] = _measure(e, p, list, at)
	for n in _main.spawner.get_children():
		if n is EnemyArrow and not _shot.has(n.get_instance_id()):
			var s := n as EnemyArrow
			var to := p.global_position - s.global_position
			if to.length() < s.speed * 0.2 + 36.0 and to.dot(s.direction) > 0.0 and absf(to.cross(s.direction)) < 40.0:
				_shot[s.get_instance_id()] = true
				if is_instance_valid(s.shooter):
					_last_arrow[s.shooter.get_instance_id()] = _arrow(s)


func _img() -> Image:
	RenderingServer.force_draw(false)
	var i := root.get_texture().get_image()
	i.convert(Image.FORMAT_RGB8)
	return i


func _see(n: CanvasItem, on: bool) -> void:
	RenderingServer.canvas_item_set_visible(n.get_canvas_item(), on)


func _arrow(s: EnemyArrow) -> int:
	_busy = true
	var full := _img()
	_see(s, false)
	var gone := _img()
	_see(s, true)
	_busy = false
	return int(_diff(full, gone, _px(s.global_position), 60, null)[1])


## [영역 점, 보이는 점, 그 점들의 평균 차, 몸의 보이는 점, 테 진하기, 영웅을 덮은 다른 근접 예고 수]
func _measure(e: Enemy, p: Player, list: Array, at: float) -> Array:
	_busy = true
	var full := _img()
	var rim := e.get_node_or_null(^"TelegraphRim") as CanvasItem
	if rim:
		_see(rim, false)
	var own := e.self_modulate
	RenderingServer.canvas_item_set_self_modulate(e.get_canvas_item(), Color(own, 0.0))
	var no_tell := _img()
	RenderingServer.canvas_item_set_self_modulate(e.get_canvas_item(), own)
	if rim:
		_see(rim, true)
	var tell := _diff(full, no_tell, _px(p.global_position), WIN, e.attack)
	var body := 0
	if e.sprite:
		_see(e.sprite, false)
		var no_body := _img()
		_see(e.sprite, e.sprite.visible)
		body = int(_diff(full, no_body, _px(e.global_position + Vector2(0, -50)), WIN, null)[1])
	_busy = false
	_keep(full, no_tell, p, "%s_%.1f_%d" % [e.data.id, at, int(tell[1])])
	var others := 0
	for o: Enemy in list:
		others += int(o != e and o.attack.state == EnemyAttack.State.WINDUP and not o.attack.is_shoot() and o.attack.contains(p.global_position))
	var out := [int(tell[0]), int(tell[1]), tell[2], body, rim.modulate.a if rim else 0.0, others]
	_tells.store_line("%d,%.2f,%s,%s,%d,%d,%.1f,%d,%d,%.3f,%d,%.2f,%d,%s,%d" % [_game_seed, _main.state.elapsed, e.data.id, HitRecordDash.rank_of(e), e.get_instance_id(), e.attack.windup_serial, at,
		out[0], out[1], out[2], out[3], out[4], out[5], EnemyAttackData.Kind.find_key(e.attack.data.kind), e.global_position.distance_to(p.global_position)])
	_tells.flush()
	return out


## HH_UH_PICS=<장>: 처음 잰 것부터 예고 있음·없음 그림을 나란히 (잣대 확인용).
func _keep(a: Image, b: Image, p: Player, name: String) -> void:
	if _pics >= int(OS.get_environment("HH_UH_PICS")):
		return
	_pics += 1
	var c := Vector2i(_px(p.global_position)).clamp(Vector2i(150, 150), a.get_size() - Vector2i(150, 150)) - Vector2i(150, 150)
	var out := Image.create(600, 300, false, Image.FORMAT_RGB8)
	out.blit_rect(a, Rect2i(c, Vector2i(300, 300)), Vector2i.ZERO)
	out.blit_rect(b, Rect2i(c, Vector2i(300, 300)), Vector2i(300, 0))
	if _pics <= 2:
		a.save_jpg("%s/full_%s_%d.jpg" % [_out, _stage, _pics], 0.85)
		print("[uh] img %s hero %s tex %s" % [a.get_size(), _px(p.global_position), root.get_texture().get_size()])
	out.save_jpg("%s/pic_%s_%02d_%s.jpg" % [_out, _stage, _pics, name], 0.9)


## [본 점 수(예고 영역 안), 0.1 넘게 달라진 점, 그 평균 차]. 점 수는 화면 px로.
func _diff(a: Image, b: Image, mid: Vector2, r: int, zone: EnemyAttack) -> Array:
	var inv := _to_img().affine_inverse()
	var reg := 0
	var n := 0
	var sum := 0.0
	for y in range(maxi(int(mid.y) - r, 0), mini(int(mid.y) + r, a.get_height()), STEP):
		for x in range(maxi(int(mid.x) - r, 0), mini(int(mid.x) + r, a.get_width()), STEP):
			reg += int(zone != null and zone.contains(inv * Vector2(x, y)))
			var c := a.get_pixel(x, y)
			var d := b.get_pixel(x, y)
			var k := (absf(c.r - d.r) + absf(c.g - d.g) + absf(c.b - d.b)) / 3.0
			if k > 0.1:
				n += 1
				sum += k
	return [reg * STEP * STEP, n * STEP * STEP, sum / maxf(n, 1.0)]


func _on_hurt(amount: int) -> void:
	if _main == null or _limit <= 0.0:
		return
	var p: Player = _main.player
	var e: Enemy = p.hit_log.src as Enemy if is_instance_valid(p.hit_log.src) else null
	var now: float = _main.state.elapsed
	var w: WaveRunner = _main.spawner.waves
	var h := _hr.hit(p, amount, p.hit_log.last, e, now, "w%d" % (maxi(w.index, 0) + 1 if w else 0), 1, _view(), _foes())
	var id := e.get_instance_id() if e else 0
	var serial := e.attack.windup_serial if e and e.attack else -1
	var d: Dictionary = _m.get(id, {})
	if d.get("serial", -2) != serial:
		d = {}
	var i: Array = _in.get(id, [-1, 0])
	var none := [-1, -1, -1.0, -1, -1.0, -1]
	var m3: Array = d.get(0.3, none)
	var m1: Array = d.get(0.1, none)
	var last := m1 if d.has(0.1) else m3
	var since := now - float((_hr.rec[e] as Dictionary)["t0"]) if e and _hr.rec.has(e) else -1.0
	var ad: EnemyAttackData = e.attack.data if e and e.attack else null
	# 본 공격 반지름 0인 내려찍기 (바닥 표시만 까는 기술): 예고 시작 자리에 그대로 서 있으면 표시 밖에서도 맞는다 (enemy_attack_hit contains의 <=)
	var zero: bool = ad != null and h["cause"] == "attack" and ad.kind == EnemyAttackData.Kind.SLAM and ad.radius <= 0.0
	var how := "%s,%d,%.1f,%d" % [(ad.resource_path.get_file() if ad.resource_path != "" else ad.resource_name).replace(",", "_") if ad else "-", ad.radius if ad else -1.0,
		p.global_position.distance_to(e.attack.target_point) if ad else -1.0, int(zero)]
	_hits.store_line("%d,%d,%d,%.2f,%.2f,%d,%d,%.3f,%d,%d,%d,%.3f,%d,%.2f,%d,%d,%s,%s" % [_game_seed, id, serial, float(i[1]) / 60.0 if int(i[0]) == serial else 0.0, since,
		m3[0], m3[1], m3[2], m3[3], m1[0], m1[1], m1[2], m1[3], last[4], last[5], _last_arrow.get(id, -1), how, HitRecord.line(h)])
	_hits.flush()
