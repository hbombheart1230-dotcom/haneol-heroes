extends SetPiecePainter
## 경복궁 주화 부채 (33, RocketFanSceneData): 주화가 발마다 제 자리·제 때·제 길·제 흔들림으로 날아가고 흰 연기 꼬리가 구불거리며 부챗살로 남는다.
## 적이 있는 높이(또는 화면 가장자리)에 닿은 주화는 짧은 불꽃과 먹빛 연기로 터진다. 마지막 서른 발은 위쪽에서 줄지어 터진다.
## 연기 가닥·불에서 오른 연기, 주화 몸, 불꼬리 각각 그리기 한 번. 불 밑 그을음은 몸 아래 층에 한 번 (35).

var d: RocketFanSceneData
var _r := {}
var _end := PackedFloat32Array()  ## 주화마다 닿는 때 (화면 크기가 정해지면 한 번 계산)
var _end_size := Vector2.ZERO
var _smoke := SetPieceBatch.new()
var _body := SetPieceBatch.new()
var _flame := SetPieceBatch.new()
var _soot := SetPieceBatch.new()
var _fan: SetPieceFan
var _shook := 0
var _dim := 1.0  ## 큰 붉은 예고가 떠 있으면 연기를 옅게
var _fire: AllyBlaze  ## 터진 불꽃: 노량 불과 같은 붓 불 혀 (그리기 한 번)


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as RocketFanSceneData
	_fan = sweep().strokes[0] as SetPieceFan
	_r = RocketFanPlan.rockets(d, _fan)
	_fire = AllyBlaze.new(show, show.z_index)
	show.add_child(_fire)


func begin() -> void:
	super()
	_shook = 0
	_dim = 1.0
	_fire.list.clear()  # 다시 부를 때 지난번 마지막 불꽃이 한 틀 비치지 않게


func _ends(size: Vector2) -> void:
	if _end_size == size:
		return
	_end_size = size
	_end.resize((_r["at"] as PackedFloat32Array).size())
	for i in _end.size():
		_end[i] = RocketFanPlan.end_tau(d, _r, i, size)


func paint(part: int) -> void:
	var u: float = show.u
	var size := view().size
	var org := view().position
	_ends(size)
	reds.look()
	if part == AllyShow.Part.HULL:
		_paint_soot(u, size)
		return
	var starts := [_fan.from_u, d.finale_u]
	while _shook < starts.size() and u >= starts[_shook]:
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake * (1.4 if _shook == 1 else 1.0), Vector2.UP)
		_shook += 1
	_dim = move_toward(_dim, d.reds_dim if reds.big else 1.0, 0.12)
	_fire.list.clear()
	_smoke.open()
	_body.open()
	_flame.open()
	for i in _end.size():
		var tau := u - float(_r["at"][i])
		var te := _end[i]
		if tau < 0.0 or tau > te + d.burst_life + float(_r["life"][i]):
			continue
		var t_head := minf(tau, te)
		var base := org if tau < te else pin(i)  # 닿은 뒤의 불·연기·그을음은 그 땅에 박힌다 (화면이 움직여도 안 미끄러짐)
		var head := base + RocketFanPlan.pos(d, _r, i, t_head, size)
		_trail(i, tau, t_head, base, size)
		if tau <= te:
			var ahead := head - (org + RocketFanPlan.pos(d, _r, i, maxf(t_head - 0.02, 0.0), size))
			var ang := ahead.angle() if ahead.length() > 0.01 else RocketFanPlan.dir(d, _r, i, size).angle()
			_rocket(head, ang, _r["len"][i])
		elif tau - te < d.burst_life:
			if _bursts(head.x - base.x, size.x):
				_burst(head, (tau - te) / d.burst_life, i)
	_smoke.flush(show._cv, d.smoke_tex)
	_body.flush(show._cv, d.rocket_tex)
	_flame.flush(show._cv, d.flame_tex)


## 양옆 가장자리는 터뜨리지 않는다.
func _bursts(x: float, w: float) -> bool:
	return x > w * d.burst_edge and x < w * (1.0 - d.burst_edge)


## 불이 붙은 자리의 그을음 (바닥, 적·영웅 몸 아래): 불꽃과 같은 자리에 납작하게, 불보다 오래 남았다 걷힌다.
func _paint_soot(u: float, size: Vector2) -> void:
	_soot.open()
	for i in _end.size():
		var t := u - float(_r["at"][i]) - _end[i]
		if t < 0.0 or t > d.soot_life:
			continue
		var at := RocketFanPlan.pos(d, _r, i, _end[i], size)
		if not _bursts(at.x, size.x):
			continue
		var own := fposmod(float(i) * 0.618, 1.0)
		var a := d.soot_color.a * minf(t / 0.06, 1.0) * (1.0 - smoothstep(0.45, 1.0, t / d.soot_life))
		_soot.quad(pin(i) + at + Vector2(0, 6), d.soot_size * (0.75 + 0.45 * own), 0.3 * (own - 0.5), Color(d.soot_color, a), i % 2 == 0)
	_soot.flush(show._cv, d.soot_tex)


## 터짐: 노량 불과 같은 붓 불꽃 3~4개가 그을음 위 한 줄에 뭉쳐(가운데가 큼) 짧게(flame_life 초) 타고, 그 뒤 먹빛 연기만 불규칙하게 남는다.
func _burst(at: Vector2, f: float, i: int) -> void:
	var t := f * d.burst_life
	var big := 0.8 + 0.4 * fposmod(float(i) * 0.618, 1.0)  # 터짐마다 크기가 다름
	if t < d.flame_life:
		var p := t / d.flame_life
		var k := smoothstep(0.0, 0.3, p) * (1.0 + 0.3 * maxf(1.0 - absf(p - 0.3) / 0.3, 0.0)) * (1.0 - smoothstep(0.6, 1.0, p))  # 솟았다 작아짐
		var n := 3 + i % 2
		for j in n:
			var side := (float(j) + 0.5) / float(n) * 2.0 - 1.0  # 왼쪽 끝 -1 ~ 오른쪽 끝 1
			var out := Vector2(side * d.burst_size * big * (0.35 + 0.25 * p), 10.0 * fposmod(float(i + j) * 0.7, 1.0) + 8.0 * (1.0 - absf(side)))
			var r := lerpf(d.fire_radius.y, d.fire_radius.x, absf(side)) * big * (0.85 + 0.3 * fposmod(float(i * 5 + j * 3) * 0.37, 1.0))
			_fire.list.append([at + out, r * k, d.fire_colors[(i + j) % d.fire_colors.size()], float(i * 7 + j) * 1.3])
	var sf := clampf((t - d.flame_life * 0.4) / maxf(d.burst_life - d.flame_life * 0.4, 0.01), 0.0, 1.0)
	if sf <= 0.0:
		return
	for k in 2:  # 먹빛 연기 두 가닥이 불에서 피어올라 위에서 풀린다 (꼬리 연기와 같은 그림, 그리기 하나로)
		var own := fposmod(float(i * 3 + k) * 0.47, 1.0)
		var tall := d.burst_smoke_size * big * (0.4 + 0.8 * sf) * (0.8 + 0.4 * own)
		var foot := at + Vector2((own - 0.5) * 90.0 * big, -8.0 - 26.0 * sf)
		var lean := Vector2((own - 0.5) * 60.0, -tall)
		var side := 1.0 if (i + k) % 2 == 0 else -1.0
		var pts := PackedVector2Array([foot + lean, foot + lean * 0.5 + Vector2(side * 9.0, 0), foot])
		var half := tall * 0.3
		var col := Color(d.burst_smoke_color, d.burst_smoke_color.a * (1.0 - sf * sf) * _dim * minf(sf * 5.0, 1.0))
		_wisp(pts, PackedFloat32Array([half, half, half]), PackedColorArray([col, col, col]), i + k)


## 연기 그림의 한 가닥: 이웃 번호는 다른 줄, 같은 줄은 위아래를 뒤집어. 점은 풀린 꼬리 → 가는 머리.
func _wisp(pts: PackedVector2Array, half: PackedFloat32Array, cols: PackedColorArray, n: int) -> void:
	var row := float(n % d.smoke_rows) / float(d.smoke_rows)
	var next := row + 1.0 / float(d.smoke_rows)
	var turn := floori(float(n) / d.smoke_rows) % 2 == 1
	_smoke.strip(pts, half, cols, next if turn else row, row if turn else next)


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
	var thin := 1.0 if i % 2 == 0 else d.smoke_thin
	for j in k + 1:
		var f := float(j) / float(k)  # 0 = 머리쪽, 1 = 꼬리 끝
		var tt := t_head - f * minf(t_head, life * 0.9)
		var age := minf((tau - tt) / life, 1.0)  # 다 걷힌 마디도 투명하게 남긴다: 빼면 그림이 머리 쪽으로 당겨진다
		var p := org + RocketFanPlan.pos(d, _r, i, maxf(tt, 0.0), size)
		p += dirv.orthogonal() * d.smoke_drift * age * (sin(f * 5.0 + float(_r["ph"][i]) * 1.7) + 0.5 * sin(f * 11.0 - tau * 3.0 + i))  # 꼬리로 갈수록 크게 굽이친다
		pts.append(p)
		half.append(base_half * (0.7 + 0.5 * age) * (0.5 + 0.5 * thin))
		cols.append(Color(d.smoke_color.r, d.smoke_color.g, d.smoke_color.b, d.smoke_color.a * (1.0 - age * age) * thin * _dim * lerpf(d.smoke_low, 1.0, smoothstep(0.05, 0.4, tt * d.speed))))
	if pts.size() >= 2:  # 꼬리(말려 풀리는 쪽)부터 머리(뾰족한 쪽)로
		pts.reverse()
		half.reverse()
		cols.reverse()
		_wisp(pts, half, cols, i)


func _rocket(head: Vector2, ang: float, len: float) -> void:
	var dir := Vector2.from_angle(ang)
	var back := head - dir * len
	_body.quad((head + back) * 0.5, Vector2(len, d.rocket_width), ang, d.shaft_color)
	_body.quad(head - dir * len * 0.34, Vector2(len * 0.3, d.rocket_width * 1.9), ang, d.tube_color)
	_body.quad(head - dir * len * 0.07, Vector2(len * 0.17, d.rocket_width * 1.7), ang, d.tip_color)
	_flame.quad(back - dir * d.flame_size.x * 0.4, d.flame_size, ang, d.flame_color, true)  # 짙은 쪽이 통에 붙는다
