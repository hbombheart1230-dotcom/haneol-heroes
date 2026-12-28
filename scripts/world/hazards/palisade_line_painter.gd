extends SetPiecePainter
## 솟는 목책 (33, PalisadeLineData): 깎은 말뚝 하나하나가 적 쪽으로 비스듬히 솟아 튀었다 멈춘다 — 솟는 때(판정의 획과 같음)·빠르기·키·기울기·스러지는 때가 모두 다르다.
## 큰 타에 말뚝 사이로 조선 군사의 창이 한꺼번에 찌르고 나온다 (나온 쪽 말뚝이 몸을 가린다). 영웅·적장 둘레의 말뚝은 몸 아래, 나머지는 적 위.

const TIP := 0.3  ## 깎은 끝의 맨 위 폭 몫 (그림 둘레 번짐이 네모로 잘려 보이지 않게)
const FADE := 22.0  ## 밑동이 흙 속으로 옅어지는 높이 (px)
const MEN_KEY := 1000  ## 예고에 비키는 번호 (SetPieceReds)가 말뚝과 겹치지 않게

var d: PalisadeLineData
var _wood: SetPieceCrowd
var _soil: SetPieceCrowd
var _men: SetPieceCrowd
var _size := Vector2.ZERO
## 말뚝 [자리(px, 화면 왼쪽 위 기준), 솟는 때, 번호, 솟는 시간, 기울기, 스러지는 때, 크기 배율, 큰 타에 다시 솟는 몫, 줄], 위 → 아래.
var stakes: Array = []
## 군사 [자리, 향하는 쪽(±1), 창 각도, 늦은 몫(초), 몸을 가리는 말뚝의 번호, 번호]
var men: Array = []
var _kept: Dictionary = {}  # 말뚝 번호 → [나온 몫, 그 그림]: 서 있는 동안은 다시 계산하지 않는다


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = show.data.scene as PalisadeLineData
	_wood = SetPieceCrowd.new(d.stake, 1_419)
	_soil = SetPieceCrowd.new(d.soil, 1_419)
	_men = SetPieceCrowd.new(d.men, 1_419)


func begin() -> void:
	super()
	_size = view().size
	stakes.clear()
	men.clear()
	_kept.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 1_419
	var rows := sweep().strokes
	for r in rows.size():
		var s := rows[r]
		var last := r == rows.size() - 1
		var line: Array = []
		for i in d.stake.count:
			var t := (i + 0.5) / d.stake.count
			var at := s.at(t, _size) + _wood.shift[i]
			var tilt := deg_to_rad(d.lean.x * facing(at) + rng.randf_range(-d.lean.y, d.lean.y))
			line.append([at, lerpf(s.from_u, s.to_u, t) + rng.randf_range(-0.002, 0.002), i,
				rng.randf_range(d.rise.x, d.rise.y), tilt, d.sink.x + d.sink.y * r + d.sink.z * t,
				d.last_row if last else 1.0, d.lunge.x * (2.0 if last else 1.0), r])
		stakes.append_array(line)
		_station(line, r, rng)
	stakes.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y < q[0].y)
	for m: Array in men:
		m[4] = stakes.find(m[4])
	men.sort_custom(func(p: Array, q: Array) -> bool: return p[0].y < q[0].y)


## 적 쪽 (±1): 우두머리가 있으면 그쪽, 없으면 영웅에게서 바깥쪽.
func facing(at: Vector2) -> float:
	var foe := _foe()
	if foe != Vector2.INF:
		return 1.0 if foe.x >= at.x else -1.0
	var hero := _hero()
	return 1.0 if hero == Vector2.INF or at.x >= hero.x else -1.0


## 한 줄의 군사: 화면 안의 이웃한 말뚝 둘 사이마다 고르게, 마지막 줄은 하나 더. 나온 쪽(등 쪽) 말뚝이 몸을 가린다.
func _station(line: Array, r: int, rng: RandomNumberGenerator) -> void:
	var by_x := line.filter(func(k: Array) -> bool: return k[0].x > -20.0 and k[0].x < _size.x + 20.0)
	if by_x.size() < 2:
		return
	by_x.sort_custom(func(p: Array, q: Array) -> bool: return p[0].x < q[0].x)
	var hero := _hero()
	var count := d.men.count + (1 if line[0][6] > 1.0 else 0)
	for j in count:
		var g := clampi(floori((j + 0.5) / count * (by_x.size() - 1)), 0, by_x.size() - 2)
		var at: Vector2 = (by_x[g][0] + by_x[g + 1][0]) * 0.5 + Vector2(0, 12)
		if hero != Vector2.INF and SetPieceReds.near_lead(at, [SetPieceReds.body(hero, 0.0)], d.men_clear, d.men.size.y * 0.5):
			continue
		var side := facing(at)
		var foe := _foe()
		var ang := deg_to_rad(d.aim_deg.x * 0.6)
		if foe != Vector2.INF:
			var off := foe - at - Vector2(0, -90)
			ang = clampf(atan2(off.y, absf(off.x)), deg_to_rad(d.aim_deg.x), deg_to_rad(d.aim_deg.y))
		men.append([at, side, ang + rng.randf_range(-0.07, 0.07), rng.randf_range(0.0, 0.015), by_x[g if side > 0.0 else g + 1], r * d.men.count + j])


func _hero() -> Vector2:
	var h: Node = show.ev.host
	var p: Variant = h.player if h else null
	return (p as Node2D).global_position - view().position if is_instance_valid(p) else Vector2.INF


func _foe() -> Vector2:
	if show.ev.host:
		for n in show.ev.host.enemies():
			var e := n as Enemy
			if e and is_instance_valid(e) and e.data and e.data.is_boss and e.health and e.health.is_alive():
				return e.global_position - view().position
	return Vector2.INF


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


## 창이 뻗은 몫 (0 = 말뚝 뒤, 1 = 다 뻗음). 뻗을 때는 확, 거둘 때는 천천히.
func stab_out(m: Array, u: float) -> float:
	var t: float = u - m[3]
	if t <= d.stab.x or t >= d.stab.w:
		return 0.0
	if t < d.stab.y:
		return pow((t - d.stab.x) / (d.stab.y - d.stab.x), 2.0)
	return 1.0 - smoothstep(d.stab.z, d.stab.w, t)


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
		if _under(n, at, bodies) == low:
			_post(n, at, out_of_ground(k, u) * short)
	show.stamps += _wood.flush(show._cv)
	show.stamps += _soil.flush(show._cv)
	if u > d.stab.x and u < d.stab.w + 0.05:
		_stab(u, low, bodies)


## n째 말뚝이 몸 아래 층인가 (예고에 걸쳤거나 영웅·적장 곁).
func _under(n: int, at: Vector2, bodies: Array[Rect2]) -> bool:
	return reds.is_low(n) or near_lead(at, bodies, d.hero_clear, d.stake.size.y * stakes[n][6])


## 군사가 몸 아래 층인가: 발치뿐 아니라 다 뻗은 창의 자루와 촉도 본다 (영웅·적장·붉은 예고 위를 가로지르지 않게).
func spear_under(m: Array, at: Vector2, bodies: Array[Rect2]) -> bool:
	if reds.is_low(MEN_KEY + m[5]) or near_lead(at, bodies, d.men_clear, d.men.size.y * 0.5):
		return true
	var way := Vector2(m[1] * cos(m[2]), sin(m[2]))
	var hand := at - Vector2(0, d.men.size.y * (d.men.foot.y - d.grip.y))
	for i in 4:
		var p := hand + way * d.spear_size.y * d.grip.z * i / 3.0
		if near_lead(p, bodies, SetPieceReds.BODY.x) or reds.on_red(p, 0.0):
			return true
	return false


## 말뚝 하나: 땅속은 안 보인다 — 깎은 끝부터 나온 만큼만, 넘치면 통째로 뛰어오른다. 먹 테를 먼저 깔고 나무를 얹는다.
func _post(n: int, at: Vector2, h: float) -> void:
	if h <= 0.02:
		return
	var kept: Array = _kept.get(n, [-1.0])
	if kept[0] == h:
		_wood.again(kept[1])
		return
	var k: Array = stakes[n]
	var from := _wood.size()
	_trunk(k, at, h, d.edge_px, d.edge)
	_trunk(k, at, h, 0.0, d.wood)
	_kept[n] = [h, _wood.taken(from)]


## 말뚝 몸: 몸통은 그림 조각을 되비춰 이어 이음매가 없고, 밑동은 어두워지며 흙 속으로 사라진다 (네모 끝이 안 보이게).
func _trunk(k: Array, at: Vector2, h: float, grow: float, col: Color) -> void:
	var i: int = k[2]
	var box: Vector2 = d.stake.size * Vector2(1.0, _wood.scale[i]) * k[6]
	var c := posmod(i * 2 + k[8], d.posts.size())
	var piece := d.posts[c]
	var tex := d.stake.tex.get_size()
	var per := box.x / (piece.size.x * tex.x)  # 그림 1px이 화면 몇 px인가: 가로세로 비율 그대로
	var seen := box.y * minf(h, 1.0) + grow
	var y := -seen - maxf(h - 1.0, 0.0) * box.y * 0.45
	var bottom := y + seen
	var xf := Transform2D(k[4], at)
	var turn: bool = (i + k[8]) % 2 == 1  # 같은 끝이 되풀이돼 보이지 않게 좌우를 바꾼다
	var neck := lerpf(piece.position.y, piece.end.y, d.shoulder[c])
	var from := Vector4(piece.position.y, neck, TIP, 1.0)  # 그림의 위 → 아래, 폭 몫 위 → 아래
	var src := piece
	var part := 0
	while y < bottom - 0.5:
		var fades := bottom - y <= FADE + 0.5
		var long := absf(from.y - from.x) * tex.y * per
		var cut := minf(long, bottom - y if fades else bottom - FADE - y)
		var t := cut / long
		var end := lerpf(from.x, from.y, t)
		_wood.slab(xf, Rect2(-box.x * 0.5 - grow, y, box.x + grow * 2.0, cut),
			Rect2(src.end.x if turn else src.position.x, from.x, -src.size.x if turn else src.size.x, end - from.x),
			_shade(col, bottom - y), _shade(col, bottom - y - cut), Vector2(from.z, lerpf(from.z, from.w, t)))
		y += cut
		if cut < long - 0.01:
			from = Vector4(end, from.y, lerpf(from.z, from.w, t), from.w)
			continue
		part += 1
		if part == 1:
			from = Vector4(neck, piece.end.y, 1.0, 1.0)
		else:  # 몸통 조각을 위아래로 되비추며
			src = d.trunk
			from = Vector4(src.end.y, src.position.y, 1.0, 1.0) if part % 2 == 0 else Vector4(src.position.y, src.end.y, 1.0, 1.0)


## 밑에서 up px 위의 색.
func _shade(col: Color, up: float) -> Color:
	var k := 1.0 - smoothstep(0.0, FADE * 3.0, up)
	return Color(col.r * lerpf(1.0, 0.4, k), col.g * lerpf(1.0, 0.36, k), col.b * lerpf(1.0, 0.34, k), col.a * smoothstep(0.0, FADE, up))


## 말뚝 사이로 찌르고 나온 군사와 창, 나오고 들어가는 동안은 그 위로 등 쪽 말뚝을 다시 덮는다.
func _stab(u: float, low: bool, bodies: Array[Rect2]) -> void:
	_men.open()
	_wood.open()
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	var cols := PackedColorArray()
	var idx := PackedInt32Array()
	for m: Array in men:
		var out := stab_out(m, u)
		if out <= 0.02:
			continue
		var n: int = m[4]
		var at: Vector2 = pin(n) + m[0]  # 가리는 말뚝과 같은 땅에
		reds.squat(MEN_KEY + m[5], at, d.men.size.y * 0.5)
		if spear_under(m, at, bodies) != low:
			continue
		var side: float = m[1]
		var way := Vector2(side * cos(m[2]), sin(m[2]))
		var feet := at - way * d.stab_back * (1.0 - out)
		var col := Color(1, 1, 1, smoothstep(0.0, 0.3, out) if u > d.stab.z else 1.0)
		var frame := 0 if out < 0.45 else (1 if u < 0.1 else 2)
		if u > d.stab.z and out < 0.7:
			frame = 3
		var s := d.men.size * _men.scale[m[5] % d.men.count]
		var xf := Transform2D(m[2] * 0.6 * side, Vector2(side, 1.0), 0.0, feet)
		_men.quad(d.men.first_cell + frame, xf, Rect2(-d.men.foot * s, s), col)
		var hand := xf * ((Vector2(d.grip.x, d.grip.y) - d.men.foot) * s)
		_spear(pts, uvs, cols, idx, hand + way * d.spear_size.y * d.grip.z, way, side, col)
		var post: Vector2 = pin(n) + stakes[n][0]
		if out < 0.6 and _under(n, post, bodies) == low:  # 나오는 동안만 가린다 — 다 나오면 군사가 앞에
			_post(n, post, out_of_ground(stakes[n], u) * reds.now(n))
	show.stamps += _men.flush(show._cv)
	if not idx.is_empty():
		RenderingServer.canvas_item_add_triangle_array(show._cv.get_canvas_item(), idx, pts, cols, uvs, PackedInt32Array(), PackedFloat32Array(), d.spear.get_rid())
	show.stamps += _wood.flush(show._cv)


## 창 한 자루: 그림 속 비스듬한 창을 그 결대로 잘라 (촉 끝 → 자루 끝) way 쪽으로 눕힌다. 술은 아래로.
func _spear(pts: PackedVector2Array, uvs: PackedVector2Array, cols: PackedColorArray, idx: PackedInt32Array, tip: Vector2, way: Vector2, side: float, col: Color) -> void:
	var tex := d.spear.get_size()
	var a := d.spear_uv[0] * tex
	var b := d.spear_uv[1] * tex
	var nn := (b - a).normalized().rotated(-PI * 0.5)
	var wide := d.spear_size.x / (d.spear_side.x + d.spear_side.y)
	var down := way.rotated(PI * 0.5 * side)  # 화면 아래쪽
	var butt := tip - way * d.spear_size.y
	var o := pts.size()
	pts.append_array([tip - down * d.spear_side.x * wide, tip + down * d.spear_side.y * wide, butt + down * d.spear_side.y * wide, butt - down * d.spear_side.x * wide])
	uvs.append_array([(a - nn * d.spear_side.x) / tex, (a + nn * d.spear_side.y) / tex, (b + nn * d.spear_side.y) / tex, (b - nn * d.spear_side.x) / tex])
	cols.append_array([col, col, col, col])
	idx.append_array([o, o + 1, o + 2, o, o + 2, o + 3])


## 말뚝이 뚫고 나온 자리에서 흙덩이가 위로 튀었다 떨어진다 (말뚝마다 크기·기울기가 다르게).
func _spurt(k: Array, at: Vector2, age: float) -> void:
	var t := age / d.soil_life
	if t >= 1.0:
		return
	var i: int = k[2]
	var box: Vector2 = d.soil.size * k[6] * (0.6 + 0.5 * fposmod(i * 0.618, 1.0))
	var col := Color(d.soil_color, d.soil_color.a * (1.0 - t * t))
	_soil.quad(int(t * d.soil.frames), Transform2D(k[4], Vector2(-1.0 if i % 2 else 1.0, 1.0), 0.0, at), Rect2(-d.soil.foot * box, box), col)


## 박히는 자리와 가라앉는 자리마다 흙먼지 한 덩이.
func _dust() -> void:
	var a: AllyShowData = show.data
	for n in stakes.size():
		var k: Array = stakes[n]
		var i: int = k[2]
		var age: float = show.u - k[1] - k[3] * 0.5
		var small := 1.0
		if show.u > k[5]:
			age = show.u - k[5]
			small = 0.6
		if age < 0.0 or age > d.dust_life:
			continue
		var t := age / d.dust_life
		var s := d.dust * _size.x * _wood.scale[i] * (0.5 + 0.7 * t) * small
		show._stamp(a.puff_region, pin(n) + k[0] + Vector2(0, -6.0 - 14.0 * t), i * 2.4, Vector2(s, s * 0.6), Color(d.dust_color, d.dust_color.a * (1.0 - t)), false)
