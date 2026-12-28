extends SetPiecePainter
## 요동 숙군성 화살 비 (33, ArrowRainSceneData): 차례마다 화살 그늘이 먼저 그 띠에 차오르고, 화살 한 발씩 제 때·제 각도·제 길이로 떨어져 꽂힌다.
## 꽂힌 화살은 잠깐 떨다가 옅어진다. 차례가 닿는 때는 판정 획과 같다 (ArrowRainPlan.volley_u). 꽂힌 자리는 꺾인 얼음 금과 튀는 눈 조각. 화살·금·눈이 그리기 한 번, 그늘이 한 번.

const CRACK_PARTS := 3

var d: ArrowRainSceneData
var _a := {}
var _shots := SetPieceBatch.new()
var _shade := SetPieceBatch.new()
var _times := PackedFloat32Array()  ## 차례가 닿는 때
var _shook := 0
var _crack_at := PackedVector2Array()  # 화살마다 CRACK_PARTS 토막: 가운데 · 크기 · 각
var _crack_px := PackedVector2Array()
var _crack_ang := PackedFloat32Array()
var _crack_col := Color.WHITE
var _bit_col := Color.WHITE


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as ArrowRainSceneData
	_a = ArrowRainPlan.arrows(d)
	_shape_cracks((_a["land"] as PackedVector2Array).size())


func begin() -> void:
	super()
	_shook = 0
	_times.clear()
	var earth := GroundHitFx.floor_kind() == &"earth"
	_crack_col = d.earth_crack if earth else d.crack_color
	_bit_col = d.earth_clod if earth else d.snow_color
	var v := view()
	for k in d.volleys.size():
		_times.append(ArrowRainPlan.volley_u(d, sweep().strokes[0], k, v.size))


func paint(_part: int) -> void:
	var u: float = show.u
	var v := view()
	if _times.is_empty():
		begin()
	while _shook < _times.size() and u >= _times[_shook]:
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake * (1.5 if _shook == _times.size() - 1 else 1.0), Vector2.DOWN)
		_shook += 1
	_paint_shade(u, v)
	_shots.open()
	var hero := _hero()
	var land: PackedVector2Array = _a["land"]
	for i in land.size():
		var tl: float = _times[_a["volley"][i]] + _a["off"][i]
		var fd: float = _a["fall"][i]
		var age := u - tl
		if age < -fd or age > d.stuck_life:
			continue
		var at := v.position + land[i] * v.size
		if at.distance_to(hero) < d.hero_clear:
			continue
		var lean: float = _a["lean"][i]
		var dir := Vector2.DOWN.rotated(-lean)  # 떨어지는 쪽
		var len: float = _a["length"][i]
		if age < 0.0:  # 날아오는 중: 가속해 떨어짐
			var f := 1.0 + age / fd
			var tip := at - dir * d.fall_height * (1.0 - f * f)
			_arrow(tip, dir, len, 1.0, true, len)
		else:  # 꽂힌 뒤: 촉은 땅에 묻히고 깃 쪽 대만 남아 떨다 옅어짐
			var ph := age / d.stuck_life
			var wob: float = _a["wob"][i]
			var ang: float = lean + d.wobble * wob * sin(age * 70.0) * exp(-age * 9.0)
			var vis := len * d.buried
			var seen := v.has_point(at)
			if seen:
				_crack(at, i, age, 1.0 - ph * ph)
			_arrow(at, Vector2.DOWN.rotated(-ang), vis, 1.0 - ph * ph, false, len)
			if seen and age < d.snow_life:
				_snow(at, i, age)
	_shots.flush(show._cv, d.arrow_tex)


## 꽂힌 자리의 얼음 금: 한 번 꺾인 긴 획과 짧은 획 하나씩. 모양은 처음에 한 번 짜 두고 (_shape_cracks), 꽂히자마자 뻗어 화살과 함께 옅어진다.
func _crack(at: Vector2, i: int, age: float, alpha: float) -> void:
	var grow := 1.0 - exp(-age * 45.0)
	var col := Color(_crack_col, _crack_col.a * alpha)
	for k in range(i * CRACK_PARTS, (i + 1) * CRACK_PARTS):
		_shots.quad(at + _crack_at[k] * grow, Vector2(_crack_px[k].x * grow, _crack_px[k].y), _crack_ang[k], col)


func _shape_cracks(count: int) -> void:
	for i in count:
		var r := pow(fposmod(i * 0.618034, 1.0), 1.3)
		var flat := Vector2(1.0, d.crack_flat)
		var long := lerpf(d.crack_len.x, d.crack_len.y, r)
		var way := Vector2.from_angle(i * 2.39996) * flat
		var bend := way.rotated((0.5 + 0.5 * r) * (1.0 if i % 2 == 0 else -1.0))
		var back := Vector2.from_angle(i * 2.39996 + PI * (0.75 + 0.5 * r)) * flat
		_part(way * long * 0.28, way * long * 0.6, d.crack_width)
		_part(way * long * 0.55 + bend * long * 0.22, bend * long * 0.5, d.crack_width * 0.7)
		_part(back * long * 0.3, back * long * 0.6, d.crack_width * 0.8)


func _part(mid: Vector2, along: Vector2, wide: float) -> void:
	_crack_at.append(mid)
	_crack_px.append(Vector2(along.length(), wide))
	_crack_ang.append(along.angle())


## 튀는 눈 조각 (흙바닥이면 흙덩이): 둘이나 셋, 저마다 다른 쪽으로 튀어 올랐다 떨어진다.
func _snow(at: Vector2, i: int, age: float) -> void:
	var t := age / d.snow_life
	for k in 2 + i % (d.snow_most - 1):
		var r := fposmod(i * 0.754878 + k * 0.569840, 1.0)
		var v := Vector2((r - 0.5) * 190.0, -70.0 - 95.0 * fposmod(r * 7.0, 1.0))
		var fly := v + Vector2(0.0, 900.0 * age)
		_shots.quad(at + v * age + Vector2(0.0, 450.0 * age * age), Vector2(6.0 + 6.0 * r, 3.0 + 2.5 * r) * (1.0 - 0.5 * t), fly.angle(), Color(_bit_col, _bit_col.a * (1.0 - t * t)))


## 화살 하나: 끝(촉)이 tip, 대는 위로 길게, 대 끝에 깃 두 획. head면 밝은 쇠 촉도 (꽂힌 뒤엔 촉이 묻혀 없음). full은 깃 크기를 정하는 화살 전체 길이.
func _arrow(tip: Vector2, dir: Vector2, len: float, alpha: float, head: bool, full: float) -> void:
	if d.arrow_tex == null or alpha <= 0.0:
		return
	var back := tip - dir * len
	var a := dir.angle()
	_shots.quad((tip + back) * 0.5, Vector2(len, d.arrow_width), a, Color(d.shaft_color.r, d.shaft_color.g, d.shaft_color.b, alpha))
	if head:
		_shots.quad(tip - dir * d.head_len * 0.5, Vector2(d.head_len, d.arrow_width * 1.9), a, Color(d.head_color.r, d.head_color.g, d.head_color.b, alpha))
	var fl := full * d.feather_len
	var nock := fl * 0.15  # 대 끝이 깃보다 조금 튀어나옴
	var side := dir.orthogonal()
	for sgn: float in [-1.0, 1.0]:
		var fa: float = a + sgn * deg_to_rad(d.feather_open_deg)
		var c := d.feather_color if sgn < 0.0 else d.feather_tint
		var mid := back + dir * (nock + fl * 0.5) + side * sgn * d.arrow_width * 0.45
		_shots.quad(mid, Vector2(fl, d.arrow_width * 1.15), fa, Color(c.r, c.g, c.b, alpha))


## 차례 앞서 그 띠에 그늘이 차오르고 맞은 뒤 걷힌다.
func _paint_shade(u: float, v: Rect2) -> void:
	if d.shade_tex == null:
		return
	_shade.open()
	for k in _times.size():
		var age := u - _times[k]
		var a := 0.0
		if age < 0.0:
			a = clampf(1.0 - (-age) / d.shade_lead, 0.0, 1.0)
		elif age < 0.35:
			a = 1.0 - age / 0.35
		if a <= 0.0:
			continue
		var b := ArrowRainPlan.band(d, k)
		var y := v.position.y + (b.x + b.y) * 0.5 * v.size.y
		var hgt := (b.y - b.x) * v.size.y * 1.1
		var col := Color(d.shade_color.r, d.shade_color.g, d.shade_color.b, d.shade_color.a * a)
		for c in 9:
			_shade.quad(Vector2(v.position.x + (c + 0.5) / 9.0 * v.size.x, y), Vector2(v.size.x / 9.0 * 2.6, hgt), 0.0, col)
	_shade.flush(show._cv, d.shade_tex)


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center()
