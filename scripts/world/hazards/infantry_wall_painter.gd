extends SetPiecePainter
## 신라 고구려 보병 벽 (33 → 35, InfantryWallSceneData): 들쭉날쭉한 세 줄 보병이 판정 획(strokes[0])의 머리를 따라 아래 → 위로 쉬지 않고 달려 오른다.
## 걸음은 나간 거리를 따르고 디딘 발은 땅 한 자리에 박혀 있다 (SetPieceGait): 그림자도 그 발 밑에, 뜬 칸에서도 발끝 바로 밑에.
## 군사 한 명씩: 자세(방패·창·깃발)·발 떼는 때·걸음 칸·키가 다르다. 영웅 둘레는 비우고 지나간다.
## 발이 닿을 때마다 땅이면 마른 붓 먼지, 물이면 물보라가 그 자리에 남는다 (월드에 서 있어 군사가 지나가면 뒤에 남음).

const AHEAD := Vector2.UP  ## 달리는 쪽

var d: InfantryWallSceneData
var _crowd: SetPieceCrowd
var _gait: SetPieceGait
var _slots := PackedVector2Array()
var _rounds := PackedFloat32Array()  ## 군사마다 제 줄이 한 바퀴 도는 폭
var _lanes := PackedFloat32Array()  ## 군사마다 지난 틀의 옆자리 (월드 x)
var _wide := 0.0  ## 장면을 시작할 때의 화면 폭 (도중에 카메라가 당겨도 줄이 오그라들지 않게)
var _order: Array[int] = []  ## 위쪽 군사부터 (아래가 앞에 겹침)
var _shadows := SetPieceBatch.new()
var _dust := SetPieceBatch.new()
var _splash := SetPieceBatch.new()
var _beat := 0
var _drums := PackedInt32Array()  ## 군사마다 디디는 북 번호 (0 = 북과 상관없이)
var _phase := PackedFloat32Array()  ## 군사마다 걸음의 어긋남 (바퀴)
var _falls: Dictionary = {}  ## 군사 번호 → 마지막에 센 디딤 번호 (SetPieceGait.steps)
var _marks: Array[Vector4] = []  ## 발 디딘 자리 (x, y, 닿은 때, 젖음 0·1)


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as InfantryWallSceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_slots = InfantryWallPlan.slots(d)
	_rounds = InfantryWallPlan.rounds(d)
	_gait = SetPieceGait.new(d.crowd.gait, d.crowd.size, d.crowd.foot)
	for i in mini(_slots.size(), d.crowd.count):
		_order.append(i)
	_order.sort_custom(func(a: int, b: int) -> bool: return _slots[a].y * 1200.0 + _crowd.shift[a].y < _slots[b].y * 1200.0 + _crowd.shift[b].y)


func begin() -> void:
	super()
	_beat = 0
	_falls.clear()
	_marks.clear()
	_lanes.clear()
	_wide = view().size.x
	_set_drums()


## 북이 울리는 순간 판정 머리에 가장 가까운 창 군사가 눌림 칸(크게 디딘 칸)에 오도록 어긋남을 맞춘다.
func _set_drums() -> void:
	_drums.clear()
	_phase.clear()
	var s := sweep().strokes[0]
	for i in _slots.size():
		_drums.append(InfantryWallPlan.drum_of(d, s, i, _slots[i]))
		_phase.append(_crowd.phase[i] / d.crowd.frames)
		if _drums[i] > 0:
			_phase[i] = InfantryWallPlan.stamp(d, beat_u(_drums[i]), InfantryWallPlan.late(d, i), _way(view().size) / _stride(i), _gait.middle(1 if i % 2 else 1 + d.crowd.cells.x / 2))


## 북이 치는 때 u (k = 1..steps): 머리가 k/steps 만큼 간 때 .
func beat_u(k: int) -> float:
	var s := sweep().strokes[0]
	return lerpf(s.from_u, s.to_u, float(k) / d.steps)


## 이 군사가 u 때까지 간 몫: 판정보다 일찍 나와 사람이 뛸 만한 빠르기로 (d.march_u).
func _gone(i: int, u: float) -> float:
	return InfantryWallPlan.gone(d, u, InfantryWallPlan.late(d, i))


## 발 자리: 달리는 쪽(위아래)은 판정과 같은 화면 자리, 옆은 땅에 붙은 자리 (영웅이 옆으로 달려도 발이 끌리지 않게).
func foot(i: int, u: float, v: Rect2) -> Vector2:
	var s := sweep().strokes[0]
	var a := s.at(0.0, v.size)
	var b := s.at(1.0, v.size)
	var head := a + (b - a) * _gone(i, u)
	var slot := _slots[i]
	var x := InfantryWallPlan.lane(pin(0).x + slot.x * _wide + _crowd.shift[i].x, v.get_center().x, _rounds[i] * _wide)
	return Vector2(x, v.position.y + head.y + slot.y * v.size.y + _crowd.shift[i].y)


## 영웅 둘레는 비우고: 영웅 줄에 선 군사는 멀리서부터 조금씩 옆으로 비켜 지나간다. 가운데일수록 많이 비켜, 한 줄로 몰리지 않고 서로 간격을 둔 채 갈라진다.
func _around_hero(at: Vector2, i: int) -> Vector2:
	var hero := _hero()
	var dx := at.x - hero.x
	var share := dodge_share(at.y - 60.0 - hero.y, 110.0, d.dodge_from)  # 몸 가운데쯤으로 잰다
	var inside := share > 0.0 and absf(dx) < d.hero_clear * 1.25 * InfantryWallPlan.PART_WIDE
	var side := dodge_side(i, 1.0 if (dx > 0.0 or (absf(dx) < 1.0 and i % 2 == 0)) else -1.0, inside)
	if inside and side * dx < -d.hero_clear * 0.6:
		side = turn_side(i)
	at.x += dodge_ease(i, Vector2(InfantryWallPlan.part_push(side * dx, d.hero_clear * 1.25) * side * share if inside else 0.0, 0.0), d.dodge_step, _gait.steps if _gait.grounded else LOOSE).x
	return at


func _hero() -> Vector2:
	var host: Node = show.ev.host
	return host.player.global_position if host and host.player else view().get_center()


## 지금 바닥 그림의 경로 (물 자리 찾기).
func _floor() -> String:
	var arena := show.ev.host.get_parent() as Arena if show.ev.host else null
	return arena.map.texture.resource_path if arena and arena.map and arena.map.texture else ""


func paint(_part: int) -> void:
	var u: float = show.u
	var v := view()
	var drum := 0
	while _beat < d.steps and u >= beat_u(_beat + 1):  # 북마다 한 번 흔들리고, 그 북에 맞춰 디딘 창 군사 발밑에서만 먼지가 인다
		_beat += 1
		drum = _beat
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake, Vector2.UP)
	var ground := _floor()
	_crowd.open()
	_shadows.open()
	if _lanes.is_empty():
		for i in _slots.size():
			_lanes.append(foot(i, u, v).x)
	for i in _order:
		var at := foot(i, u, v)
		if absf(at.x - _lanes[i]) > _wide * 0.5:  # 반대쪽 밖으로 옮겨 섰다
			forget(i)
		_lanes[i] = at.x
		_gait.at(turns_of(i, at, AHEAD, _stride(i), _cycle(i, u, v.size)), d.poses[i % d.poses.size()], AHEAD)
		at = _around_hero(at, i)
		if at.y < v.position.y - 300.0 or at.y > v.end.y + 380.0 or at.x < v.position.x - 170.0 or at.x > v.end.x + 170.0:
			continue
		var sc: float = _crowd.scale[i]
		var under := _gait.under * sc
		var hold := hold_foot(i, _gait.steps, at + under) if _gait.grounded else loosen_foot(i, _gait.part)
		under += hold
		var wet := InfantryWallPlan.wet(d, ground, at + under)
		_step(i, at + under, u, wet)
		if drum and _drums[i] == drum and _gait.grounded:
			_marks.append(Vector4(at.x + under.x, at.y + under.y, u, 1.0 if wet else 0.0))
		var see := fade(i, veil(at, _hero(), Vector3(120.0, 60.0, 300.0), d.hero_fade), d.hero_fade)
		if not wet:
			var near := 1.0 - 0.2 * _gait.lift
			_shadows.quad(at + under, d.shadow_size * sc * near, 0.0, Color(d.shadow_color, d.shadow_color.a * near * see))
		var cs: Vector2 = d.crowd.size * sc
		var box := Rect2(-d.crowd.foot * cs, cs)
		var part := Rect2(0, 0, 1, 1)
		if wet:  # 발목까지 잠긴다: 그림의 발 아래쪽을 자른다
			part.size.y = d.crowd.foot.y - d.wade / cs.y
			box.size.y *= part.size.y
		var dim := 1.0 - d.shade * fposmod(i * 0.755, 1.0)
		var body := at + _gait.bob * sc + Vector2(0.0, (d.wade if wet else 0.0))
		_crowd.quad(d.poses[i % d.poses.size()] * d.crowd.cells.x + _gait.cell, Transform2D(0.0, body), box, Color(dim, dim, dim, see), part, _gait.low(_gait.slip * sc + hold - Vector2(0.0, d.shadow_gap * _gait.lift * sc), part.size.y))
	_shadows.flush(show._cv, d.shadow)
	_paint_marks(u, false)
	_crowd.flush(show._cv)
	_paint_marks(u, true)


## 처음 그릴 때의 바퀴 수 (제 키만큼 큰 걸음 + 제 어긋남). 그 뒤로는 땅에서 나간 거리로 센다 (turns_of).
func _cycle(i: int, u: float, size: Vector2) -> float:
	return _gone(i, u) * _way(size) / _stride(i) + _phase[i]


func _way(size: Vector2) -> float:
	var s := sweep().strokes[0]
	return (s.at(1.0, size) - s.at(0.0, size)).length()


func _stride(i: int) -> float:
	return _gait.g.stride * _crowd.scale[i]


## 발이 새로 닿았으면 그 자리를 적어 둔다 (땅의 먼지는 두 디딤에 한 번).
func _step(i: int, at: Vector2, u: float, wet: bool) -> void:
	if not _gait.grounded:
		return
	var n := _gait.steps
	if _falls.get(i, n) != n and (wet or _gait.cell < d.crowd.cells.x / 2):
		_marks.append(Vector4(at.x, at.y, u, 1.0 if wet else 0.0))
	_falls[i] = n


## 발자국마다: 땅이면 뒤(아래)로 끌리는 마른 붓 먼지 둘 (몸 아래), 물이면 솟는 물보라 (몸 위).
func _paint_marks(u: float, wet: bool) -> void:
	var b := _splash if wet else _dust
	var life := d.splash_life if wet else d.dust_life
	b.open()
	for k in range(_marks.size() - 1, -1, -1):
		var m := _marks[k]
		var ph := (u - m.z) / life
		if ph >= 1.0 and u - m.z > maxf(d.splash_life, d.dust_life):
			_marks.remove_at(k)
			continue
		if ph >= 1.0 or ph < 0.0 or (m.w > 0.5) != wet:
			continue
		var fade := 1.0 - ph * ph
		if wet:
			var sz := d.splash_size * (0.65 + 0.45 * sqrt(ph))
			b.quad(Vector2(m.x, m.y - sz * 0.22), Vector2(sz, sz), 0.0, Color(d.splash_tint, d.splash_tint.a * fade), int(m.x) % 2 == 0)
			continue
		var side := 1.0 if int(m.x) % 2 else -1.0  # 자리에서 정해 두어 틀마다 바뀌지 않게
		var size := d.dust_size * (0.55 + 0.6 * sqrt(ph))
		var ang := PI * 0.5 - side * (0.75 + 0.25 * fposmod(m.x * 0.37, 1.0))  # 뒤로(아래로) 비스듬히 튄다
		b.quad(Vector2(m.x, m.y) + Vector2.from_angle(ang) * size.x * 0.4, size, ang, Color(d.dust_tint, d.dust_tint.a * fade))
	b.flush(show._cv, d.splash_tex if wet else d.dust_tex)
