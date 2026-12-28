extends "res://scripts/world/hazards/ambush_painter.gd"
## 목책 틈의 조선 군사 (37): 4군 매복의 군사·걸음·칼 획을 그대로 쓰고, 치는 때만 다르다 — 졸병이 튕긴 뒤 떨어지는 몸을 친다 (PalisadeLineData.late).
## 군사와 목책 토막은 발 높이 차례로 그린다 (palisade_line_painter.gd._fence).

var late := 0.45
var order: Array[int] = []  ## 이 틀에 그릴 군사, 뒤에서 앞으로
var _all: SetPieceCrowd
var _each: Array[SetPieceCrowd] = []  ## 군사마다 따로: 목책 토막과 앞뒤 차례로 그린다
var _bodies_of: Array = []  ## 군사마다 맡은 졸병 (없으면 null)
var _down := PackedByteArray()  ## 맡은 졸병이 쓰러졌다
var _backs := PackedByteArray()


func _init(owner_show: Node2D, data: AmbushSceneData = null) -> void:
	super(owner_show, data)
	_all = _crowd


## list = PalisadePlan.men의 결과, foes = 졸병 번호 → 적.
func enlist(list: Array, foes: Array) -> void:
	begin()
	pin(0)  # 목책과 같은 때의 화면에 박는다
	_bodies_of.clear()
	_down.clear()
	_backs.clear()
	while _each.size() < list.size():
		_each.append(SetPieceCrowd.new(d.crowd, d.seed_value))
	for i in list.size():
		var m: AmbushPlan.Man = list[i][0]
		_men.append(m)
		_gaits.append(RunGait.new(d.gait, m.side, _crowd.scale[i]))
		_cut.append(-1)
		_bodies_of.append(foes[list[i][1]] if list[i][1] >= 0 else null)
		_down.append(0)
		_backs.append(1 if list[i][1] < 0 else 0)


## 이 틀의 걸음을 셈하고 그림자를 그린다.
func paint_rear(u: float) -> void:
	order.clear()
	_shade.open()
	if not _men.is_empty():
		_men_paint(u, INF, pin(0), view().size)
	_shade.flush(show._cv, d.shadow)


func foot(i: int) -> float:
	return _at[i].y


func paint_man(i: int) -> void:
	show.stamps += _each[i].flush(show._cv)


func paint_cuts() -> void:
	_dust.flush(show._cv, d.dust_tex)
	_cuts.flush(show._cv, d.cut_tex)


func _men_paint(u: float, _burst: float, o: Vector2, size: Vector2) -> void:
	super(u, -INF, o, size)


func _man(i: int, m: AmbushPlan.Man, u: float, o: Vector2, low: float) -> void:
	order.append(i)
	_crowd = _each[i]
	_crowd.open()
	super(i, m, u, o, low)
	_crowd = _all


## 맡은 졸병을 지켜본다: 살아 있는 동안은 튕길 때에 맞춰 칼 때를 고치고, 튕기면 떨어지는 몸을 겨눈다. 영웅이 먼저 쓰러뜨렸으면 받치기만.
func _mind(i: int, m: AmbushPlan.Man, u: float, o: Vector2, size: Vector2) -> void:
	var e := MetaRef.valid(_bodies_of[i]) as Enemy
	var alive := e != null and e.health != null and e.health.is_alive()
	if alive:
		var now := e.global_position - o
		if u < AmbushPlan.stop_u(d, m):
			m.hit += now - m.foe
			if u < m.go_u + d.crouch:
				m.from.y += now.y - m.foe.y
		m.foe = now
		AmbushPlan.retime(d, m, maxf(sweep().land_u(e.global_position - view().position, size), u) + late, size.x)
	elif _down[i] == 0:
		_down[i] = 1
		if m.hit_u - late > u + 0.12:
			m.target = false
	elif e:
		m.foe.x = e.global_position.x - o.x
	if u >= AmbushPlan.stop_u(d, m) and m.target:
		var off := m.foe - (_at[i] - o)
		if absf(off.y) > 74.0 or off.x * m.side < 30.0 or off.x * m.side > 230.0:
			m.target = false


## 몸이 땅에 닿기 직전이라 조금 낮게 벤다.
func _slash(i: int, m: AmbushPlan.Man, at: Vector2, body: Vector2, t: float, sc: float) -> void:
	super(i, m, at, body + Vector2(0.0, 14.0), t, sc)
