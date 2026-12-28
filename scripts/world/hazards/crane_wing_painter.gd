extends "res://scripts/world/hazards/ally_ship_painter.gd"
## 학익진 뱃머리와 포 (33 → 35): 화면 양옆에서 뱃머리만 크게 밀고 들어와 넓은 V로 서고 (AllyBows), 다 쏘면 빠진다. 바닥은 판 그대로.
## 포는 왼 날개 끝 배부터 오른 날개 끝 배까지 차례로 여덟 발 (양옆 졸병), 마지막에 모든 배가 한꺼번에 (가운데). 닿는 때는 판정(SetPieceSweep)과 같다.

var d: CraneWingData
var reds: SetPieceReds  # 붉은 예고에 비키기
var bows: AllyBows
var _view := Rect2()
var _land := PackedFloat32Array()  ## 포탄이 닿는 때 (앞 절반 = 차례 포, 뒤 절반 = 일제 포)
var _to := PackedVector2Array()
var _rng := RandomNumberGenerator.new()


func _init(owner_show: AllyShow) -> void:
	super(owner_show)
	d = owner_show.data.scene as CraneWingData
	reds = SetPieceReds.new(owner_show)
	bows = AllyBows.new(owner_show, d.bows, reds)


## 예고 시작: 배마다 쏠 자리와 닿는 때.
func begin() -> void:
	reds.reset()
	_view = show._view
	bows.reset(_view, show.ev.data.warn_time)
	_rng.seed = 1_592
	_land.clear()
	_to.clear()
	var s := show.ev.data.sweep
	var c := d.shots / 2
	var n := d.shots
	var foes := PackedVector2Array()
	for e in show.ev.host.enemies():
		if e is Node2D and is_instance_valid(e) and _view.has_point((e as Node2D).global_position):
			foes.append((e as Node2D).global_position)
	for i in n:  # 왼쪽 3분의 1을 왼 날개가, 오른쪽 3분의 1을 오른 날개가 나눠 맡는다
		var x := s.side_part * (i + 0.5) / c if i < c else 1.0 - s.side_part * (n - i - 0.5) / c
		_land.append(s.land_u(Vector2(x, 0.5) * _view.size, _view.size))
		_to.append(_aim(foes, x, s.side_part / c * 0.5))
	for i in n:
		_land.append(0.0)
		_to.append(_aim(foes, lerpf(s.side_part, 1.0 - s.side_part, (i + 0.5) / n), 0.05))
	for j in n * 2:
		var i := d.gunner(j % n)
		var nth := 1 if j % n > 0 and d.gunner(j % n - 1) == i else 0  # 한 배가 여러 발이면 포구가 다르다
		bows.shots.append([i, nth + j / n, _land[j] - d.flight, _to[j], d.volley_scale if j >= n else 1.0])
		bows.bursts.append([_to[j], _land[j], d.burst_size.x if j < n else d.burst_size.y * AllyBows.UNEVEN[j % AllyBows.UNEVEN.size()]])


## 화면 폭 몫 x 언저리에 선 적의 자리, 없으면 그 세로줄의 싸움터 높이.
func _aim(foes: PackedVector2Array, x: float, half: float) -> Vector2:
	var at := _view.position.x + _view.size.x * x
	var near := PackedVector2Array()
	for f in foes:
		if absf(f.x - at) <= half * _view.size.x:
			near.append(f)
	if near.is_empty():
		return Vector2(at, _view.get_center().y + _view.size.y * _rng.randf_range(-0.28, 0.1))
	return near[_rng.randi_range(0, near.size() - 1)]


func paint(part: int) -> void:
	reds.look()
	if part != AllyShow.Part.FIRE:
		_view = show.view_now()
		bows.view = _view
		bows.ships()
		bows.ground()
		bows.hits()
		bows.smokes()
		bows.guns(true)
		_shells(true)
	if part != AllyShow.Part.HULL:
		bows.guns(false)
		_shells(false)


## 나는 포탄. 필살 예고 동안은 몸 아래 층에.
func _shells(low: bool) -> void:
	if reds.big != low:
		return
	for s: Array in bows.shots:
		if show.u >= s[2] and show.u < s[2] + d.flight:
			bows.shell(bows.muzzle(s, s[2]), s[3], show.u - s[2], d.flight, d.arc)
