class_name AllyLookPaint
extends RefCounted
## 아군 사건 모습 시험 (12-16 안 가·나·다·라)의 AllyShow 몫: 칠함·마름 시계, 기병 걸음·먼지, 신기전 불꼬리 연기 길, 떨어진 자리 입자·충격.
## AllyShow가 look이 켜졌을 때만 만든다. 판정·피해·박자와 무관 — AllyShow의 시간 u·자리를 읽기만 한다.
## 배 몫(물결 띠·노 젓기)은 AllyShipPainter가 이 노드의 도구를 부른다.

var show: AllyShow
var look: AllyLookData
var _was_u: float = INF
## 기병 줄마다 이어 뿜는 발굽 먼지 (GPUParticles2D).
var _dust: Array[GPUParticles2D] = []


func _init(owner_show: AllyShow) -> void:
	show = owner_show
	look = show.data.look
	var region := show.data.shot_region if show.data.kind == AllyShowData.Kind.ROCKETS else show.data.body_region
	AllyLook.attach(show, look, show.data.atlas, region)
	if show._hull:
		AllyLook.attach(show._hull, look, show.data.atlas, region)


## 판 시작: 입자 재질을 한 번 미리 그린다 (첫 예고에서 셰이더를 만들며 멈칫하지 않게) — 화면 밖 한 알.
func warm() -> void:
	var p := AllyLook.burst(show, look, Vector2(-1e5, -1e5), Vector2.RIGHT, 0.0)
	if p:
		p.modulate.a = 0.0


## 물리 틱마다 (u를 정한 뒤): 칠함·마름 값, 친 순간 입자, 기병 먼지 따라가기.
func tick() -> void:
	var d := show.data
	var u := show.u
	var rv := 1.0
	var er := 0.0
	if show.active():
		match d.kind:
			AllyShowData.Kind.SHIPS:
				var warn := show.ev.data.warn_time
				rv = AllyLook.reveal_of(u + warn, look)
				if d.exit_time > 0.0:
					er = AllyLook.dry_of(d.exit_start + d.exit_time - u, look)
			AllyShowData.Kind.RIDERS:
				var half := show._half_run()
				rv = AllyLook.reveal_of(u + d.sweep_time * 0.5, look)
				er = AllyLook.dry_of(d.sweep_time * 0.5 + AllyShowPlan.sweep_tail(d, half) - u, look)
			AllyShowData.Kind.ROCKETS:
				er = clampf(u / maxf(d.stuck_time, 0.01), 0.0, 1.0) if u >= 0.0 else 0.0
	for n: CanvasItem in [show, show._hull]:
		if n:
			AllyLook.set_reveal(n, rv, er)
	if show.active() and _was_u < 0.0 and u >= 0.0:
		_on_strike()
	_was_u = u if show.active() else INF
	if d.kind == AllyShowData.Kind.RIDERS:
		_track_dust()


## 친 순간: 떨어진 자리마다 입자 한 번 (배 = 물보라, 신기전 = 흙연기). 기병은 달리는 동안 먼지라 없음.
func _on_strike() -> void:
	if show.data.kind == AllyShowData.Kind.RIDERS:
		return
	for s in show._spots:
		AllyLook.burst(show, look, s, Vector2.UP)


## 떨어진 자리 붓 고리 (친 뒤 ring_life 동안, _draw에서).
func draw_rings() -> void:
	if show.data.kind == AllyShowData.Kind.RIDERS or show.u < 0.0:
		return
	for s in show._spots:
		show.stamps += AllyLook.ring(show, look, s, show.u)


## 기병 무리 k번째의 그림: 흔들 목마 걸음 (앞뒤 기울기 + 네 발 박자 위아래) + 다리 띠 휘기. 그림자는 몸 따라.
func rider_body(p: Vector2, rot: float, size: Vector2, flip: bool, k: int) -> void:
	var d := show.data
	var ph := (show.u + k * d.bob_phase) * TAU * look.band_hz
	var pitch := deg_to_rad(look.rock_deg) * sin(ph)
	var at := p + Vector2.UP * absf(sin(ph * 0.5 + 0.6)) * look.rock_bob
	show._shadow(p + Vector2(0, size.y * d.shadow_drop), size.x, 1.0)
	var amp := look.band_shear * size.y * (look.band.y - look.band.x)
	var sway := func(x: float, depth: float) -> float:
		return amp * pow(depth, 1.3) * sin(ph + x * 9.0)  # 말마다 앞발·뒷발이 엇갈리게 (가로 자리로 박자 어긋남)
	show.stamps += AllyLook.warp_stamp(show._cv, d.atlas, d.body_region, at, rot + (-pitch if flip else pitch), size, d.body_color,
		flip, look.band, sway)


## 기병이 지나간 길을 따라 흙 띠 (지난 trail_time초): 무리 머리 자리를 시간에 거슬러 짚는다.
func rider_trail(c: Vector2, along: Vector2, across: Vector2, half_run: float) -> void:
	var d := show.data
	var pts := PackedVector2Array()
	var al := PackedFloat32Array()
	var size := show._body_size()
	for i in look.trail_steps + 1:
		var t := show.u - look.trail_time * float(i) / look.trail_steps
		if t < -d.sweep_time * 0.5:
			break
		var head := AllyShowPlan.sweep_offset(t, half_run, d.sweep_time) - size.x * 0.2
		pts.append(c + along * head + across * 0.0 + Vector2(0, size.y * look.trail_anchor.y))
		al.append(1.0)
	show.stamps += AllyLook.ribbon(show._cv, d.atlas, d.trail_region, pts, look.trail_width, look.trail_color,
		look.trail_end if look.trail_end.a > 0.0 else look.trail_color, al)


## 기병 줄마다 발굽 먼지 뿜개를 무리 머리 발치로 옮긴다 (달리는 동안만 뿜는다).
func _track_dust() -> void:
	var d := show.data
	var n := show._spots.size() if show.active() else 0
	while _dust.size() < n:
		var p := AllyLook.emitter(look, look.part_amount)
		p.lifetime = look.part_life
		show.add_child(p)
		_dust.append(p)
	var half := show._half_run()
	for i in _dust.size():
		var p := _dust[i]
		var on := i < n and AllyShowPlan.sweeping(show.u, d.sweep_time, AllyShowPlan.sweep_tail(d, half))
		if on:
			var dir := show._dirs[i] if i < show._dirs.size() else 1.0
			var along := Vector2.from_angle(show._angle) * dir
			var size := show._body_size()
			p.position = show._spots[i] + along * (AllyShowPlan.sweep_offset(show.u, half, d.sweep_time) - size.x * 0.25) \
				+ Vector2(0, size.y * look.trail_anchor.y)
			p.rotation = (-along).angle()
		if p.emitting != on:
			p.emitting = on


## 신기전 화살 하나의 연기 길: 떠난 자리부터 지금 촉까지 포물선 위를 따라, 지난 지 trail_time초면 바랜다 (꽂힌 뒤에도 남아 흩어짐).
## 앞(촉 쪽)은 작은 불빛, 뒤는 먹 연기.
func rocket_trail(from: Vector2, to: Vector2, launch: float, flight: float) -> void:
	var d := show.data
	var u := show.u
	if u < launch:
		return
	var p_now := clampf((u - launch) / maxf(flight, 0.01), 0.0, 1.0)
	var pts := PackedVector2Array()
	var al := PackedFloat32Array()
	for i in look.trail_steps + 1:
		var p := p_now * (1.0 - float(i) / look.trail_steps)
		var age := u - (launch + p * flight)  # 이 점을 촉이 지난 뒤 흐른 초
		var at := AllyShowPlan.arc_point(from, to, p, d.arc_height)
		var side := AllyShowPlan.arc_dir(from, to, p, d.arc_height).orthogonal()
		pts.append(at + side * sin(age * 9.0 + float(i) * 0.8 + launch * 13.0) * look.curl * clampf(age / maxf(look.trail_time, 0.01), 0.0, 1.0))
		al.append(clampf(1.0 - age / maxf(look.trail_time, 0.01), 0.0, 1.0))
	show.stamps += AllyLook.ribbon(show, d.atlas, d.trail_region, pts, look.trail_width, look.trail_color, look.trail_end, al)
