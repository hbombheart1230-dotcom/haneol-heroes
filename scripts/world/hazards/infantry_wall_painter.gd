extends SetPiecePainter
## 신라 고구려 보병 벽 (33, InfantryWallSceneData): 화면 폭 가득 선 보병이 판정 획(strokes[0])의 머리를 따라 아래 → 위로 북 세 번에 세 걸음씩 오른다.
## 군사 한 명씩: 걷는 칸·걸음 빠르기·크기·자리가 달라 (SetPieceCrowd, 한 장 시트, 그리기 한 번). 걸음마다 딱 서서 기다렸다 확 나아가고, 북(도착)에 앞줄 창이 내질러진다.
## 군사마다 긴 창(먹 획 + 쇠 창끝, 앞 두 줄은 비스듬히 겨눔), 깃대 든 두세 명의 깃발, 북마다 먼지와 먹 획 몇 개. 영웅 둘레는 비우고 지나간다.

var d: InfantryWallSceneData
var _crowd: SetPieceCrowd
var _slots := PackedVector2Array()  ## 군사마다 줄 안 자리 (x = 화면 폭 몫, y = 앞줄 뒤 화면 높이 몫)
var _row := PackedInt32Array()  ## 군사마다 줄 번호 (0 = 맨 앞)
var _order: Array[int] = []  ## 위쪽 군사부터 (아래가 앞에 겹침)
var _spears := SetPieceBatch.new()
var _cloth := SetPieceBatch.new()
var _dust := SetPieceBatch.new()
var _splat := SetPieceBatch.new()
var _beat := 0


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as InfantryWallSceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_make_slots()


func begin() -> void:
	super()
	_beat = 0


func _make_slots() -> void:
	_slots.clear()
	_row.clear()
	var span := 1.0 + d.margin * 2.0
	for r in d.rows:
		for c in d.cols:
			var x := -d.margin + (c + 0.5 + (d.stagger * (r % 2) - d.stagger * 0.5)) / d.cols * span
			_slots.append(Vector2(x, r * d.row_gap))
			_row.append(r)
	_order.clear()
	for i in mini(_slots.size(), d.crowd.count):
		_order.append(i)
	_order.sort_custom(func(a: int, b: int) -> bool: return _slots[a].y < _slots[b].y)


## 걸음 곡선 (InfantryWallPlan).
func stepped(p: float) -> float:
	return InfantryWallPlan.stepped(d, p)


## 북이 치는 때 u (k = 1..steps): 머리가 k/steps 만큼 간 때 = 그 걸음이 막 닿은 때.
func beat_u(k: int) -> float:
	var s := sweep().strokes[0]
	return lerpf(s.from_u, s.to_u, float(k) / d.steps)


func foot(i: int, u: float, v: Rect2) -> Vector2:
	var s := sweep().strokes[0]
	var a := s.at(0.0, v.size)
	var b := s.at(1.0, v.size)
	var head := a + (b - a) * stepped((u - s.from_u) / maxf(s.to_u - s.from_u, 0.001))
	var slot := _slots[i]
	var at := v.position + Vector2(slot.x * v.size.x + _crowd.shift[i].x, head.y + slot.y * v.size.y + _crowd.shift[i].y + (_crowd.speed[i] - 1.0) * 60.0)
	return _around_hero(at, i)


## 영웅 둘레(타원 hero_clear)는 비우고: 안에 든 군사는 옆으로 비켜 지나간다.
func _around_hero(at: Vector2, i: int) -> Vector2:
	var hero := _hero()
	var dx := at.x - hero.x
	var dist := Vector2(dx * 0.8, (at.y - hero.y) * 0.9).length()
	var inside := dist < d.hero_clear
	var side := dodge_side(i, 1.0 if (dx > 0.0 or (absf(dx) < 1.0 and i % 2 == 0)) else -1.0, inside)
	at.x += dodge_ease(i, Vector2(side * (d.hero_clear - dist) * 1.3 if inside else 0.0, 0.0)).x
	return at


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center()


func paint(_part: int) -> void:
	var u: float = show.u
	var v := view()
	var t := u + warn()
	while _beat < d.steps and u >= beat_u(_beat + 1):  # 북마다 한 번 흔들림
		_beat += 1
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake, Vector2.UP)
	var s := sweep().strokes[0]
	_paint_dust(u, v, s)
	_crowd.open()
	_spears.open()
	_cloth.open()
	for i in _order:
		var at := foot(i, u, v)
		if at.y < v.position.y - 300.0 or at.y > v.end.y + 300.0:
			continue
		var sc: float = _crowd.scale[i]
		var bounce := Vector2(0.0, -d.hop * absf(sin(t * _crowd.d.fps * _crowd.pace[i] * 0.5 + i)))
		if d.shadow:
			show._cv.draw_texture_rect(d.shadow, Rect2(at - d.shadow_size * sc * 0.5 + Vector2(0, 4), d.shadow_size * sc), false, d.shadow_color)
		var cs: Vector2 = _crowd.d.size * sc
		_crowd.quad(_cell(i, u), Transform2D(0.0, at + bounce), Rect2(-_crowd.d.foot * cs, cs), Color.WHITE)
		_spear(at + bounce, sc, i, u)
		if d.banner_soldiers.has(i):
			_banner(at + bounce, sc, t, i)
	_crowd.flush(show._cv)
	_spears.flush(show._cv, d.spear_tex)
	_cloth.flush(show._cv, d.cloth_tex)
	_paint_splats(u, v, s)


## 이 군사의 지금 칸: 간 거리(걸음 곡선)를 따라 제 빠르기·시작 칸으로 걷는다 → 서면 발도 선다.
func _cell(i: int, u: float) -> int:
	var s := sweep().strokes[0]
	var p := stepped((u - s.from_u) / maxf(s.to_u - s.from_u, 0.001))
	return _crowd.d.first_cell + posmod(floori(_crowd.phase[i] + p * d.cycles * _crowd.d.frames * _crowd.pace[i]), _crowd.d.frames)


## 북 뒤 jab_time 동안 앞줄 창이 내질러지는 정도 (0~1~0).
func _jab(u: float) -> float:
	for k in range(1, d.steps + 1):
		var since := u - beat_u(k)
		if since >= 0.0 and since < d.jab_time:
			return sin(since / d.jab_time * PI)
	return 0.0


## 군사마다 긴 창: 쥔 손에서 위로 — 앞 줄은 비스듬히 겨누고 북에 내지르며, 뒷 줄은 세운다. 창끝은 밝은 쇠빛.
func _spear(at: Vector2, sc: float, i: int, u: float) -> void:
	if d.spear_tex == null:
		return
	var front := _row[i] < d.front_rows
	var ang := deg_to_rad(d.lean_deg * (0.7 + 0.6 * fposmod(i * 0.618, 1.0))) if front else deg_to_rad(-3.0 + 6.0 * fposmod(i * 0.37, 1.0))
	var dir := Vector2.UP.rotated(ang)
	var base := at + d.hand * sc
	var jab := _jab(u) * d.jab_len * sc if front else 0.0
	var tip := base + dir * (d.spear_len * sc + jab)
	var butt := base - dir * 40.0 * sc + dir * jab
	_spears.quad((butt + tip) * 0.5, Vector2((tip - butt).length(), d.spear_width), (tip - butt).angle(), d.spear_color)
	_spears.quad(tip - dir * d.head_len * 0.5 * sc, Vector2(d.head_len * sc, d.spear_width * 1.7), dir.angle(), d.head_color)


## 깃대(먹 획) 끝에 깃발(붓 획 띠, 긴 세모처럼 끝이 좁아짐)이 펄럭인다.
func _banner(at: Vector2, sc: float, t: float, i: int) -> void:
	if d.cloth_tex == null:
		return
	var base := at + Vector2(d.hand.x + 8.0, d.hand.y) * sc
	var top := base + Vector2(0.0, -d.pole_len * sc)
	_spears.quad((base + top) * 0.5, Vector2(d.pole_len * sc, d.spear_width * 1.2), -PI * 0.5, d.spear_color)
	var pts := PackedVector2Array()
	var half := PackedFloat32Array()
	var cols := PackedColorArray()
	for k in 8:
		var f := k / 7.0
		pts.append(top + Vector2(d.cloth_len * sc * f, d.cloth_width * sc * 0.5 + d.cloth_wave * sc * sin(t * 7.0 - f * 4.0 + i) * f))
		half.append(d.cloth_width * sc * 0.5 * (1.0 - 0.7 * f))
		cols.append(d.cloth_color)
	_cloth.strip_soft(pts, half, cols, 0.22)  # 33 12-28: 붓 그림이 위·아래·앞뒤 끝에서 네모로 잘려 보이던 것 → 가장자리가 옅어짐


## 북마다 앞줄 폭 가득 부드럽게 일었다 걷히는 먼지.
func _paint_dust(u: float, v: Rect2, s: SetPieceStroke) -> void:
	if d.dust_tex == null:
		return
	_dust.open()
	for k in range(1, d.steps + 1):
		var age := u - beat_u(k)
		if age < 0.0 or age > d.dust_life:
			continue
		var ph := age / d.dust_life
		var y := v.position.y + s.at(float(k) / d.steps, v.size).y
		var col := Color(d.dust_tint.r, d.dust_tint.g, d.dust_tint.b, d.dust_tint.a * (1.0 - ph) * minf(ph * 8.0, 1.0))
		for c in 7:
			var x := v.position.x + (c + 0.5) / 7.0 * v.size.x
			_dust.quad(Vector2(x, y + 8.0 - 30.0 * ph), Vector2.ONE * d.dust_size * (0.7 + 0.9 * ph), c * 1.3, col)
	_dust.flush(show._cv, d.dust_tex)


## 부딪힘: 북(창을 내지르는) 순간 앞줄 앞에 튀는 짧은 먹 획 몇 개.
func _paint_splats(u: float, v: Rect2, s: SetPieceStroke) -> void:
	if d.splat_tex == null:
		return
	_splat.open()
	for k in range(1, d.steps + 1):
		var age := u - beat_u(k)
		if age < 0.0 or age > d.splat_life:
			continue
		var ph := age / d.splat_life
		var y := v.position.y + s.at(float(k) / d.steps, v.size).y - (d.spear_len * 0.55 + d.jab_len)
		var col := Color(d.splat_color.r, d.splat_color.g, d.splat_color.b, d.splat_color.a * (1.0 - ph))
		for j in d.splat_count:
			var x := v.position.x + fposmod(j * 0.618 + k * 0.31, 1.0) * v.size.x
			var sz := 34.0 + 30.0 * fposmod(j * 0.37, 1.0)
			_splat.quad(Vector2(x, y + 22.0 * fposmod(j * 0.73, 1.0) - 24.0 * ph), Vector2(sz, sz), j * 1.1 + k, col)
	_splat.flush(show._cv, d.splat_tex)
