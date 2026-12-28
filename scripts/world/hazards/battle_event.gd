class_name BattleEvent
extends Node2D
## 전장 사건 노드 (BattleEventData): 박자(HazardClock)가 차면 자리를 고르고 예고 → 끝에 모양 안의 적·영웅을 친다.
## 새 예고는 StageHazards.event_free가 허락할 때만 (사건 하나씩·쉬는 틈·우두머리 큰 한 방 중 멈춤). 이미 시작한 예고는 끝까지.
## 그림은 붓 그림만 (먹 번짐 + 붓 고리/붓 획 테), 바닥 번짐은 이 노드, 테는 rim 층(예고 테두리 z). 아군 모습은 AllyShow 자식.

var data: BattleEventData
var host: StageHazards
var clock: HazardClock
var spots := PackedVector2Array()
var angle: float = 0.0
## 시험·도구용 기록.
var strikes: int = 0
var last_enemy_hits: int = 0
var last_hero_hit: bool = false
var enemy_hits_total: int = 0
var hero_hits_total: int = 0
var rng := RandomNumberGenerator.new()
## 안쪽 고리·가운데 획 진하기는 이 바깥 테 진하기 기준값에 맞춰 둔 것 (data.rim_alpha가 다르면 같은 비율로).
const RIM_ALPHA_BASE := 0.85
var _flash: float = 0.0
var _linger: float = 0.0
var rim := Node2D.new()
## 아군 모습 (data.show가 있을 때만).
var show_node: AllyShow
## 그 사건이 보이는 바닥 그림 (data.art가 있을 때만, 시뮬에는 없음).
var art: EventArt
var drop: EventDropFx
## 줄을 따라 날아와 꽂히는 화살 (data.volley가 있을 때만).
var volley: EventVolley
## 띠를 따라 달려 지나가는 적 (data.run이 있을 때만).
var run: EventRunFx
## 판마다 한 번 역사 장면의 때 (data.trigger가 CLOCK이 아닐 때만, 12-16 안 가).
var set_piece: SetPieceTrigger
## 화면을 쓰는 판정 (data.sweep이 있을 때만).
var sweep: SetPieceSweep
## 판마다 한 번 역사 장면 사건 (AllyCallButton이 찾는다).
const SET_PIECE_GROUP := &"set_piece_events"


func _init(d: BattleEventData) -> void:
	data = d
	clock = HazardClock.new(d)
	rng.seed = hash(d.resource_path) if d.resource_path != "" else 4242
	rim.name = "EventRim"
	rim.z_as_relative = false
	rim.z_index = Enemy.ai_data().telegraph_rim_z
	rim.draw.connect(_draw_rim)
	add_child(rim)
	art = EventArt.make(self)
	if art:
		add_child(art)
	drop = EventDropFx.make(self)
	if drop:
		add_child(drop)
	volley = EventVolley.make(self)
	if volley:
		add_child(volley)
	run = EventRunFx.make(self)
	if run:
		add_child(run)
	if d.show:
		show_node = AllyShow.new(d.show, self)  # 아군 모습 (배·기병·신기전) — 읽기만 한다
		add_child(show_node)
	if d.sweep:
		sweep = SetPieceSweep.new(self, d.sweep)
	add_to_group(StepGuard.GROUP)
	if d.is_set_piece():
		set_piece = SetPieceTrigger.new(d)
		add_to_group(SET_PIECE_GROUP)  # 아군 장면 부르기 단추가 찾는다 (AllyCallButton)


## 연타 전진이 예고 중인 자리 안으로 들어가지 않게 (StepGuard). 영웅을 치는 사건만.
func step_danger_at(p: Vector2, r: float) -> bool:
	return clock.warning() and data.hits_hero() and _covers_any(p, r)


func warning() -> bool:
	return clock.warning()


## 친 뒤 남는 자리가 아직 있는가 (BattleEventData.linger_time).
func lingering() -> bool:
	return _linger > 0.0


## 예고 안(여유 30px)에 선 p가 비킬 방향 (안전하면 ZERO) — 시뮬 봇이 본다 (StageSim._dodge_hazard), 영웅을 치는 사건만.
func flee_dir(p: Vector2, r: float) -> Vector2:
	if not (clock.warning() or lingering()) or not data.hits_hero():
		return Vector2.ZERO
	var c := _spot_of(p, r + 30.0)
	return Vector2.ZERO if c == Vector2.INF else EventPlan.push_dir(data, c, angle, p)


## 장면이 도중에 치워지면 떠 있던 몸을 내려놓는다.
func _exit_tree() -> void:
	if sweep:
		sweep.fly(INF)


func _physics_process(delta: float) -> void:
	if host == null:
		return
	var shown := clock.warning() or _flash > 0.0 or _linger > 0.0  # 끝난 틱에도 한 번 더 그려 옅은 번짐을 지운다
	var free := host.running() and host.event_free(self) and host.wave_at_least(data.from_wave)
	if set_piece:  # 역사 장면: 박자 없이 때가 오면 한 번 (예고는 시계가 세어 끝에 친다)
		free = false
		if set_piece.step(delta, host):
			begin_warn()
			clock.warn = maxf(data.warn_time, 0.0001)
			SetPieceHush.begin(data.warn_time + data.hush_time)
	match clock.step(delta, free, host.boss()):
		HazardClock.Event.WARN:
			begin_warn()
		HazardClock.Event.STRIKE:
			strike()
	if sweep and clock.warning():
		sweep.tick(clock.warn_elapsed() - data.warn_time)
	elif sweep:
		sweep.late(delta)
	if sweep:
		sweep.fly(delta / maxf(Engine.time_scale, 0.01))
	_flash = maxf(_flash - delta, 0.0)
	if _linger > 0.0:
		EventField.apply(data, spots, angle, host, delta)
		_linger = maxf(_linger - delta, 0.0)
	if shown or clock.warning():
		queue_redraw()
		rim.queue_redraw()


## 자리를 고르고 예고를 시작한다 (시험이 바로 부를 수도 있다).
func begin_warn() -> void:
	var pts := PackedVector2Array()
	for e in host.enemies():
		if e is Node2D and is_instance_valid(e):
			pts.append((e as Node2D).global_position)
	var p := host.player
	var hero := p.global_position if p else Vector2.ZERO
	var vel := p.velocity if p else Vector2.ZERO
	var view := host.view_rect()
	spots = EventPlan.centers(data, EventPlan.first_center(data, hero, vel, pts, view, rng), view, rng)
	if data.boss_clear > 0.0:
		var bosses := PackedVector2Array()
		for b in get_tree().get_nodes_in_group(Enemy.BOSS_GROUP):
			if b is Node2D and is_instance_valid(b):
				bosses.append((b as Node2D).global_position)
		spots = EventPlan.keep_off(spots, bosses, data.boss_clear, view)
	if sweep:
		sweep.felled = 0
	angle = deg_to_rad(data.angle_deg + rng.randf_range(-data.angle_jitter_deg, data.angle_jitter_deg))
	if show_node:
		show_node.begin()
	if art:
		art.begin()
	if drop:
		drop.begin()
	if volley:
		volley.begin()
	if run:
		run.begin()
	_play(data.warn_sfx, 1.0)
	queue_redraw()
	rim.queue_redraw()


## 예고 끝: 모양 안의 적·영웅을 친다 (적 enemy_damage + 밀림, 영웅 hero_damage — 대시·무적이면 안 맞음 — + 밀림).
func strike() -> void:
	last_enemy_hits = 0
	last_hero_hit = false
	if spots.is_empty():
		return
	strikes += 1
	if art:
		art.strike()
	if drop:
		drop.strike()
	if volley:
		volley.strike()
	if run:
		run.strike()
	if sweep:
		last_enemy_hits = sweep.strike()
	elif data.hits_enemies():
		for e in host.enemies():
			var en := e as Enemy
			if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive():
				continue
			var c := _spot_of(en.global_position, en.body_radius * en.size_mult)
			if c == Vector2.INF:
				continue
			var k := SetPieceTrigger.share(data, en)  # 역사 장면: 우두머리 0, 지휘관 절반 (되풀이 사건은 1)
			if k <= 0.0:
				continue
			if data.enemy_damage > 0 or data.enemy_push != 0.0:  # 피해·밀림이 없는 사건(소용돌이·눈보라)은 맞음으로 안 센다
				last_enemy_hits += 1
				enemy_hits_total += 1
			if data.enemy_damage > 0:
				en.health.damage(maxi(roundi(data.enemy_damage * k), 1))
			if data.enemy_push != 0.0:
				en.apply_knockback(EventPlan.push_dir(data, c, angle, en.global_position) * data.enemy_push * k)
			if data.enemy_hold > 0.0 and en.attack:
				en.attack.hold(data.enemy_hold * k)
	var p := host.player
	if data.hits_hero() and p and is_instance_valid(p):
		var c := _spot_of(p.global_position, p.body_radius)
		if c != Vector2.INF and data.hero_damage > 0:
			last_hero_hit = p.apply_hit(data.hero_damage, &"event")
			hero_hits_total += 1 if last_hero_hit else 0
			if last_hero_hit and data.hero_push != 0.0:
				p.cc_guard.push(EventPlan.push_dir(data, c, angle, p.global_position) * data.hero_push, data.hero_push_time)
	host.note_event_strike(data.rest_after + data.linger_time)
	_linger = data.linger_time
	_flash = data.flash_time
	if volley == null:
		StageFlareFx.play(data.flare, spots, data.radius)
	for s in spots:
		if data.flare == null:
			Feedback.vfx_burst(data.strike_vfx, s, Vector2.UP, 1)
		if data.line_bursts > 0 and data.shape == BattleEventData.Shape.LINE:
			_line_bursts(s)
		if data.ground_burst > 0.0 and data.shape == BattleEventData.Shape.CIRCLE:
			GroundHitFx.burst(s, data.radius * data.ground_burst, true)
	_play(data.strike_sfx, data.strike_pitch)
	if Feedback.instance:
		Feedback.instance.add_trauma(data.shake, Vector2.UP)
	queue_redraw()


## p를 덮는 첫 자리 (없으면 INF).
func _spot_of(p: Vector2, r: float) -> Vector2:
	for s in spots:
		if EventPlan.covers(data, s, angle, p, r):
			return s
	return Vector2.INF


func _covers_any(p: Vector2, r: float) -> bool:
	return _spot_of(p, r) != Vector2.INF


func _play(kind: StringName, pitch: float) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play(kind, 0.05, pitch)


## 바닥 번짐: 예고 동안 차오르고, 친 순간 밝게 한 번.
func _draw() -> void:
	if data.art and (not data.art.after_only() or not clock.warning()):  # 그림이 있으면 그것만 (웅덩이는 예고 동안 번짐·테 그대로)
		return
	if spots.is_empty() or (not clock.warning() and _flash <= 0.0 and _linger <= 0.0):
		return
	var c := data.tell_color()
	var wm := InkUiStyle.default().wash_alpha_mult
	var a := lerpf(data.fill_alpha.x, data.fill_alpha.y, clock.warn_ratio()) if clock.warning() \
		else maxf(data.fill_alpha.y * _flash / maxf(data.flash_time, 0.001), data.fill_alpha.x * minf(_linger, 1.0))  # 남는 자리는 옅게, 끝 1초에 바랜다
	for i in spots.size():
		_shape_fill(self, spots[i], Color(c, a * wm), float(i))


## 테 (rim 층): 원은 붓 고리, 줄·영역은 붓 획 네 변. 예고가 끝에 가까울수록 고리가 안으로 조여든다.
func _draw_rim() -> void:
	if (data.art and not data.art.after_only()) or spots.is_empty() or not clock.warning() or data.rim_alpha <= 0.0:
		return
	var c := Color(data.rim_color(), data.rim_alpha)
	var t := clock.warn_ratio()
	for s in spots:
		match data.shape:
			BattleEventData.Shape.CIRCLE:
				InkPaint.ring(rim, s, data.radius, c)
				InkPaint.ring(rim, s, data.radius * (1.0 - 0.7 * t), Color(c, (0.35 + 0.4 * t) * data.rim_alpha / RIM_ALPHA_BASE))
			_:
				var half := _half_size()
				rim.draw_set_transform(s, angle if data.shape != BattleEventData.Shape.AREA else 0.0, Vector2.ONE)
				InkPaint.edge(rim, -half.x, half.x, -half.y, data.rim_width, c)
				InkPaint.edge(rim, -half.x, half.x, half.y, data.rim_width, c)
				InkPaint.edge(rim, -half.x * t, half.x * t, 0.0, data.rim_width * 0.6, Color(c, 0.5 * data.rim_alpha / RIM_ALPHA_BASE))
				rim.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _half_size() -> Vector2:
	if data.shape == BattleEventData.Shape.LINE:
		return Vector2(data.length * 0.5, data.half_width)
	return data.area_size * 0.5


func _shape_fill(ci: CanvasItem, s: Vector2, col: Color, seed: float) -> void:
	if data.shape == BattleEventData.Shape.CIRCLE:
		InkPaint.wash(ci, s, data.radius, col)
		return
	var half := _half_size()
	InkPaint.brush_fill(ci, Rect2(-half, half * 2.0), col, seed, 4, s, angle if data.shape != BattleEventData.Shape.AREA else 0.0)


## 줄 사건이 떨어진 순간: 줄을 따라 화면 안 자리 몇 곳에서 그 바닥이 튄다 (GroundHitFx, 크게). 자리는 줄 안에서 흩는다 (VfxRng).
func _line_bursts(center: Vector2) -> void:
	var dir := Vector2.from_angle(angle)
	var view := host.view_rect().grow(40.0)
	var a := -data.length * 0.5
	var seen: Array[Vector2] = []  # 화면 안 자리 (줄이 화면보다 길다)
	for i in 24:
		var at := center + dir * lerpf(a, -a, (i + VfxRng.f()) / 24.0) + dir.orthogonal() * data.half_width * VfxRng.range_f(-0.6, 0.6)
		if view.has_point(at):
			seen.append(at)
	var n := mini(data.line_bursts, seen.size())
	for k in n:  # 화면 안 구간에 고르게
		GroundHitFx.burst(seen[int((k + 0.5) * seen.size() / n)], data.half_width, true)
