extends SetPiecePainter
## 요동 숙군성 화살 비 (33 → 36, ArrowRainSceneData): 궁수들(ArcherRow)이 쏘아 올린 화살이 떼 지어 떨어져 꽂힌다.
## 때는 판정 획 그대로: 화살마다 제 자리에 획이 닿는 때에 닿고, 졸병마다 굵은 화살이 하나씩 (aims) 그 졸병이 쓰러지는 때에 닿는다.
## 몸 아래 층: 그늘·꽂힌 화살과 그 그림자·튄 눈·궁수. 위 층: 떨어지는 화살과 꼬리 (필살 예고 동안은 아래). 떠난 화살의 자리는 땅에 박힌다.

const LATE_NEAR := 160.0  ## 화면 밖 이만큼(px) 안의 졸병도 미리 겨눈다: 쓸기 뒤에 들어오면 들어오는 때에 쓰러진다
const LATE_FALL := 0.1  ## 그때 화살이 닿기까지 (초)
const AIM_KEY := 5000  # 붉은 예고 번호: 졸병을 맞힌 화살

var d: ArrowRainSceneData
var row: ArcherRow
var aims: Dictionary = {}  ## 졸병 instance id → [자리, 닿는 때, 번호, 아직 화면 밖]
var _shots: SetPieceCrowd  # 궁수 시트 (몸과 화살)
var _shade := SetPieceBatch.new()
var _lines := SetPieceBatch.new()
var _splash := SetPieceBatch.new()
var _land := PackedVector2Array()
var _fall := PackedFloat32Array()
var _len := PackedFloat32Array()
var _lean := PackedFloat32Array()
var _wob := PackedFloat32Array()
var _off := PackedFloat32Array()
var _due := PackedFloat32Array()  # 화살마다 닿는 때
var _at := PackedVector2Array()  # 떠날 때 땅에 박은 자리 (INF = 아직, 또는 영웅 곁이라 안 떨어짐)
var _seen_u := INF
var _aimed := 0  # 겨눈 졸병 수 (번호표)
var _gone := PackedByteArray()  # 1 = 떠났다
var _times := PackedFloat32Array()  # 차례가 닿는 때
var _shook := 0
var _size := Vector2.ZERO
var _crack := Color.WHITE
var _bit := Color.WHITE


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as ArrowRainSceneData
	var a := ArrowRainPlan.arrows(d)
	_land = a["land"]
	_fall = a["fall"]
	_len = a["length"]
	_lean = a["lean"]
	_wob = a["wob"]
	_off = a["off"]
	_shots = SetPieceCrowd.new(d.archers.crowd, d.seed_value)


func begin() -> void:
	super()
	_shook = 0
	aims.clear()
	_aimed = 0
	_times.clear()
	_due.clear()
	_size = view().size
	pin(-1)  # 우리 군사가 설 땅은 장면을 열 때 정한다
	var earth := GroundHitFx.floor_kind() == &"earth"
	_crack = d.earth_crack if earth else d.crack_color
	_bit = d.earth_clod if earth else d.snow_color
	var s := sweep().strokes[0]
	for k in d.volleys.size():
		_times.append(ArrowRainPlan.volley_u(d, s, k, _size))
	for i in _land.size():
		_due.append(s.land_u(_land[i] * _size, _size) + _off[i])
	_at.resize(_land.size())
	_at.fill(Vector2.INF)
	_gone.resize(_land.size())
	_gone.fill(0)
	_seen_u = INF
	row = ArcherRow.new(d.archers, _times)
	row.clear_tops(props(pin(-1)), _size)


func paint(part: int) -> void:
	var u: float = show.u
	if _times.is_empty():
		begin()
	while _shook < _times.size() and u >= _times[_shook]:
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake * (1.5 if _shook == _times.size() - 1 else 1.0), Vector2.DOWN)
		_shook += 1
	reds.look()
	_launch(u)
	if part != AllyShow.Part.FIRE:
		_ground(u)
	if reds.tops(part):
		_air(u)


## 떠나는 화살의 자리를 땅에 박는다. 졸병을 겨눈 화살은 닿을 때까지 그 졸병을 따라간다.
func _launch(u: float) -> void:
	if u == _seen_u:  # 두 층이 같은 프레임에 두 번 부른다
		return
	_seen_u = u
	var o := view().position
	var hero := _hero()
	for i in _due.size():
		if _gone[i] == 0 and u >= _due[i] - _fall[i]:
			_gone[i] = 1
			var at := o + _land[i] * _size
			if at.distance_to(hero) >= d.hero_clear and not _on_mate(at - pin(-1)):
				_at[i] = at
	var s := sweep().strokes[0]
	for one: Array in aims.values():
		one[3] = false
	for pair in SetPieceReact.targets(show.ev):
		var en := MetaRef.valid(pair[0]) as Enemy
		var p := en.global_position - o
		if pair[1] < 1.0 or not Rect2(Vector2.ZERO, _size).grow(LATE_NEAR).has_point(p):
			continue
		var id := en.get_instance_id()
		if aims.has(id) and u > aims[id][1]:  # 이미 맞은 자리
			continue
		var out := not Rect2(Vector2.ZERO, _size).has_point(p)
		if u >= 0.0 and (out or not aims.has(id)):  # 큰 타 뒤에 들어온 졸병은 안 맞는다: 겨누지 않는다
			aims.erase(id)
			continue
		var key: int = aims[id][2] if aims.has(id) else AIM_KEY + _aimed
		_aimed += int(not aims.has(id))
		aims[id] = [en.global_position, maxf(s.land_u(p, _size), u + (LATE_FALL if out else 0.0)), key, out]


## 우리 궁수 위로는 떨어지지 않는다 (at = 궁수들이 선 땅, 장면을 열 때의 화면 왼쪽 위 기준).
func _on_mate(at: Vector2) -> bool:
	for i in d.archers.spots.size():
		var off := at - row.foot(i, _size)
		if absf(off.x) < d.mate_clear.x and off.y > -150.0 and off.y < d.mate_clear.y:
			return true
	return false


func _ground(u: float) -> void:
	_shade.open()
	_lines.open()
	_splash.open()
	_shots.open()
	_paint_shade(u)
	for i in _due.size():
		var age := u - _due[i]
		if age >= 0.0 and age < d.stuck_life and _at[i] != Vector2.INF:
			_stuck(i, i, _at[i], _len[i], _lean[i], _wob[i], age)
	for one: Array in aims.values():
		var age: float = u - one[1]
		if age >= 0.0 and age < d.stuck_life:
			_stuck(one[2], one[2], one[0], d.aim_len, deg_to_rad(d.lean_base_deg), 1.0, age)
	row.paint(_shots, _shade, u, pin(-1), _size, 0.45 if reds.big else 1.0)
	_shade.flush(show._cv, d.shade_tex)
	_splash.flush(show._cv, d.splash_tex)
	_lines.flush(show._cv, d.streak_tex)
	show.stamps += _shots.flush(show._cv)


## 꽂힌 화살: 대는 짧게 서고, 밑동에 튄 눈과 바닥에 누운 그림자. 굵은 화살은 얼음 금과 튀는 조각도.
func _stuck(key: int, i: int, at: Vector2, length: float, lean: float, wob: float, age: float) -> void:
	var a := 1.0 - smoothstep(0.74, 1.0, age / d.stuck_life)
	var k := reds.squat(key, at, length * d.buried)
	var up := length * d.buried * k
	var grow := minf(age / 0.07, 1.0)
	var r := fposmod(i * 0.754878, 1.0)
	_splash.quad(at, d.mound * (0.8 + 0.5 * r), 0.5 * (r - 0.5), Color(_bit, _bit.a * a * k), i % 2 == 0)
	var cast := Vector2(0.94, 0.34) * up * 0.8
	_lines.quad(at + cast * 0.5, Vector2(cast.length(), 7.0), cast.angle(), Color(d.cast_color, d.cast_color.a * a * k))
	if length > d.arrow_len.y * 1.1:
		for j in 3:
			var way := Vector2.from_angle(i * 2.39996 + j * (1.5 + 1.3 * r)) * Vector2(1.0, d.crack_flat)
			var far: float = d.crack_len * [1.0, 0.45, 0.7][(i + j) % 3] * grow
			_lines.quad(at + way * far * 0.55, Vector2(way.length() * far, 5.0 - j), way.angle(), Color(_crack, _crack.a * a * k))
		if age < d.splash_life:
			var t := age / d.splash_life
			_splash.quad(at, d.splash * length * (0.5 + 0.5 * grow + 0.25 * t), 0.5 * (r - 0.5), Color(_bit, _bit.a * (1.0 - t * t) * k), i % 2 == 1)
		if age < d.bits_life:
			_bits(at, i, age)
	var ang := lean + d.wobble * wob * sin(age * 62.0) * exp(-age * 8.0)
	var h := length * d.archers.crowd.size.y * d.stuck_part.size.y / d.archers.crowd.size.x
	_shots.quad(d.arrow_cell, Transform2D(Vector2.DOWN.rotated(-ang).angle(), at), Rect2(-up, -h * 0.5, up, h), Color(d.stuck_tint, a),
		Rect2(d.stuck_part.position, Vector2(d.stuck_part.size.x, d.stuck_part.size.y)))


## 튀어 올랐다 떨어지는 눈·흙 조각 셋.
func _bits(at: Vector2, i: int, age: float) -> void:
	var t := age / d.bits_life
	for k in 3:
		var r := fposmod(i * 0.754878 + k * 0.569840, 1.0)
		var v := Vector2((r - 0.5) * 260.0, -120.0 - 130.0 * fposmod(r * 7.0, 1.0))
		_lines.quad(at + v * age + Vector2(0.0, 520.0 * age * age), Vector2(16.0 + 10.0 * r, 6.0 + 3.0 * r) * (1.0 - 0.5 * t), (v + Vector2(0.0, 1040.0 * age)).angle(), Color(_bit, 1.0 - t * t))


func _air(u: float) -> void:
	_lines.open()
	_shots.open()
	for i in _due.size():
		var left := _due[i] - u
		if left > 0.0 and _gone[i] == 1 and _at[i] != Vector2.INF:
			_falling(_at[i], _len[i], _lean[i], 1.0 - left / _fall[i])
	for one: Array in aims.values():
		var left: float = one[1] - u
		if left > 0.0 and left <= d.fall_time.x and not one[3]:
			_falling(one[0], d.aim_len, deg_to_rad(d.lean_base_deg), 1.0 - left / d.fall_time.x)
	for shot: Array in row.flying(u, pin(-1), _size):
		_dart(shot[0], shot[1], d.arrow_len.y, 1.0, shot[2])
	_lines.flush(show._cv, d.streak_tex)
	show.stamps += _shots.flush(show._cv)


## f = 떨어진 몫 (0 → 1, 점점 빠르게).
func _falling(at: Vector2, length: float, lean: float, f: float) -> void:
	var dir := Vector2.DOWN.rotated(-lean)
	_dart(at - dir * d.fall_height * (1.0 - pow(f, 1.4)), dir, length, minf(f * 4.0, 1.0))


## 나는 화살 하나: 촉이 tip, 뒤로 붓 꼬리 (갈라진 털이 화살 쪽, 끝이 뾰족하게 뒤로).
func _dart(tip: Vector2, dir: Vector2, length: float, a: float, grown: float = 1.0) -> void:
	var k := length / d.arrow_len.y
	var tail := d.streak * Vector2(k * grown, sqrt(k))
	_lines.quad(tip - dir * (length * 0.55 + tail.x * 0.5), tail, dir.angle() + PI, Color(d.streak_color, d.streak_color.a * a))
	var h := length * d.archers.crowd.size.y * d.arrow_part.size.y / d.archers.crowd.size.x
	_shots.quad(d.arrow_cell, Transform2D(dir.angle(), tip), Rect2(-length, -h * 0.5, length, h), Color(1, 1, 1, a), d.arrow_part)


## 차례 앞서 그 띠에 그늘이 차오르고 맞은 뒤 걷힌다.
func _paint_shade(u: float) -> void:
	var o := view().position
	for k in _times.size():
		var age := u - _times[k]
		var a := clampf(1.0 + age / d.shade_lead, 0.0, 1.0) if age < 0.0 else 1.0 - age / 0.35
		if a <= 0.0:
			continue
		var b := ArrowRainPlan.band(d, k)
		var y := o.y + (b.x + b.y) * 0.5 * _size.y
		for c in 9:
			_shade.quad(Vector2(o.x + (c + 0.5) / 9.0 * _size.x, y), Vector2(_size.x / 9.0 * 4.2, (b.y - b.x) * _size.y * (1.1 + 0.25 * sin(c * 2.4))), 0.5 * sin(c * 1.7), Color(d.shade_color, d.shade_color.a * a))


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center()
