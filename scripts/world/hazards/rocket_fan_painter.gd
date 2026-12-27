extends SetPiecePainter
## 경복궁 주화 부채 (33, RocketFanSceneData): 주화가 발마다 제 자리·제 때·제 길·제 흔들림으로 날아가고 흰 연기 꼬리가 구불거리며 부챗살로 남는다.
## 적이 있는 높이(또는 화면 가장자리)에 닿은 주화는 짧은 불꽃·연기·불똥으로 터진다. 마지막 서른 발은 위쪽에서 줄지어 터진다.
## 연기 띠·터진 연기, 주화 몸·불똥, 불꼬리·불꽃 각각 그리기 한 번.

var d: RocketFanSceneData
var _r := {}
var _end := PackedFloat32Array()  ## 주화마다 닿는 때 (화면 크기가 정해지면 한 번 계산)
var _end_size := Vector2.ZERO
var _smoke := SetPieceBatch.new()
var _body := SetPieceBatch.new()
var _flame := SetPieceBatch.new()
var _fan: SetPieceFan
var _shook := 0


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as RocketFanSceneData
	_fan = sweep().strokes[0] as SetPieceFan
	_r = RocketFanPlan.rockets(d, _fan)


func begin() -> void:
	super()
	_shook = 0


func _ends(size: Vector2) -> void:
	if _end_size == size:
		return
	_end_size = size
	_end.resize((_r["at"] as PackedFloat32Array).size())
	for i in _end.size():
		_end[i] = RocketFanPlan.end_tau(d, _r, i, size)


func paint(_part: int) -> void:
	var u: float = show.u
	var size := view().size
	var org := view().position
	_ends(size)
	var starts := [_fan.from_u, d.finale_u]
	while _shook < starts.size() and u >= starts[_shook]:
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake * (1.4 if _shook == 1 else 1.0), Vector2.UP)
		_shook += 1
	_smoke.open()
	_body.open()
	_flame.open()
	for i in _end.size():
		var tau := u - float(_r["at"][i])
		var te := _end[i]
		if tau < 0.0 or tau > te + d.burst_life + float(_r["life"][i]):
			continue
		var t_head := minf(tau, te)
		var head := org + RocketFanPlan.pos(d, _r, i, t_head, size)
		_trail(i, tau, t_head, org, size)
		if tau <= te:
			var ahead := head - (org + RocketFanPlan.pos(d, _r, i, maxf(t_head - 0.02, 0.0), size))
			var ang := ahead.angle() if ahead.length() > 0.01 else RocketFanPlan.dir(d, _r, i, size).angle()
			_rocket(head, ang, _r["len"][i])
		elif tau - te < d.burst_life:
			_burst(head, (tau - te) / d.burst_life, i)
	_smoke.flush(show._cv, d.smoke_tex)
	_body.flush(show._cv, d.rocket_tex)
	_flame.flush(show._cv, d.flame_tex)


## 터짐: 짙은 주황 붓 불길이 위로 갈라져 튀고, 그 뒤에 먹빛 연기가 불규칙하게 남는다 (터짐마다 각도·크기·갈래 수가 다름).
func _burst(at: Vector2, f: float, i: int) -> void:
	var fade := clampf(1.0 - f, 0.0, 1.0)
	var big := 0.75 + 0.5 * fposmod(float(i) * 0.618, 1.0)  # 터짐마다 크기가 다름
	var tongues := d.burst_sparks - 2 + i % 3
	var tilt := (fposmod(float(i) * 0.37, 1.0) - 0.5) * 0.7  # 위로 갈라지는 중심 각이 터짐마다 다름
	var rise := minf(f * 3.0, 1.0)  # 불길은 빨리 솟고
	for k in tongues:
		var spread := (float(k) / float(maxi(tongues - 1, 1)) - 0.5) * 2.2
		var a := -PI * 0.5 + tilt + spread * (0.8 + 0.3 * fposmod(float(i * 7 + k) * 0.29, 1.0))
		var ln := d.burst_size * big * (0.55 + 0.6 * fposmod(float(k * 5 + i) * 0.41, 1.0)) * rise
		var w := 22.0 * big * (1.0 - 0.5 * f)
		var dir := Vector2.from_angle(a)
		var col := Color(d.burst_color.r, d.burst_color.g * (0.75 + 0.3 * fposmod(float(k) * 0.53, 1.0)), d.burst_color.b, d.burst_color.a * fade)
		_body.quad(at + dir * ln * 0.5, Vector2(ln, w), a, col)
	# 먹빛 연기: 불규칙한 덩이 몇 개가 위로 번지며 남는다
	for k in 3:
		var off := Vector2((fposmod(float(i * 3 + k) * 0.47, 1.0) - 0.5) * 70.0 * big, -f * 60.0 * big - float(k) * 14.0)
		var sz := d.burst_smoke_size * big * (0.5 + 0.7 * f) * (0.7 + 0.2 * k)
		_flame.quad(at + off, Vector2(sz, sz * 0.8), float(i + k * 2), Color(0.12, 0.1, 0.09, 0.55 * fade))


## 연기 꼬리: 지나온 길을 되짚어 가며 점점 옅고 넓게 (구불거림은 뒤로 갈수록 커짐). 주화가 터진 뒤에도 그 자리에서 걷힌다.
func _trail(i: int, tau: float, t_head: float, org: Vector2, size: Vector2) -> void:
	if d.smoke_tex == null:
		return
	var life: float = _r["life"][i]
	var pts := PackedVector2Array()
	var half := PackedFloat32Array()
	var cols := PackedColorArray()
	var k := d.smoke_points
	var base_half: float = _r["half"][i]
	var dirv := RocketFanPlan.dir(d, _r, i, size)
	for j in k + 1:
		var f := float(j) / float(k)  # 0 = 머리쪽, 1 = 꼬리 끝
		var tt := t_head - f * minf(t_head, life * 0.9)
		var age := (tau - tt) / life
		if age >= 1.0:
			continue
		var p := org + RocketFanPlan.pos(d, _r, i, maxf(tt, 0.0), size)
		p += dirv.orthogonal() * d.smoke_drift * clampf(age, 0.0, 1.0) * sin(age * 6.0 + float(_r["ph"][i]) * 1.7)
		pts.append(p)
		half.append(base_half * (0.35 + 0.9 * clampf(age, 0.0, 1.0)))
		cols.append(Color(d.smoke_color.r, d.smoke_color.g, d.smoke_color.b, d.smoke_color.a * (1.0 - age) * (1.0 - age * 0.3)))
	if pts.size() >= 2:
		_smoke.strip(pts, half, cols)


func _rocket(head: Vector2, ang: float, len: float) -> void:
	var dir := Vector2.from_angle(ang)
	var back := head - dir * len
	_body.quad((head + back) * 0.5, Vector2(len, d.rocket_width), ang, d.shaft_color)
	_body.quad(head - dir * len * 0.3, Vector2(len * 0.36, d.rocket_width * 2.2), ang, d.tube_color)
	_flame.quad(back - dir * d.flame_size * 0.25, Vector2(d.flame_size, d.flame_size * 0.7), ang, d.flame_color)
