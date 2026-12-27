class_name LaneStrike
extends Node2D
## 가로줄 공격 (한산 포격선): 예고 동안 줄이 붉게 차오르며 북이 울리고, 끝에 줄 위 모두를 친다 (적 enemy_damage,
## 영웅 hero_damage — 대시·피격 무적이면 영웅은 안 맞는다). 수치·그림·소리는 LaneStrikeData, 계산은 LanePlan.
## 세로 화면에서 가로줄은 위아래로 조금만 비키면 피할 수 있다. 줄이 화면 밖으로 나가면 화면 끝에 화살표.

var data: LaneStrikeData
var host: StageHazards
var clock: HazardClock
## 지금(또는 마지막) 줄 번호 (data.rows), -1 = 아직 없음.
var row: int = -1
## 마지막 포격에서 맞은 적 수, 영웅이 맞았는지 (시험·도구).
var last_enemy_hits: int = 0
var last_hero_hit: bool = false
var strikes: int = 0

var _beats := PackedFloat32Array()
var _beat_i: int = 0
var _beat_flash: float = 0.0
var _flash: float = 0.0
var _wave: LaneCurrentFx  # 예고 끝에 먼저 달려오는 물마루 (33)
## 예고 테두리(위아래 붓 획·화면 밖 화살표)만 기술 효과 위 층에 (색 규칙 B, #164: TelegraphRim과 같은 절대 z). 번짐은 바닥에.
var rim := Node2D.new()


func _init(d: LaneStrikeData) -> void:
	data = d
	clock = HazardClock.new(d)
	_beats = LanePlan.beat_times(d.warn_time, d.beats)
	rim.name = "LaneRim"
	rim.z_as_relative = false
	rim.z_index = Enemy.ai_data().telegraph_rim_z
	rim.draw.connect(_draw_rim)
	add_child(rim)
	add_to_group(StepGuard.GROUP)


## 연타 전진이 예고 중인 줄 안으로 들어가지 않게 (StepGuard).
func step_danger_at(p: Vector2, r: float) -> bool:
	return clock.warning() and row >= 0 and row < data.rows.size() and LanePlan.in_lane(data.rows[row], data.half_width, p, r)


func _physics_process(delta: float) -> void:
	if host == null or data.rows.is_empty():
		return
	match clock.step(delta, host.running() and host.event_free(self), host.boss()):  # 전장 사건과 한 번에 하나만 예고 (StageHazards.event_free)
		HazardClock.Event.WARN:
			_begin_warn()
		HazardClock.Event.STRIKE:
			strike()
	if clock.warning():
		while _beat_i < _beats.size() and clock.warn_elapsed() >= _beats[_beat_i]:
			_beat_i += 1
			_beat_flash = 1.0
			_play(data.beat_sfx, 1.0 + 0.06 * (_beat_i - 1))
	if data.current and row >= 0:
		_run_wave()
	_beat_flash = maxf(_beat_flash - delta * 5.0, 0.0)
	_flash = maxf(_flash - delta, 0.0)
	if clock.warning() or _flash > 0.0 or _beat_flash > 0.0:
		queue_redraw()
		rim.queue_redraw()


func _begin_warn() -> void:
	var pts := PackedVector2Array()
	for e in host.enemies():
		if e is Node2D and is_instance_valid(e):
			pts.append((e as Node2D).global_position)
	var hero := host.player.global_position if host.player else Vector2.ZERO
	row = LanePlan.pick_row(data.rows, host.view_rect(), data.view_margin, hero, pts, data.half_width,
		row if data.avoid_repeat else -1)
	_beat_i = 0
	queue_redraw()
	rim.queue_redraw()


## 지금 줄에 포격 (예고 끝). 시험이 바로 부를 수도 있다.
func strike() -> void:
	last_enemy_hits = 0
	last_hero_hit = false
	if row < 0:
		return
	var r := data.rows[row]
	strikes += 1
	for e in host.enemies():
		var en := e as Enemy
		if en == null or not is_instance_valid(en) or en.health == null or not en.health.is_alive():
			continue
		if LanePlan.in_lane(r, data.half_width, en.global_position, en.body_radius * en.size_mult):
			last_enemy_hits += 1
			en.health.damage(data.enemy_damage)
			en.apply_knockback(LanePlan.push_dir(r.x, en.global_position) * data.enemy_push)
	var p := host.player
	if p and is_instance_valid(p) and LanePlan.in_lane(r, data.half_width, p.global_position, p.body_radius):
		last_hero_hit = p.apply_hit(data.hero_damage, &"lane")
	_flash = data.flash_time
	_strike_fx(r)
	queue_redraw()


func _strike_fx(r: Vector3) -> void:
	var a := Vector2(r.y, r.x)
	var b := Vector2(r.z, r.x)
	_play(data.strike_sfx, data.strike_pitch)
	_play(data.strike_layer_sfx, 1.0)
	if Feedback.instance:
		Feedback.instance.add_trauma(data.shake, Vector2.UP)
	if data.current:
		if not is_instance_valid(_wave):
			_wave = LaneCurrentFx.play(self, data.current, r, data.half_width, host.view_rect())
		if _wave:
			_wave.release()
		_wave = null
		return
	Feedback.vfx_burst(data.muzzle_vfx, a, Vector2.RIGHT, 1)
	Feedback.vfx_burst(data.muzzle_vfx, b, Vector2.LEFT, 1)
	_sweep(r)
	if (data.splinter_vfx or data.flare) and data.hit_spacing > 0.0:
		var view := host.view_rect().grow(60.0)
		var x := a.x + data.hit_spacing * 0.5
		var fires := PackedVector2Array()
		while x < b.x:
			var at := Vector2(x, r.x)
			if view.has_point(at):
				if data.flare:
					fires.append(at)
				else:
					Feedback.vfx_burst(data.splinter_vfx, at, Vector2.UP)
				if data.ground_burst > 0.0:
					GroundHitFx.burst(at + Vector2(0.0, VfxRng.range_f(-0.4, 0.4) * data.half_width), data.ground_burst, true)
			x += data.hit_spacing
		StageFlareFx.play(data.flare, fires, data.half_width * data.flare_k)


## 물마루가 예고 끝 LaneCurrentFx.RUN초 동안 화면을 가로질러 와 치는 순간 줄이 다 찬다. 예고가 접히면 걷는다. 판정·때는 그대로.
func _run_wave() -> void:
	if not clock.warning():
		if is_instance_valid(_wave):
			_wave.queue_free()
		_wave = null
	elif clock.warn <= LaneCurrentFx.RUN:
		if not is_instance_valid(_wave):
			_wave = LaneCurrentFx.play(self, data.current, data.rows[row], data.half_width, host.view_rect())
		if _wave:
			_wave.come(clock.warn)


func _play(kind: StringName, pitch: float) -> void:
	if kind != &"" and Feedback.instance:
		Feedback.instance.play(kind, 0.05, pitch)


func _draw() -> void:
	if row < 0 or (not clock.warning() and _flash <= 0.0):
		return
	var r := data.rows[row]
	var hw := data.half_width
	var rect := Rect2(r.y, r.x - hw, r.z - r.y, hw * 2.0)
	if clock.warning():
		var t := clock.warn_ratio()
		var c := _warn_color()
		var wm := InkUiStyle.default().wash_alpha_mult  # 범위(rect)는 그대로, 안쪽은 붓 획을 겹쳐 칠함 (늘인 네모 그림이 기본 도형으로 보여, 12-07)
		InkPaint.brush_fill(self, rect, Color(c, lerpf(data.fill_alpha.x, data.fill_alpha.y, t) * wm * (1.0 + 0.5 * _beat_flash)), row)  # 박자마다 번짐이 짙어진다
		var half := rect.size.x * 0.5 * t  # 양 끝 대포에서 가운데로 차오른다
		var st := TelegraphStyleData.default()  # (바) 차오르는 채움은 먹 번짐
		var fill := Color(st.fill_color(), st.ink_alpha.y) if st.look != TelegraphStyleData.NOW else Color(c, (data.fill_alpha.y + 0.1) * wm)
		InkPaint.brush_fill(self, Rect2(rect.position, Vector2(half, rect.size.y)), fill, row + 3.0)
		InkPaint.brush_fill(self, Rect2(Vector2(rect.end.x - half, rect.position.y), Vector2(half, rect.size.y)), fill, row + 5.0)
	if _flash > 0.0 and data.current == null:
		var k := _flash / maxf(data.flash_time, 0.001)
		InkPaint.brush_fill(self, rect.grow_individual(12, 8 - hw * (1.0 - k), 12, 8 - hw * (1.0 - k)), Color(data.flash_color, data.flash_color.a * k), row + 7.0)  # 번쩍: 붓 획 판


## 예고 테두리 (rim 층): 위아래 경계 붓 획과 화면 밖 화살표. 번짐·섬광은 _draw (바닥).
func _draw_rim() -> void:
	if row < 0 or not clock.warning():
		return
	var r := data.rows[row]
	var hw := data.half_width
	var c := _warn_color()
	var w := data.edge_width * (1.0 + 0.8 * _beat_flash)
	var edge := Color(c, 0.75 + 0.25 * _beat_flash)
	InkPaint.edge(rim, r.y, r.z, r.x - hw, w * 2.4, edge)  # 위아래 경계: 거친 붓 획
	InkPaint.edge(rim, r.y, r.z, r.x + hw, w * 2.4, edge)
	_draw_offscreen(r.x, c)
	_draw_lobs(r)


## 물살이 줄을 쓸고 감: 띠 안 높이마다 긴 붓 획이 한쪽으로 흘러간다 (판 번쩍 대신 움직임, 12-24 troops-29).
func _sweep(r: Vector3) -> void:
	var l := PaintFlashLayer.shared() if data.sweep_streaks > 0 else null
	var art := TroopHitData.get_default().stroke_art if l else null
	if art == null:
		return
	var view := host.view_rect()
	var x0 := maxf(r.y, view.position.x)
	var x1 := minf(r.z, view.end.x)
	for i in data.sweep_streaks:
		var y := r.x + data.half_width * lerpf(-0.8, 0.8, (i + 0.5) / data.sweep_streaks)
		var span := data.sweep_len * VfxRng.range_f(0.6, 1.0)
		var at := Vector2(lerpf(x0, x1, VfxRng.f()) - span * 0.3, y)
		l.put(PaintFlashLayer.Layer.TOP, art, at, Vector2(data.sweep_speed * VfxRng.range_f(0.7, 1.1), 0.0),
			Vector2(span, span * 0.06), 0.0, 0.4, data.sweep_time * VfxRng.range_f(0.7, 1.0), data.sweep_color)


## 포탄: 양 끝 대포에서 번갈아 줄 위 고른 자리로 (CannonLob, 붓 그림 셋 ShotInk = 그리기 호출 많아야 셋).
func _draw_lobs(r: Vector3) -> void:
	var t := CannonLob.progress(clock.warn, data.lob)
	if t < 0.0:
		return
	var b := ShotInk.new()
	var n := maxi(data.lob_count, 1)
	var view := host.view_rect() if host else Rect2(r.y, r.x, r.z - r.y, 1.0)
	var x0 := clampf(r.y, view.position.x - 40.0, view.end.x)  # 줄이 화면보다 넓으면 화면 가장자리에서 날아와 보이는 자리에 떨어진다
	var x1 := clampf(r.z, view.position.x, view.end.x + 40.0)
	for i in n:
		var from := Vector2(x0 if i % 2 == 0 else x1, r.x - data.lob.muzzle_up)
		var to := Vector2(lerpf(x0, x1, (i + 0.5) / n), r.x)
		var u := minf(t * (1.0 + 0.08 * i) - 0.08 * i, 1.0)  # 조금씩 엇갈려 나감, 모두 발동에 닿음
		if u > 0.0:
			CannonLob.paint(b, from, to, u, data.lob)
	b.flush(rim)


## 예고 인주색: (가)는 이 장치 색 그대로, (바)는 탁한 인주 (TelegraphStyleData, 근접 예고와 한 식구).
func _warn_color() -> Color:
	var st := TelegraphStyleData.default()
	return data.warn_color if st.look == TelegraphStyleData.NOW else st.seal_dull


## 줄이 화면 위·아래 밖이면 그쪽 화면 끝에 화살표 (영웅 x에).
func _draw_offscreen(y: float, c: Color) -> void:
	var view := host.view_rect()
	if y + data.half_width >= view.position.y and y - data.half_width <= view.end.y:
		return
	var up := y < view.position.y
	var x := clampf(host.player.global_position.x if host.player else view.get_center().x, view.position.x + 40, view.end.x - 40)
	var tip := Vector2(x, view.position.y + 24.0 if up else view.end.y - 24.0)
	var back := tip + (Vector2.DOWN if up else Vector2.UP) * 34.0
	var col := Color(c, 0.75 + 0.25 * _beat_flash)  # 화면 밖 화살표: 붓 획 두 개
	for side in [-30.0, 30.0]:
		InkPaint.along(rim, InkPaint.EDGE, tip, back + Vector2(side, 0), 15.0, col)  # 끝점에서 날개로 (획 시작이 짙다)
