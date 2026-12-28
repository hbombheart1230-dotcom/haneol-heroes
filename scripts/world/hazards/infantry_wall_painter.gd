extends SetPiecePainter
## 신라 고구려 보병 벽 (33 → 35, InfantryWallSceneData): 들쭉날쭉한 세 줄 보병이 판정 획(strokes[0])의 머리를 따라 아래 → 위로 북 세 번에 세 걸음씩 오른다.
## 군사 한 명씩: 자세(방패·창·깃발)·발 떼는 때·걸음 칸·키·기울기가 다르다. 북(도착)에 앞줄이 몸째 내지른다. 영웅 둘레는 비우고 지나간다.
## 발이 닿을 때마다 땅이면 마른 붓 먼지, 물이면 물보라가 그 자리에 남는다 (월드에 서 있어 군사가 지나가면 뒤에 남음).

const WALK := 2  ## 걸음 한 바퀴에 발이 닿는 수

var d: InfantryWallSceneData
var _crowd: SetPieceCrowd
var _slots := PackedVector2Array()
var _front := 0  ## 앞줄 군사 수
var _order: Array[int] = []  ## 위쪽 군사부터 (아래가 앞에 겹침)
var _shadows := SetPieceBatch.new()
var _dust := SetPieceBatch.new()
var _splash := SetPieceBatch.new()
var _beat := 0
var _falls: Dictionary = {}  ## 군사 번호 → 마지막에 센 발 디딤 번호
var _marks: Array[Vector4] = []  ## 발 디딘 자리 (x, y, 닿은 때, 젖음 0·1)


func _init(owner_show: Node2D) -> void:
	super(owner_show)
	d = owner_show.data.scene as InfantryWallSceneData
	_crowd = SetPieceCrowd.new(d.crowd, d.seed_value)
	_slots = InfantryWallPlan.slots(d)
	_front = d.line_counts[0]
	for i in mini(_slots.size(), d.crowd.count):
		_order.append(i)
	_order.sort_custom(func(a: int, b: int) -> bool: return _slots[a].y * 1200.0 + _crowd.shift[a].y < _slots[b].y * 1200.0 + _crowd.shift[b].y)


func begin() -> void:
	super()
	_beat = 0
	_falls.clear()
	_marks.clear()


## 북이 치는 때 u (k = 1..steps): 머리가 k/steps 만큼 간 때 = 그 걸음이 막 닿은 때.
func beat_u(k: int) -> float:
	var s := sweep().strokes[0]
	return lerpf(s.from_u, s.to_u, float(k) / d.steps)


## 이 군사가 u 때까지 간 몫 (제 늦음을 넣은 걸음 곡선).
func _gone(i: int, u: float) -> float:
	var s := sweep().strokes[0]
	return InfantryWallPlan.stepped(d, (u - s.from_u) / maxf(s.to_u - s.from_u, 0.001), InfantryWallPlan.late(d, i))


func foot(i: int, u: float, v: Rect2) -> Vector2:
	var s := sweep().strokes[0]
	var a := s.at(0.0, v.size)
	var b := s.at(1.0, v.size)
	var head := a + (b - a) * _gone(i, u)
	var slot := _slots[i]
	return _around_hero(v.position + Vector2(slot.x * v.size.x, head.y + slot.y * v.size.y) + _crowd.shift[i], i)


## 영웅 둘레(타원 hero_clear)는 비우고: 안에 든 군사는 옆으로 비켜 지나간다.
func _around_hero(at: Vector2, i: int) -> Vector2:
	var hero := _hero()
	var dx := at.x - hero.x
	var dist := Vector2(dx * 0.8, (at.y - hero.y) * 0.6).length()
	var inside := dist < d.hero_clear
	var side := dodge_side(i, 1.0 if (dx > 0.0 or (absf(dx) < 1.0 and i % 2 == 0)) else -1.0, inside)
	at.x += dodge_ease(i, Vector2(side * (d.hero_clear - dist) * 1.3 if inside else 0.0, 0.0)).x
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
	while _beat < d.steps and u >= beat_u(_beat + 1):  # 북마다 한 번 흔들림
		_beat += 1
		if Feedback.instance and d.shake > 0.0:
			Feedback.instance.add_trauma(d.shake, Vector2.UP)
	var ground := _floor()
	_crowd.open()
	_shadows.open()
	for i in _order:
		var at := foot(i, u, v)
		if at.y < v.position.y - 300.0 or at.y > v.end.y + 380.0:
			continue
		var sc: float = _crowd.scale[i]
		var walk := _walk(i, u)
		var wet := InfantryWallPlan.wet(d, ground, at)
		_step(i, walk, at, u, wet)
		var up := absf(sin(walk * PI))  # 디딜 때 0, 무릎이 지날 때 1
		at.y += -d.hop * up * sc + (d.wade if wet else 0.0)
		if i < _front:
			at.y -= _lunge(i, u) * d.lunge
		if not wet:
			_shadows.quad(at + Vector2(0.0, d.hop * up * sc), d.shadow_size * sc * (1.0 - 0.15 * up), 0.0, d.shadow_color)
		var cs: Vector2 = d.crowd.size * sc
		var box := Rect2(-d.crowd.foot * cs, cs)
		var part := Rect2(0, 0, 1, 1)
		if wet:  # 발목까지 잠긴다: 그림의 발 아래쪽을 자른다
			part.size.y = d.crowd.foot.y - d.wade / cs.y
			box.size.y *= part.size.y
		var dim := 1.0 - d.shade * fposmod(i * 0.755, 1.0)
		_crowd.quad(_cell(i, walk), Transform2D(deg_to_rad(d.rock_deg) * sin(walk * PI + i), at), box, Color(dim, dim, dim), part)
	_shadows.flush(show._cv, d.shadow)
	_paint_marks(u, false)
	_crowd.flush(show._cv)
	_paint_marks(u, true)


## 걸어온 발 디딤 수 (정수 = 발이 막 닿음). 간 거리를 따르므로 북에서 서면 발도 선다.
func _walk(i: int, u: float) -> float:
	return _gone(i, u) * d.cycles * WALK * _crowd.pace[i] + _crowd.phase[i] / d.crowd.frames * WALK


func _cell(i: int, walk: float) -> int:
	var n := posmod(roundi(walk * d.crowd.frames / WALK), d.crowd.frames)
	return d.poses[i % d.poses.size()] * d.crowd.cells.x + n


## 북 뒤 lunge_time 동안 앞줄 몸이 내질러지는 정도 (0~1~0), 군사마다 제 늦음만큼 뒤에.
func _lunge(i: int, u: float) -> float:
	var one := (beat_u(2) - beat_u(1)) * InfantryWallPlan.late(d, i)
	for k in range(1, d.steps + 1):
		var since := u - beat_u(k) - one
		if since >= 0.0 and since < d.lunge_time:
			return sin(since / d.lunge_time * PI)
	return 0.0


## 발이 새로 닿았으면 그 자리를 적어 둔다.
func _step(i: int, walk: float, at: Vector2, u: float, wet: bool) -> void:
	var n := floori(walk)
	if _falls.get(i, n) != n and (wet or n % 2 == 0):
		_marks.append(Vector4(at.x + (13.0 if (n / 2 if not wet else n) % 2 else -13.0), at.y, u, 1.0 if wet else 0.0))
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
