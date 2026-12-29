class_name AllyBows
extends AllyBowsGround
## 뱃머리 포격의 그리기 (AllyBowsData): 배·그림자, 땅을 긁는 먼지, 포구 불·연기, 닿은 자리의 널조각·먼지. 판정과 무관 — AllyShow의 u와 화면을 읽기만 한다.
## 자리·물러남은 AllyBowsGround.
## 배·먼지·흰 연기·닿은 자리는 몸 층(적·영웅 아래, front면 배 뒤의 졸병을 가리게 바로 위 층), 포구 불·먹 연기는 위 층 (영웅·적장 둘레와 붉은 예고 위는 아래 층).

const FRONT_Z := 1  ## 앞에 그리는 배의 층, 그 위로 올리는 적은 하나 위
const MAN := Vector2(45.0, 130.0)  ## 몸 반폭·키
const HERO: Array[Vector2] = [Vector2(-40, 0), Vector2(40, 0), Vector2(-40, -60), Vector2(40, -60), Vector2(-28, -125), Vector2(28, -125)]  ## 배가 영웅을 덮지 않게 보는 자리 px


## 배를 졸병 앞에 그리는 층 (AllyBowsData.front). 장면이 도는 동안만 다시 그리고, 끝나면 올려 둔 적을 내려놓는다.
class Deck extends Node2D:
	var bows: WeakRef
	var _lit := false

	func _process(_delta: float) -> void:
		var b := bows.get_ref() as AllyBows
		var on: bool = b != null and b.show.active()
		if on or _lit:
			queue_redraw()
		if b and _lit and not on:
			b.settle()
		_lit = on

	func _exit_tree() -> void:
		var b := bows.get_ref() as AllyBows
		if b:
			b.settle()

	func _draw() -> void:
		var b := bows.get_ref() as AllyBows
		if b and b.show.active():
			b.paint_front(self)


## 크기·비킴을 하나하나 다르게 (고른 줄무늬로 보이지 않게).
const UNEVEN: Array[float] = [1.0, 0.85, 1.18, 0.78, 1.1, 0.72, 1.2, 0.9]

var reds: SetPieceReds
## 닿은 자리 [자리, 닿는 때, 크기 px].
var bursts: Array = []
var _q := QuadBatch.new()
var _sorted: Array = []  # [때, 화면]: 한 때에 한 번만 정한다
var _fronts := PackedByteArray()
var _boxes: Array[Rect2] = []
var _ups: Array = []  # 배에 걸친 적 가운데 가리면 안 되는 것 [적, 몸]
var _raised: Dictionary = {}  # 배 위로 올린 적 instance id → 예전 z
var _marks: Dictionary = {}  # 배가 물러나며 긁은 먼지의 자리 (한 번 정하면 그대로)


func _init(owner_show: Node2D, data: AllyBowsData, red_look: SetPieceReds) -> void:
	show = owner_show
	d = data
	reds = red_look
	_fronts.resize(d.count())
	if d.front:
		var deck := Deck.new()
		deck.name = "Deck"
		deck.bows = weakref(self)
		deck.z_as_relative = false
		deck.z_index = FRONT_Z
		show.add_child(deck)


func reset(now: Rect2, warn_time: float) -> void:
	settle()
	_sorted.clear()
	bursts.clear()
	_marks.clear()
	moor(now, warn_time)


## 뱃머리 끝의 자리·그림 크기 (AllyBowsData).
static func tip_at(b: AllyBowsData, i: int, u: float, warn_time: float, size: Vector2) -> Vector2:
	return b.tip_at(i, u, warn_time, size)


static func size_of(b: AllyBowsData, i: int, size: Vector2) -> Vector2:
	return b.size_of(i, size)


## 배 i를 졸병 앞에 그리나 (_sort가 한 때에 한 번 정한다).
func in_front(i: int) -> bool:
	if not d.front:
		return false
	_sort()
	return _fronts[i] == 1


## 배마다 앞·아래를 정한다. 아래로 가는 때: 필살 예고 동안, 영웅이나 영웅과 겹친 적장이 배에 걸쳤을 때, 배에 붉은 예고가 걸칠 때.
func _sort() -> void:
	if _sorted == [show.u, view]:
		return
	_sorted = [show.u, view]
	var host: Node = show.ev.host
	var at: Variant = host.player if host else null
	var hero := _man((at as Node2D).global_position) if is_instance_valid(at) else Rect2()
	_boxes.clear()
	_ups.clear()
	for i in d.count():
		_boxes.append(picture(i))
		_fronts[i] = 0 if reds.big or _hero_on(i, HERO) or reds.box_on_red(_boxes[i].intersection(view)) else 1
	for n in show.get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or e.data == null:
			continue
		var lead := e.data.is_boss or CommanderBrain.is_commander(e)
		var man := SetPieceReds.body_of(e).grow_individual(MAN.x, 0.0, MAN.x, 0.0) if lead else _man(e.global_position)
		if not _boxes.any(func(b: Rect2) -> bool: return b.intersects(man)) or not lead and _boxes.any(func(b: Rect2) -> bool: return b.has_point(e.global_position)):
			continue
		_ups.append([e, man])
		if man.intersects(hero):  # 영웅 위로 올릴 수는 없다: 배가 내려간다
			for i in d.count():
				if _boxes[i].intersects(man):
					_fronts[i] = 0


## 배 i의 그림이 지금 덮는 화면 칸.
func picture(i: int) -> Rect2:
	if when(i, show.u) >= d.leave.y or shown(i, show.u) <= 0.0:
		return Rect2(Vector2(1e7, 1e7), Vector2.ZERO)  # 떠난 배
	var size := size_at(i)
	return frame(i, show.u, 0.0) * Rect2(-size * Vector2(1.0, 0.5), size)


static func _man(at: Vector2) -> Rect2:
	return Rect2(at.x - MAN.x, at.y - MAN.y, MAN.x * 2.0, MAN.y)


## 앞에 그린 배에 가리면 안 되는 적을 배 위 층으로 올린다: 적장·우두머리는 늘, 졸병은 발이 배 그림 밖(배 앞)일 때.
func _raise() -> void:
	_sort()
	var now := {}
	for one: Array in _ups:
		var e := MetaRef.valid(one[0]) as Enemy
		if e == null:  # 두 그림 사이에 치워진 적
			continue
		var man: Rect2 = one[1]
		if not range(d.count()).any(func(i: int) -> bool: return _fronts[i] == 1 and _boxes[i].intersects(man)):
			continue
		var id := e.get_instance_id()
		now[id] = true
		if not _raised.has(id) and e.z_index <= FRONT_Z:
			_raised[id] = e.z_index
			e.z_index = FRONT_Z + 1
	for id: int in _raised.keys():
		if not now.has(id):
			_lower(id)


## 쓰러지기 앞서 제 층으로 (뜬 몸이 올린 층을 제 층으로 기억하지 않게).
func let_go(e: Enemy) -> void:
	if _raised.has(e.get_instance_id()):
		_lower(e.get_instance_id())


func _lower(id: int) -> void:
	var e := instance_from_id(id) as Enemy
	if e and e.z_index == FRONT_Z + 1:
		e.z_index = _raised[id]
	_raised.erase(id)


## 올려 둔 적을 모두 제 층으로.
func settle() -> void:
	for id: int in _raised.keys():
		_lower(id)


## 졸병 앞 층의 그리기: 배 → 먼지 → 흰 연기.
func paint_front(cv: Node2D) -> void:
	follow(show.view_now())
	reds.look()
	_raise()
	var was: Node2D = show._cv
	show._cv = cv
	ships(true)
	ground(true)
	smokes(true)
	show._cv = was


## 배: 위에 선 배부터 그려 아래 배가 앞에 온다. 배마다 밑에 붙은 그림자 → 몸. 온 배가 그리기 한 번.
func ships(front: bool = false) -> void:
	var u: float = show.u
	if u >= d.leave.y:
		return
	var order := range(d.count())
	order.sort_custom(func(a: int, b: int) -> bool: return d.at[a].y < d.at[b].y)
	_q.open()
	for i: int in order:
		if in_front(i) != front or when(i, u) >= d.leave.y:
			continue
		var size := size_at(i)
		var box := Rect2(-size * Vector2(1.0, 0.5), size)
		var xf := frame(i, u, kick_of(i, u))
		var veil := Color(1, 1, 1, shown(i, u))
		for drop in d.shadow_drop:
			_q.add(xf.translated(Vector2(0, size.y * drop)), box, Rect2(0, 0, 1, 1), d.shadow * veil)
		_q.add(xf, box, Rect2(0, 0, 1, 1), d.wood * veil)
	show.stamps += _q.flush(show._cv, d.tex)


## 밑동이 땅을 긁는 먼지: 들어와 멎을 때까지와 빠지기 시작할 때, 닿은 자리에서 배가 가는 쪽으로 낮게.
func ground(front: bool = false) -> void:
	var u: float = show.u
	var c := d.keel.size()
	_q.open()
	for i in d.count():
		if in_front(i) != front:
			continue
		var size := size_at(i)
		for k in c * 4:
			var leaving := k >= c * 3
			var born := _left[i] + 0.05 * (k - c * 3) if leaving else d.late[i] - warn + d.push_time * (0.15 + 0.06 * k)
			var t := (u - born) / d.dust.z
			if t < 0.0 or t >= 1.0:
				continue
			var q := UNEVEN[(k * 3 + i) % UNEVEN.size()]
			var key := i * 100 + k
			if not _marks.has(key):
				_marks[key] = frame(i, born, 0.0) * ((d.keel[k % c] - Vector2(1.0, 0.5)) * size)
			var at: Vector2 = _marks[key]
			var way := Vector2(d.side[i] if leaving else -d.side[i], 0.42 - 0.5 * q * (k % 2))
			_dust(at, way, Vector2(d.dust.x * (0.35 + 0.65 * sqrt(t)), d.dust.y * (0.6 + 0.4 * t)) * q, t, k % 3 == 0)
	show.stamps += _q.flush(show._cv, d.dust_tex)


## 흙먼지 획 하나: 굵은 뿌리가 at에, 끝은 way로 흩어진다.
func _dust(at: Vector2, way: Vector2, size: Vector2, t: float, flip: bool) -> void:
	var box := Rect2(Vector2(-0.12 * size.x + 30.0 * t, -0.5 * size.y), size)
	_q.add(Transform2D(way.angle(), at), box, Rect2(0, 1, 1, -1) if flip else Rect2(0, 0, 1, 1), Color(d.dust_color, d.dust_color.a * (1.0 - t * t)))


## 흰 포연: 포구에서 앞으로 두 덩이가 부풀며 밀려 나가고, 아래쪽부터 풀려 걷힌다.
func smokes(front: bool = false) -> void:
	_q.open()
	for j in shots.size():
		var s: Array = shots[j]
		var age: float = show.u - s[2]
		if age < 0.0 or age > d.smoke_life or late_shot(s) or in_front(s[0]) != front:
			continue
		var out := float(-d.side[s[0]])
		var q: float = UNEVEN[(j * 3) % UNEVEN.size()] * s[4]
		var from := muzzle(s, s[2])
		var push := 1.0 - pow(1.0 - minf(age / 0.35, 1.0), 2.0)
		_cloud(from + Vector2(out * (18.0 + 40.0 * push * q), -10.0 - 16.0 * push), d.smoke_size * q, age, float(j), shown(s[0], show.u))
		_cloud(from + Vector2(out * (62.0 + 72.0 * push * q), -24.0 - 30.0 * push), d.smoke_size * 0.62 * q, age - 0.05, float(j + 5), shown(s[0], show.u))
	show.stamps += _q.flush(show._cv, show.data.atlas)


func _cloud(at: Vector2, size: float, age: float, seed: float, veil: float) -> void:
	if age < 0.0:
		return
	var a: AllyShowData = show.data
	var t := age / d.smoke_life
	var s := size * (0.55 + 0.45 * (1.0 - pow(1.0 - minf(t * 3.0, 1.0), 2.0)) + 0.25 * t)
	var c := Color(d.smoke_color, d.smoke_color.a * pow(maxf(1.0 - t, 0.0), 1.2) * veil)
	_puff(a.puff_region, at, seed * AllyShow.GOLDEN, s, c, t)
	_puff(d.smoke_core, at - Vector2(0, s * 0.03), seed * 1.3, s * 0.72, c, t)  # 먹빛 속을 흰 덩이로


## 연기 한 덩이: 화면 아래쪽 모서리가 먼저 풀린다.
func _puff(region: Rect2, at: Vector2, ang: float, s: float, c: Color, t: float) -> void:
	var tex: Vector2 = show.data.atlas.get_size()
	_q.add(Transform2D(ang, at), Rect2(-Vector2(s, s) * 0.5, Vector2(s, s)), Rect2(region.position / tex, region.size / tex), c)
	for k in range(_q.pts.size() - 4, _q.pts.size()):
		var low := clampf((_q.pts[k].y - at.y) / s + 0.5, 0.0, 1.0)  # 0 위 ~ 1 아래
		_q.cols[k].a *= 1.0 - low * smoothstep(0.0, 0.55, t)


## 포구 불과 먹 연기. low = 몸 아래 층에 그릴 것: 영웅·적장 둘레, 붉은 예고 위, 필살 예고 동안은 모두.
func guns(low: bool) -> void:
	if reds.big and not low:
		return
	var bodies := reds.leads()
	var now: float = show.u
	_q.open()
	for j in shots.size():
		var s: Array = shots[j]
		var age: float = now - s[2]
		if age < 0.0 or age > maxf(d.soot.z + 0.05, d.flame_life) or late_shot(s):
			continue
		var from := muzzle(s, now)
		if (reds.big or SetPieceReds.near_lead(from, bodies, d.hero_clear, d.hero_clear) or reds.on_red(from, d.hero_clear)) != low:
			continue
		var out := (frame(s[0], now, 0.0).basis_xform(d.barrel).normalized()).lerp(((s[3] as Vector2) - from).normalized(), d.flame_way).normalized()
		_soot(from, out, age, j, s[4], shown(s[0], now))
		_flame(from, out, age, j, s[4], shown(s[0], now))
	show.stamps += _q.flush(show._cv, d.flame_tex)


## 포구 불: 가는 뿌리가 포구 구멍에 붙은 채 짧고 굵게 한 번 터지고, 그 자리를 연기가 잇는다.
func _flame(at: Vector2, dir: Vector2, age: float, j: int, big: float, veil: float) -> void:
	if age >= d.flame_life:
		return
	var t := age / d.flame_life
	var size := d.flame_size * UNEVEN[(j * 3 + 1) % UNEVEN.size()] * big * Vector2(0.6 + 0.5 * minf(t * 3.0, 1.0), 0.75 + 0.35 * minf(t * 3.0, 1.0) - 0.4 * t * t)
	var flip := j % 2 == 0
	var root := 1.0 - d.flame_root if flip else d.flame_root
	var uv := d.flame_uv
	if flip:
		uv = Rect2(uv.position.x, uv.end.y, uv.size.x, -uv.size.y)
	_q.add(Transform2D(dir.angle(), at), Rect2(Vector2(0, -root * size.y), size), uv, Color(1, 1, 1, (1.0 - t * t * t) * veil))


func _soot(at: Vector2, dir: Vector2, age: float, j: int, big: float, veil: float) -> void:
	var t := (age - 0.05) / d.soot.z
	if t <= 0.0 or t >= 1.0:
		return
	var s := lerpf(d.soot.x, d.soot.y, 1.0 - pow(1.0 - t, 2.0)) * UNEVEN[(j * 5) % UNEVEN.size()] * big
	show._stamp(show.data.puff_region, at + dir * (16.0 + 34.0 * t) - Vector2(0, 26.0 * t), j * AllyShow.GOLDEN, Vector2(s, s * 0.85), Color(d.soot_color, d.soot_color.a * (1.0 - t) * veil), false)


## 널조각 낱장 번호 (-1 = 없음).
static func chip_cell(b: AllyBowsData, age: float) -> int:
	var f := floori(age / maxf(b.chip_frame, 0.001))
	return f if age >= 0.0 and f < 6 else -1


## 포탄이 닿은 자리: 낮은 연기 → 부채로 튀는 흙먼지 → 널조각. 그림마다 그리기 한 번. 붉은 예고 위에서는 작아진다.
func hits() -> void:
	var u: float = show.u
	var live: Array = []
	for n in bursts.size():
		var age: float = u - bursts[n][1]
		if bursts[n][2] > 0.0 and age >= 0.0 and age < maxf(d.chip_frame * 6.0, maxf(d.burst_smoke.y, d.burst_dust.z)):
			live.append([n, bursts[n][0], age, bursts[n][2] * reds.squat(n, bursts[n][0], bursts[n][2] * 0.6)])
	if live.is_empty():
		return
	_q.open()
	for b: Array in live:
		var t: float = b[2] / d.burst_smoke.y
		if t < 1.0:
			var s: float = b[3] * d.burst_smoke.x * (0.6 + 0.6 * sqrt(t))
			_puff(show.data.puff_region, b[1] - Vector2(0, s * (0.12 + 0.3 * t)), b[0] * AllyShow.GOLDEN, s, Color(d.smoke_color, d.smoke_color.a * pow(1.0 - t, 1.2)), t)
	show.stamps += _q.flush(show._cv, show.data.atlas)
	_q.open()
	for b: Array in live:
		var t: float = b[2] / d.burst_dust.z
		for k in d.burst_fan.size() if t < 1.0 else 0:
			var q := UNEVEN[(k * 3 + int(b[0])) % UNEVEN.size()]
			var ang := deg_to_rad(d.burst_fan[k] + (q - 0.95) * 40.0)
			_dust(b[1], Vector2.from_angle(ang), Vector2(d.burst_dust.x * (0.4 + 0.6 * sqrt(t)), d.burst_dust.y) * b[3] * q, t, k % 2 == 0)
	show.stamps += _q.flush(show._cv, d.dust_tex)
	_q.open()
	for b: Array in live:
		var f := chip_cell(d, b[2])
		if f >= 0:
			var flip := int(b[0]) % 2 == 0
			_q.add(Transform2D(0.0, b[1]), Rect2(Vector2(-0.5, -0.86) * b[3], Vector2(b[3], b[3])), Rect2((f % 3 + int(flip)) / 3.0, (f / 3) * 0.5, -1.0 / 3.0 if flip else 1.0 / 3.0, 0.5), Color.WHITE)
	show.stamps += _q.flush(show._cv, d.chip_tex)


## 포탄: 포구를 떠나 flight초 뒤 to에 닿는다 (나는 동안만).
func shell(from: Vector2, to: Vector2, age: float, flight: float, arc: float) -> void:
	var p := age / maxf(flight, 0.01)
	if p < 0.0 or p >= 1.0:
		return
	var a: AllyShowData = show.data
	var dir := AllyShowPlan.arc_dir(from, to, p, a.arc_height * arc)
	var at := AllyShowPlan.arc_point(from, to, p, a.arc_height * arc)
	show._stamp(a.trail_region, at - dir * a.trail_length * 0.5, dir.angle(), Vector2(a.trail_length, a.trail_width), a.trail_color, false)
	show._stamp(a.shot_region, at, dir.angle(), a.shot_size, a.shot_color, false)
