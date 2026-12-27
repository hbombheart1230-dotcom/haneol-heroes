class_name SetPieceMoment
extends Node2D
## 역사 장면의 '순간' 겹 (SetPieceMomentData, 12-16 "좀 크게크게"): AllyShow의 시간 u를 따라
## 쌓임(가장자리 먹 어둠) → 정점(화면 폭 먹 물결 + 붓 고리 + 흔들림·큰 북) → 뒤끝(바닥 먹 자국)을 그린다.
## 판정·피해·박자는 건드리지 않는다. 가장자리 어둠·물결은 아군 모습 바로 아래 z (적 예고 테 아래), 먹 자국은 바닥 z 0 (몸 아래).

var show: AllyShow
var m: SetPieceMomentData
var _ground: Node2D
var _center := Vector2.ZERO
var _splats: Array[Vector4] = []  # (x, y, 돌림, 크기)
var _peaked := false
var _rng := RandomNumberGenerator.new()
var _light: Node2D
var _spots := PackedVector2Array()


func _init(owner_show: AllyShow, data: SetPieceMomentData) -> void:
	show = owner_show
	m = data
	name = "Moment"
	_rng.seed = 4_201
	z_as_relative = false
	z_index = owner_show.z_index - 1
	_ground = Node2D.new()
	_ground.name = "Ground"
	_ground.z_as_relative = false
	_ground.z_index = 0
	_ground.draw.connect(_draw_ground)
	add_child(_ground)
	if m.light_art:  # 정점 빛 (더하기 섞기)
		_light = Node2D.new()
		_light.name = "Light"
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_light.material = mat
		_light.draw.connect(_draw_light)
		add_child(_light)


## 예고 시작 (AllyShow.begin 뒤): 장면 가운데·먹 자국 자리를 정한다.
func begin(real_spots: PackedVector2Array) -> void:
	_peaked = false
	_spots = real_spots
	_center = Vector2.ZERO
	for s in real_spots:
		_center += s
	_center /= maxf(real_spots.size(), 1.0)
	var view := show._view
	var r := show.ev.data.radius if show.ev.data.shape == BattleEventData.Shape.CIRCLE else show.ev.data.half_width
	_splats.clear()
	for k in m.splat_count:
		var p: Vector2
		if k % 2 == 0 and not real_spots.is_empty():  # 장면 자리 둘레
			p = real_spots[(k / 2) % real_spots.size()] + Vector2.from_angle(_rng.randf() * TAU) * _rng.randf_range(0.3, 1.6) * maxf(r, 60.0)
		else:  # 물결 줄을 따라 화면 폭 전체
			p = Vector2(_rng.randf_range(view.position.x, view.end.x), _center.y + _rng.randf_range(-0.5, 0.5) * m.wave_height)
		_splats.append(Vector4(p.x, p.y, _rng.randf() * TAU, _rng.randf_range(m.splat_size.x, m.splat_size.y)))


func _physics_process(delta: float) -> void:
	if show == null:
		return
	self_modulate.a = move_toward(self_modulate.a, 0.0 if show.reds_big() else 1.0, delta / 0.1)  # 우두머리 필살 예고 위에서는 걷힌다
	if _light:
		_light.self_modulate.a = self_modulate.a
	if show.active() and show.u >= 0.0 and not _peaked:
		_peaked = true
		if m.peak_sfx != &"" and Feedback.instance:
			Feedback.instance.play(m.peak_sfx, 0.0, m.peak_pitch)
		if Feedback.instance and m.peak_shake > 0.0:
			Feedback.instance.add_trauma(m.peak_shake, Vector2.UP)
	queue_redraw()
	_ground.queue_redraw()
	if _light:
		_light.queue_redraw()


## 가장자리 어둠의 세기 (0~vignette_peak): 예고 동안 차오르고, 정점에 한 번 더, 친 뒤 바랜다.
static func vignette_level(u: float, warn: float, d: SetPieceMomentData) -> float:
	if u == INF:
		return 0.0
	if u < 0.0:
		return smoothstep(-warn, -warn * 0.3, u)
	var peak := lerpf(d.vignette_peak, 1.0, clampf(u / 0.3, 0.0, 1.0))
	return peak * (1.0 - clampf(u / maxf(d.vignette_fade, 0.01), 0.0, 1.0))


func _draw() -> void:
	if not show.active():
		return
	var view := show.ev.host.view_rect() if show.ev.host else show._view
	var a := vignette_level(show.u, show.ev.data.warn_time, m)
	if a > 0.0:
		_vignette(view, a)
	var u := show.u
	for row in m.wave_rows:  # 정점 물결 (0줄이면 물결 없음 — 장면이 제 물결을 그릴 때): 가운데에서 좌우로 화면 끝 너머까지 번지며 바랜다 (줄마다 조금 늦게)
		var off := float(row - (maxi(m.wave_rows, 1) - 1) * 0.5)
		var t := (u - absf(off) * 0.08) / m.wave_time
		if t < 0.0 or t > 1.0:
			continue
		var reach := view.size.x * 1.15 * (1.0 - pow(1.0 - t, 3.0))
		var col := Color(m.wave_color, m.wave_color.a * (1.0 - t * t) * (1.0 - 0.25 * absf(off)))
		var h := m.wave_height * (1.0 + 0.4 * t)
		var at := _center + Vector2(0.0, off * m.wave_height * 0.85)
		for side in [-1.0, 1.0]:
			_band(at + Vector2(side * reach * 0.5, 0.0), Vector2(reach, h), col, side < 0.0)
		show.stamps += 2
	if m.ring_tex and u >= 0.0 and u <= m.ring_time:
		var t := u / m.ring_time
		var rad := view.size.x * m.ring_reach * (1.0 - pow(1.0 - t, 2.0))
		draw_texture_rect(m.ring_tex, Rect2(_center - Vector2.ONE * rad, Vector2.ONE * rad * 2.0), false,
			Color(m.ring_color, m.ring_color.a * (1.0 - t)))
		show.stamps += 1


func _band(at: Vector2, size: Vector2, col: Color, flip: bool) -> void:
	draw_set_transform(at, 0.0, Vector2(-1.0 if flip else 1.0, 1.0))
	if m.wave_tex:
		draw_texture_rect(m.wave_tex, Rect2(-size * 0.5, size), false, col)
	else:
		draw_texture_rect_region(show.data.atlas, Rect2(-size * 0.5, size), show.data.trail_region, col)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 화면 네 가장자리에서 안쪽으로 옅어지는 먹 (꼭짓점 색 그라데이션, 한 번에 그림).
func _vignette(view: Rect2, a: float) -> void:
	var w := minf(view.size.x, view.size.y) * m.vignette_width
	var o := view.grow(4.0)
	var i := o.grow(-w)
	var dark := Color(m.vignette_color, clampf(m.vignette_color.a * a, 0.0, 1.0))
	var clear := Color(m.vignette_color, 0.0)
	var outer := [o.position, Vector2(o.end.x, o.position.y), o.end, Vector2(o.position.x, o.end.y)]
	var inner := [i.position, Vector2(i.end.x, i.position.y), i.end, Vector2(i.position.x, i.end.y)]
	for k in 4:
		var n := (k + 1) % 4
		draw_polygon(PackedVector2Array([outer[k], outer[n], inner[n], inner[k]]), PackedColorArray([dark, dark, clear, clear]))
	show.stamps += 4


## 뒤끝: 바닥에 남는 먹 자국 (몸 아래 z 0) — 정점부터 차례로 찍히고, 남았다가 바랜다.
func _draw_ground() -> void:
	if not show.active() or (m.splat_tex == null and m.splat_arts.is_empty()) or show.u < 0.0:
		return
	var n := _splats.size()
	for k in n:
		var born := m.splat_spread_time * float(k) / maxf(n, 1)
		var age := show.u - born
		if age < 0.0 or age > m.splat_life:
			continue
		var grow := clampf(age / 0.12, 0.0, 1.0)
		var fade := 1.0 - smoothstep(m.splat_life * 0.55, m.splat_life, age)
		var s := _splats[k]
		var sz := Vector2(s.w, s.w * m.splat_squash) * (0.6 + 0.4 * grow)
		var tex := m.splat_arts[k % m.splat_arts.size()] if not m.splat_arts.is_empty() else m.splat_tex
		var rise := m.splat_rise * age / maxf(m.splat_life, 0.01)
		_ground.draw_set_transform(Vector2(s.x, s.y - rise), s.z, Vector2.ONE)
		_ground.draw_texture_rect(tex, Rect2(-sz * 0.5, sz), false, Color(m.splat_color, m.splat_color.a * fade * grow))
		show.stamps += 1
	_ground.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## 정점 빛: 친 순간부터 light_time 동안 크게 번졌다 바랜다 (장면 가운데 또는 자리마다).
func _draw_light() -> void:
	var u := show.u
	if not show.active() or u < 0.0 or u > m.light_time:
		return
	var t := u / m.light_time
	var a := (1.0 - t) * (1.0 - t)
	var sz := m.light_size * (0.7 + 0.5 * (1.0 - pow(1.0 - t, 2.0)))
	var col := Color(m.light_color, m.light_color.a * a)
	var at_list: PackedVector2Array = _spots if m.light_on_spots and not _spots.is_empty() else PackedVector2Array([_center])
	for p in at_list:
		var at := p + m.light_offset
		_light.draw_texture_rect(m.light_art, Rect2(at - sz * 0.5, sz), false, col)
		if m.light_core_art:
			var cs := sz * 0.45 * (1.0 - 0.4 * t)
			_light.draw_texture_rect(m.light_core_art, Rect2(at - cs * 0.5, cs), false, Color(1, 1, 1, a))
		show.stamps += 2
