class_name AllyBows
extends RefCounted
## 뱃머리 포격의 그리기 (AllyBowsData): 배·그림자, 땅을 긁는 먼지, 포구 불·연기, 닿은 자리의 널조각·먼지. 판정과 무관 — AllyShow의 u와 화면을 읽기만 한다.
## 배는 저마다 들어오기 시작한 때의 화면으로 자리를 한 번 정하고 그 뒤로는 땅에 붙는다 (follow, 12-29 사용자 "카메라 이동하면 둥둥 떠다녀서"). 물러날 때만 지금 화면 밖까지 더 물러난다.
## 배·먼지·흰 연기·닿은 자리는 몸 층(적·영웅 아래), 포구 불·먹 연기는 위 층 (영웅·적장 둘레와 붉은 예고 위는 아래 층).

const CLEAR := 40.0  ## 물러난 배가 화면 밖으로 더 나가는 px (기운 뱃머리 몫)
const BACK_IN := 30.0  ## 스러지는 뒤쪽이 화면 안으로 이만큼 들어오면 지나쳐 간 것
const FADE := 0.4  ## 뒤쪽이 보이는 배는 끌려 나가며 이 시간(초)에 옅어진다
const BODY: Array[Vector2] = [Vector2(-22, 0), Vector2(22, 0), Vector2(-22, -45), Vector2(22, -45), Vector2(0, -90)]  ## 영웅의 발·허리·머리 자리 px
const FAR := 450.0  ## 물러날 때 더 갈 수 있는 px. 영웅이 이보다 멀리 배를 지나쳐 갔으면 화면을 가로질러 쫓지 않고 옅어지며 떠난다
## 크기·비킴을 하나하나 다르게 (고른 줄무늬로 보이지 않게).
const UNEVEN: Array[float] = [1.0, 0.85, 1.18, 0.78, 1.1, 0.72, 1.2, 0.9]

var show: Node2D
var d: AllyBowsData
var reds: SetPieceReds
var view := Rect2()
var warn := 1.5
## 쏜 포 [배, 포구 번호, 쏘는 때, 과녁, 크기 몫].
var shots: Array = []
## 닿은 자리 [자리, 닿는 때, 크기 px].
var bursts: Array = []
var _q := QuadBatch.new()
var _hulls: Array[Transform2D] = []  # 땅의 자리 → 배마다 그림 몫 (배 자리가 새로 정해질 때만 다시)
var _hulls_at := Rect2()
var _homes: Dictionary = {}  # 배 번호 → 들어오기 시작한 때의 화면 (그 뒤로 안 바뀐다)
var _away := PackedFloat32Array()  # 배마다 물러날 때 더 가는 거리 px (늘기만 한다)
var _left := PackedFloat32Array()  # 배마다 물러나기 시작한 때 (영웅이 올라오거나 지나쳐 가면 앞당겨진다)
var _bare: Dictionary = {}  # 배 번호 → 물러나기 시작할 때 스러지는 뒤쪽이 보였나 (끌려 나가며 옅어진다)
var _faint := PackedFloat32Array()  # 배마다 옅어지며 떠나는 몫 (0~1, 늘기만 한다)
var _marks: Dictionary = {}  # 배가 물러나며 긁은 먼지의 자리 (한 번 정하면 그대로)


func _init(owner_show: Node2D, data: AllyBowsData, red_look: SetPieceReds) -> void:
	show = owner_show
	d = data
	reds = red_look


func reset(now: Rect2, warn_time: float) -> void:
	view = now
	warn = warn_time
	shots.clear()
	bursts.clear()
	_homes.clear()
	_hulls.clear()
	_marks.clear()
	_bare.clear()
	_away.resize(d.count())
	_away.fill(0.0)
	_faint.resize(d.count())
	_faint.fill(0.0)
	_left.resize(d.count())
	_left.fill(d.leave.x)


## 그리기 앞에 한 번: 지금 화면. 막 들어오는 배는 여기서 땅에 자리를 잡고, 물러나는 배는 지금 화면 밖까지 갈 거리를 잰다.
func follow(now: Rect2) -> void:
	view = now
	for i in d.count():
		if not _homes.has(i) and show.u + warn >= d.late[i]:
			_homes[i] = now
			_hulls.clear()
		if show.u < _left[i] and show.u >= _done(i) and (_hero_on(i) or _back_shows(i)):
			_left[i] = show.u
			_hulls.clear()
		if show.u >= _left[i] and not _bare.has(i):
			_bare[i] = _left[i] < d.leave.x or _back_shows(i)
		if show.u > _left[i] and not _bare[i]:
			var tip := _stand(i, d.leave.y, 0.0).origin.x
			var side := float(d.side[i])
			var edge := now.end.x if side > 0.0 else now.position.x
			var past := (now.position.x if side > 0.0 else now.end.x)
			var need := (edge - tip) * side + CLEAR
			_faint[i] = maxf(_faint[i], smoothstep(FAR - 150.0, FAR, need))
			if (tip + side * size_at(i).x - past) * side > 0.0:  # 영웅이 배를 다 지나쳐 가 배가 화면 반대쪽에 있으면 그대로
				_away[i] = maxf(_away[i], minf(need, FAR))


## 배 i가 제 포를 다 쏘고 되밀림도 끝난 때.
func _done(i: int) -> float:
	var last := d.late[i] + d.push_time - warn
	for s: Array in shots:
		if s[0] == i:
			last = maxf(last, s[2] + d.recoil.y)
	return last


## 영웅의 몸이 뱃머리 그림에 걸쳤나 (스러지는 뒤쪽은 뺀다).
func _hero_on(i: int) -> bool:
	var host: Node = show.ev.host
	var hero := MetaRef.valid(host.player) as Node2D if host else null
	if hero == null:
		return false
	var hull := (frame(i, show.u, 0.0) * Transform2D(0.0, size_at(i), 0.0, Vector2.ZERO)).affine_inverse()
	for p: Vector2 in BODY:
		if _on_hull(hull * (hero.global_position + p)):
			return true
	return false


## 그림 몫의 자리 q(뱃머리 끝 가운데가 0)가 배의 온전한 몸 위인가 (기운 틀의 빈 모서리는 뺀다).
func _on_hull(q: Vector2) -> bool:
	return q.x > -d.solid and q.x < -0.03 and q.y > -0.28 and q.y < 0.47


## 영웅이 배를 지나쳐 달려 스러지는 뒤쪽이 화면에 들어왔나.
func _back_shows(i: int) -> bool:
	var size := size_at(i)
	var back := frame(i, show.u, 0.0) * Vector2(-size.x * d.solid, 0.0)
	return view.grow(-BACK_IN).has_point(Vector2(back.x, clampf(back.y, view.position.y + BACK_IN, view.end.y - BACK_IN - 1.0))) and view.intersects(Rect2(back - size * 0.5, size))


## 배 i의 때: 일찍 물러난 배는 물러나는 만큼 앞서 간다.
func when(i: int, u: float) -> float:
	return u if u <= _left[i] else u - _left[i] + d.leave.x


## 배 i가 자리 잡은 화면 (아직이면 지금 화면).
func home(i: int) -> Rect2:
	return _homes.get(i, view)


func size_at(i: int) -> Vector2:
	return size_of(d, i, home(i).size)


## 들어온 몫: 0 = 화면 밖, 1 = 제자리. 끝에서 앞으로 밀렸다 선다 (1을 조금 넘었다 돌아옴). 물러날 때는 천천히 떼어져 빨라진다.
static func pushed(b: AllyBowsData, i: int, u: float, warn_time: float) -> float:
	var t := clampf((u + warn_time - b.late[i]) / maxf(b.push_time, 0.01), 0.0, 1.0) - 1.0
	var out := 1.0 + (b.push_over + 1.0) * t * t * t + b.push_over * t * t
	return out - 1.15 * pow(clampf((u - b.leave.x) / maxf(b.leave.y - b.leave.x, 0.01), 0.0, 1.0), 2.0)


## 뱃머리 끝의 자리 (화면 가운데 기준 px, 그림의 오른쪽 변 가운데 높이).
static func tip_at(b: AllyBowsData, i: int, u: float, warn_time: float, size: Vector2) -> Vector2:
	return Vector2(b.side[i] * (0.5 - b.at[i].x * pushed(b, i, u, warn_time)), b.at[i].y) * size


## 큰 기술 단추를 켠 설정에서 오른쪽 배들이 단추 뒤에 가리지 않게 (크기 몫, 붙잡는 위 끝의 화면 높이 몫). 끄면 크기 몫 1.
static func right_fit(b: AllyBowsData, screen_h: float) -> Vector2:
	if not GameSettings.skill_button_enabled:
		return Vector2.ONE
	var top := 1.0
	var low := 0.0
	for i in b.count():
		if b.side[i] > 0:
			var half := b.tall * b.scale[i] * 0.5
			top = minf(top, 0.5 + b.at[i].y - half)
			low = maxf(low, 0.5 + b.at[i].y + half + 0.03)  # 기운 밑동 몫
	return Vector2(BigButtonRoom.fit(top, low, screen_h), top)


## 뱃머리 그림의 크기 (px).
static func size_of(b: AllyBowsData, i: int, size: Vector2) -> Vector2:
	var high := b.tall * b.scale[i] * size.y
	return Vector2(high * b.tex.get_width() / b.tex.get_height(), high)


## 배 i의 그림이 놓이는 틀: 원점 = 뱃머리 끝, x = 뱃머리 쪽 (왼쪽 배는 +x, 오른쪽 배는 거울).
func frame(i: int, u: float, kick: float) -> Transform2D:
	u = when(i, u)
	var out := clampf((u - d.leave.x) / maxf(d.leave.y - d.leave.x, 0.01), 0.0, 1.0)
	return _stand(i, u, kick).translated(Vector2(d.side[i] * _away[i] * out * out, 0.0))


## 배 i의 진하기: 뒤쪽이 보이는 배와 화면 밖까지 물러날 수 없는 배만 떠나며 옅어진다.
func shown(i: int, u: float) -> float:
	if _bare.get(i, false):
		return 1.0 - smoothstep(0.0, minf(FADE, d.leave.y - d.leave.x), u - _left[i])
	return 1.0 - _faint[i] * smoothstep(0.35, 1.0, (when(i, u) - d.leave.x) / maxf(d.leave.y - d.leave.x, 0.01))


func _stand(i: int, u: float, kick: float) -> Transform2D:
	var at_home := home(i)
	var over := maxf(pushed(d, i, u, warn) - 1.0, 0.0)  # 밀렸다 서는 동안 숙는다
	var ang := deg_to_rad(d.tilt_deg + d.lean[i] + d.dip_deg * minf(over * 14.0, 1.0) - d.recoil.z * kick)
	var at := at_home.get_center() + tip_at(d, i, u, warn, at_home.size) + Vector2(d.side[i] * d.recoil.x * kick, 0.0)
	var xf := Transform2D(0.0, Vector2(-d.side[i], 1.0), 0.0, at) * Transform2D(ang, Vector2.ZERO)
	var fit := right_fit(d, show.get_viewport_rect().size.y) if d.side[i] > 0 else Vector2.ONE
	if fit.x >= 1.0:
		return xf
	var pin := at_home.position + at_home.size * Vector2(1.0, fit.y)  # 오른쪽 가장자리·맨 윗배의 위 끝을 붙잡고 묶음째 줄인다
	return Transform2D(0.0, Vector2.ONE * fit.x, 0.0, pin) * Transform2D(0.0, -pin) * xf


## 다 들어와 선 배의 몸이 덮는 자리인가 (우리 배 위에 불을 피우지 않게).
func covers(p: Vector2) -> bool:
	if _hulls.is_empty() or _homes.size() < d.count() and _hulls_at != view:
		_hulls.clear()
		_hulls_at = view
		for i in d.count():
			if _left[i] < d.leave.x:
				continue  # 먼저 떠난 배
			_hulls.append((frame(i, d.leave.x, 0.0) * Transform2D(0.0, size_at(i), 0.0, Vector2.ZERO)).affine_inverse())
	for h in _hulls:
		if _on_hull(h * p):
			return true
	return false


## 쏜 뒤 밀린 몫 (1 → 0): 확 밀리고 천천히 돌아온다.
func kick_of(i: int, u: float) -> float:
	var kick := 0.0
	for s: Array in shots:
		var age: float = u - s[2]
		if s[0] == i and age >= 0.0:
			kick = maxf(kick, minf(age / 0.03, 1.0) * pow(maxf(1.0 - age / maxf(d.recoil.y, 0.01), 0.0), 1.6) * minf(s[4], 1.0))
	return kick


## 때 u에 포구 구멍이 있는 자리 (배와 같이 밀린다).
func muzzle(s: Array, u: float) -> Vector2:
	return frame(s[0], u, kick_of(s[0], u)) * ((d.guns[s[1] % d.guns.size()] - Vector2(1.0, 0.5)) * size_at(s[0]))


## 배: 위에 선 배부터 그려 아래 배가 앞에 온다. 배마다 밑에 붙은 그림자 → 몸. 온 배가 그리기 한 번.
func ships() -> void:
	var u: float = show.u
	if u >= d.leave.y:
		return
	var order := range(d.count())
	order.sort_custom(func(a: int, b: int) -> bool: return d.at[a].y < d.at[b].y)
	_q.open()
	for i: int in order:
		if when(i, u) >= d.leave.y:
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
func ground() -> void:
	var u: float = show.u
	var c := d.keel.size()
	_q.open()
	for i in d.count():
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
func smokes() -> void:
	_q.open()
	for j in shots.size():
		var s: Array = shots[j]
		var age: float = show.u - s[2]
		if age < 0.0 or age > d.smoke_life:
			continue
		var out := float(-d.side[s[0]])
		var q: float = UNEVEN[(j * 3) % UNEVEN.size()] * s[4]
		var from := muzzle(s, s[2])
		var push := 1.0 - pow(1.0 - minf(age / 0.35, 1.0), 2.0)
		_cloud(from + Vector2(out * (18.0 + 40.0 * push * q), -10.0 - 16.0 * push), d.smoke_size * q, age, float(j))
		_cloud(from + Vector2(out * (62.0 + 72.0 * push * q), -24.0 - 30.0 * push), d.smoke_size * 0.62 * q, age - 0.05, float(j + 5))
	show.stamps += _q.flush(show._cv, show.data.atlas)


func _cloud(at: Vector2, size: float, age: float, seed: float) -> void:
	if age < 0.0:
		return
	var a: AllyShowData = show.data
	var t := age / d.smoke_life
	var s := size * (0.55 + 0.45 * (1.0 - pow(1.0 - minf(t * 3.0, 1.0), 2.0)) + 0.25 * t)
	var c := Color(d.smoke_color, d.smoke_color.a * pow(maxf(1.0 - t, 0.0), 1.2))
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
		if age < 0.0 or age > maxf(d.soot.z + 0.05, d.flame_life):
			continue
		var from := muzzle(s, now)
		if (reds.big or SetPieceReds.near_lead(from, bodies, d.hero_clear, d.hero_clear) or reds.on_red(from, d.hero_clear)) != low:
			continue
		var out := (frame(s[0], now, 0.0).basis_xform(d.barrel).normalized()).lerp(((s[3] as Vector2) - from).normalized(), d.flame_way).normalized()
		_soot(from, out, age, j, s[4])
		_flame(from, out, age, j, s[4])
	show.stamps += _q.flush(show._cv, d.flame_tex)


## 포구 불: 가는 뿌리가 포구 구멍에 붙은 채 짧고 굵게 한 번 터지고, 그 자리를 연기가 잇는다.
func _flame(at: Vector2, dir: Vector2, age: float, j: int, big: float) -> void:
	if age >= d.flame_life:
		return
	var t := age / d.flame_life
	var size := d.flame_size * UNEVEN[(j * 3 + 1) % UNEVEN.size()] * big * Vector2(0.6 + 0.5 * minf(t * 3.0, 1.0), 0.75 + 0.35 * minf(t * 3.0, 1.0) - 0.4 * t * t)
	var flip := j % 2 == 0
	var root := 1.0 - d.flame_root if flip else d.flame_root
	var uv := d.flame_uv
	if flip:
		uv = Rect2(uv.position.x, uv.end.y, uv.size.x, -uv.size.y)
	_q.add(Transform2D(dir.angle(), at), Rect2(Vector2(0, -root * size.y), size), uv, Color(1, 1, 1, 1.0 - t * t * t))


func _soot(at: Vector2, dir: Vector2, age: float, j: int, big: float) -> void:
	var t := (age - 0.05) / d.soot.z
	if t <= 0.0 or t >= 1.0:
		return
	var s := lerpf(d.soot.x, d.soot.y, 1.0 - pow(1.0 - t, 2.0)) * UNEVEN[(j * 5) % UNEVEN.size()] * big
	show._stamp(show.data.puff_region, at + dir * (16.0 + 34.0 * t) - Vector2(0, 26.0 * t), j * AllyShow.GOLDEN, Vector2(s, s * 0.85), Color(d.soot_color, d.soot_color.a * (1.0 - t)), false)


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
