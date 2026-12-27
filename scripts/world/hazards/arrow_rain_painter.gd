extends SetPiecePainter
## 요동 숙군성 화살 비 (33, ArrowRainSceneData): 차례마다 화살 그늘이 먼저 그 띠에 차오르고, 화살 한 발씩 제 때·제 각도·제 길이로 떨어져 꽂힌다.
## 꽂힌 화살은 잠깐 떨다가 옅어진다. 차례가 닿는 때는 판정 획과 같다 (ArrowRainPlan.volley_u). 화살 전부 그리기 한 번, 그늘·먼지는 따로 한 번씩.

var d: ArrowRainSceneData
var _a := {}
var _shots := SetPieceBatch.new()
var _shade := SetPieceBatch.new()
var _puff := SetPieceBatch.new()
var _times := PackedFloat32Array()  ## 차례가 닿는 때
var _shook := 0


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as ArrowRainSceneData
	_a = ArrowRainPlan.arrows(d)


func begin() -> void:
	_shook = 0
	_times.clear()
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
	_puff.open()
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
			_arrow(tip, dir, len, Color.WHITE, 1.0)
		else:  # 꽂힌 뒤: 떨다 옅어짐
			var ph := age / d.stuck_life
			var wob: float = _a["wob"][i]
			var ang: float = lean + d.wobble * wob * sin(age * 70.0) * exp(-age * 9.0)
			_arrow(at, Vector2.DOWN.rotated(-ang), len, Color.WHITE, 1.0 - ph * ph)
			if age < d.puff_life:
				var pp := age / d.puff_life
				_puff.quad(at + Vector2(0.0, -4.0 - 8.0 * pp), Vector2.ONE * d.puff_size * (0.6 + 0.9 * pp), i * 1.7, Color(d.puff_color.r, d.puff_color.g, d.puff_color.b, d.puff_color.a * (1.0 - pp)))
	_shots.flush(show._cv, d.arrow_tex)
	_puff.flush(show._cv, d.shade_tex)


## 화살 하나: 끝(촉)이 tip, 대는 위로 길게. 대(어두운 먹 획) 위에 밝은 쇠 촉.
func _arrow(tip: Vector2, dir: Vector2, len: float, _col: Color, alpha: float) -> void:
	if d.arrow_tex == null or alpha <= 0.0:
		return
	var back := tip - dir * len
	var a := dir.angle()
	_shots.quad((tip + back) * 0.5, Vector2(len, d.arrow_width), a, Color(d.shaft_color.r, d.shaft_color.g, d.shaft_color.b, alpha))
	_shots.quad(tip - dir * d.head_len * 0.5, Vector2(d.head_len, d.arrow_width * 1.9), a, Color(d.head_color.r, d.head_color.g, d.head_color.b, alpha))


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
