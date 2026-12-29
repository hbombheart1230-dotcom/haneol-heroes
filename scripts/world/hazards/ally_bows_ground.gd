class_name AllyBowsGround
extends RefCounted
## 뱃머리 포격의 자리 (AllyBowsData): 배마다 땅의 어디에 서고, 언제 물러나고, 포구가 어디인지. 그리기는 AllyBows.
## 배는 저마다 들어오기 시작한 때의 화면으로 자리를 한 번 정하고 그 뒤로는 땅에 붙는다 (follow, 12-29 사용자 "카메라 이동하면 둥둥 떠다녀서"). 물러날 때만 지금 화면 밖까지 더 물러난다.

const CLEAR := 40.0  ## 물러난 배가 화면 밖으로 더 나가는 px (기운 뱃머리 몫)
const BACK_IN := 30.0  ## 스러지는 뒤쪽이 화면 안으로 이만큼 들어오면 지나쳐 간 것
const FADE := 0.4  ## 뒤쪽이 보이는 배는 끌려 나가며 이 시간(초)에 옅어진다
const BODY: Array[Vector2] = [Vector2(-22, 0), Vector2(22, 0), Vector2(-22, -45), Vector2(22, -45), Vector2(0, -90)]  ## 영웅의 발·허리·머리 자리 px
const FAR := 450.0  ## 물러날 때 더 갈 수 있는 px. 영웅이 이보다 멀리 배를 지나쳐 갔으면 화면을 가로질러 쫓지 않고 옅어지며 떠난다

var show: Node2D
var d: AllyBowsData
var view := Rect2()
var warn := 1.5
## 쏜 포 [배, 포구 번호, 쏘는 때, 과녁, 크기 몫].
var shots: Array = []
## 배마다 아직 안 쏜 포까지 다 쏘고 되밀림이 끝나는 때 (쏘는 때에야 shots에 넣는 장면만 적는다).
var due := PackedFloat32Array()
var _hulls: Array[Transform2D] = []  # 땅의 자리 → 배마다 그림 몫 (배 자리가 새로 정해질 때만 다시)
var _hulls_at := Rect2()
var _homes: Dictionary = {}  # 배 번호 → 들어오기 시작한 때의 화면 (그 뒤로 안 바뀐다)
var _away := PackedFloat32Array()  # 배마다 물러날 때 더 가는 거리 px (늘기만 한다)
var _left := PackedFloat32Array()  # 배마다 물러나기 시작한 때 (영웅이 올라오거나 지나쳐 가면 앞당겨진다)
var _bare: Dictionary = {}  # 배 번호 → 물러나기 시작할 때 스러지는 뒤쪽이 보였나 (끌려 나가며 옅어진다)
var _faint := PackedFloat32Array()  # 배마다 옅어지며 떠나는 몫 (0~1, 늘기만 한다)
var _starts: Dictionary = {}  # 배가 걷힌 뒤 떠난 포탄의 자리 (떠날 때의 화면 가장자리 밖, 한 번 정하면 그대로)


## 새 예고: 자리를 모두 비운다.
func moor(now: Rect2, warn_time: float) -> void:
	view = now
	warn = warn_time
	shots.clear()
	_homes.clear()
	_hulls.clear()
	_starts.clear()
	_bare.clear()
	due.resize(d.count())
	due.fill(-INF)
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
		if show.u < _left[i] and show.u >= d.late[i] + d.push_time - warn and (_back_shows(i) or show.u >= _done(i) and _hero_on(i)):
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
	var last := maxf(d.late[i] + d.push_time - warn, due[i])
	for s: Array in shots:
		if s[0] == i:
			last = maxf(last, s[2] + d.recoil.y)
	return last


## 영웅의 몸이 뱃머리 그림에 걸쳤나 (스러지는 뒤쪽은 뺀다).
func _hero_on(i: int, body: Array[Vector2] = BODY) -> bool:
	var host: Node = show.ev.host
	var hero := MetaRef.valid(host.player) as Node2D if host else null
	if hero == null:
		return false
	var hull := (frame(i, show.u, 0.0) * Transform2D(0.0, size_at(i), 0.0, Vector2.ZERO)).affine_inverse()
	for p: Vector2 in body:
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
	return d.size_of(i, home(i).size)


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
	var over := maxf(d.pushed(i, u, warn) - 1.0, 0.0)  # 밀렸다 서는 동안 숙는다
	var ang := deg_to_rad(d.tilt_deg + d.lean[i] + d.dip_deg * minf(over * 14.0, 1.0) - d.recoil.z * kick)
	var at := at_home.get_center() + d.tip_at(i, u, warn, at_home.size) + Vector2(d.side[i] * d.recoil.x * kick, 0.0)
	var xf := Transform2D(0.0, Vector2(-d.side[i], 1.0), 0.0, at) * Transform2D(ang, Vector2.ZERO)
	var fit := d.right_fit(show.get_viewport_rect().size.y) if d.side[i] > 0 else Vector2.ONE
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
		if s[0] == i and age >= 0.0 and not late_shot(s):
			kick = maxf(kick, minf(age / 0.03, 1.0) * pow(maxf(1.0 - age / maxf(d.recoil.y, 0.01), 0.0), 1.6) * minf(s[4], 1.0))
	return kick


## 배가 걷히기 시작한 뒤에 쏠 포인가 (포구 불·연기 없이 포탄만, 닿는 때와 자리는 그대로).
func late_shot(s: Array) -> bool:
	return _bare.get(s[0], false) and s[2] > _left[s[0]]


## 배가 걷힌 뒤의 포탄이 떠나는 자리: 배가 서 있던 포구, 화면 안이면 배가 물러난 쪽 가장자리 밖.
func _beyond(s: Array) -> Vector2:
	var key := Vector3(s[0], s[1], s[2])
	if _starts.has(key):
		return _starts[key]
	var at := _stand(s[0], d.leave.x, 0.0) * ((d.guns[s[1] % d.guns.size()] - Vector2(1.0, 0.5)) * size_at(s[0]))
	if view.grow(CLEAR).has_point(at):
		at.x = view.end.x + CLEAR if d.side[s[0]] > 0 else view.position.x - CLEAR
	if show.u >= s[2]:
		_starts[key] = at
	return at


## 때 u에 포구 구멍이 있는 자리 (배와 같이 밀린다).
func muzzle(s: Array, u: float) -> Vector2:
	if late_shot(s):
		return _beyond(s)
	return frame(s[0], u, kick_of(s[0], u)) * ((d.guns[s[1] % d.guns.size()] - Vector2(1.0, 0.5)) * size_at(s[0]))
