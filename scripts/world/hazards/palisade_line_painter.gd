extends SetPiecePainter
## 솟는 목책 (33, PalisadeLineData): 말뚝 하나하나가 땅에서 솟아 튀었다 멈춘다 — 솟는 때(판정의 획과 같음)·빠르기·키·기울기·스러지는 때가 모두 다르다.
## 영웅·적장 둘레의 말뚝은 몸 아래, 나머지는 적 위.

var d: PalisadeLineData
var _wood: SetPieceCrowd
var _soil: SetPieceCrowd
var _size := Vector2.ZERO
## 말뚝 [자리(px, 화면 왼쪽 위 기준), 솟는 때, 번호, 솟는 시간, 기울기, 스러지는 때, 크기 배율, 큰 타에 다시 솟는 몫], 위 → 아래.
var stakes: Array = []


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = show.data.scene as PalisadeLineData
	_wood = SetPieceCrowd.new(d.stake, 1_419)
	_soil = SetPieceCrowd.new(d.soil, 1_419)


func begin() -> void:
	super()
	_size = view().size
	stakes.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1_419
	var rows := sweep().strokes
	for s in rows:
		var last := s == rows[-1]
		for i in d.stake.count:
			var t := (i + 0.5) / d.stake.count
			stakes.append([s.at(t, _size) + _wood.shift[i], lerpf(s.from_u, s.to_u, t) + rng.randf_range(-0.012, 0.012), i,
				rng.randf_range(d.rise.x, d.rise.y), deg_to_rad(rng.randf_range(-d.lean_deg, d.lean_deg)), rng.randf_range(d.sink.x, d.sink.y),
				d.last_row if last else 1.0, d.lunge.x * (2.0 if last else 1.0)])
	stakes.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y < q[0].y)


## 말뚝이 땅 위로 나온 몫 (0 = 땅속, 1 = 다 섬, 넘치면 튀어 오름).
func out_of_ground(k: Array, u: float) -> float:
	var age: float = u - k[1]
	if age <= 0.0:
		return 0.0
	var up := minf(age / k[3], 1.0)
	up += d.overshoot * maxf(1.0 - absf(age - k[3]) / (d.settle if age > k[3] else k[3]), 0.0)
	if u >= 0.0:
		up += k[7] * maxf(1.0 - u / d.lunge.y, 0.0)
	return up * (1.0 - smoothstep(k[5], k[5] + d.sink_time, u))


func paint(part: int) -> void:
	var v := view()
	_size = v.size
	reds.look()
	var bodies := leads()
	if part != AllyShow.Part.FIRE:
		_dust()
		_stand(bodies, true)
	if reds.tops(part):
		_stand(bodies, false)


func _stand(bodies: Array[Rect2], low: bool) -> void:
	var u: float = show.u
	_wood.open()
	_soil.open()
	for n in stakes.size():
		var k: Array = stakes[n]
		if u < k[1]:
			continue
		var at: Vector2 = pin(n) + k[0]
		var tall: float = d.stake.size.y * k[6]
		var short := reds.squat(n, at, tall)
		var red := reds.is_low(n)
		if (red or near_lead(at, bodies, d.hero_clear + d.soil.size.x * k[6] * 0.5, tall)) == low:  # 흙은 말뚝보다 넓게 튄다
			_spurt(k, at, u - k[1])
		if (red or near_lead(at, bodies, d.hero_clear, tall)) != low:
			continue
		var h := out_of_ground(k, u) * short
		if h <= 0.02:
			continue
		var i: int = k[2]
		var box: Vector2 = d.stake.size * Vector2(1.0, _wood.scale[i]) * k[6]
		var seen := minf(h, 1.0)  # 땅속은 안 보인다: 위에서부터 나온 만큼만, 넘치면 통째로 뛰어오른다
		var hop: float = maxf(h - 1.0, 0.0) * box.y * 0.45
		_wood.quad(_wood.cell(i, 0.0), Transform2D(k[4], at - Vector2(0, hop)), Rect2(-box.x * 0.5, -box.y * seen, box.x, box.y * seen), Color.WHITE, Rect2(0, 0, 1, seen))
	show.stamps += _wood.flush(show._cv)
	show.stamps += _soil.flush(show._cv)


## 말뚝이 뚫고 나온 자리에서 흙덩이가 위로 튀었다 떨어진다 (말뚝마다 크기·기울기가 다르게).
func _spurt(k: Array, at: Vector2, age: float) -> void:
	var t := age / d.soil_life
	if t >= 1.0:
		return
	var i: int = k[2]
	var box: Vector2 = d.soil.size * k[6] * (0.6 + 0.5 * fposmod(i * 0.618, 1.0))
	var col := Color(d.soil_color, d.soil_color.a * (1.0 - t * t))
	_soil.quad(int(t * d.soil.frames), Transform2D(k[4] * 2.0, Vector2(-1.0 if i % 2 else 1.0, 1.0), 0.0, at), Rect2(-d.soil.foot * box, box), col)


## 박히는 자리마다 흙먼지 한 덩이 (말뚝 둘에 하나).
func _dust() -> void:
	var a: AllyShowData = show.data
	for n in stakes.size():
		var k: Array = stakes[n]
		var i: int = k[2]
		var age: float = show.u - k[1] - k[3] * 0.5
		if i % 2 == 1 or age < 0.0 or age > d.dust_life:
			continue
		var t := age / d.dust_life
		var s := d.dust * _size.x * _wood.scale[i] * (0.5 + 0.7 * t)
		show._stamp(a.puff_region, pin(n) + k[0] + Vector2(0, -6.0 - 14.0 * t), i * 2.4, Vector2(s, s * 0.6), Color(d.dust_color, d.dust_color.a * (1.0 - t)), false)
