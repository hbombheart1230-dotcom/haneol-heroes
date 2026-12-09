class_name GhostFire
extends Node2D
## 망령 발밑 도깨비불: 군대 색(EnemyData.ghost_color) 불꽃 혀 몇 가닥이 일렁인다. 적은 사람 모습으로 굽고
## 망령 느낌은 여기와 셰이더(enemy_rim: 일렁이는 테두리·비침·발쪽 사라짐)로 준다.
## 적 스크립트를 건드리지 않고 한 노드에서 모두 그린다 (EnemyBars와 같은 방식).

## 불꽃 혀 수, 기본 높이·폭(px, 몸 반지름 배율), 일렁임 빠르기.
@export var tongues: int = 5
@export var height: float = 1.3
@export var width: float = 0.32
@export var speed: float = 7.0

var _t := 0.0
## 바닥 빛무리 타원 조각 수.
const RING := 16


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


## 그릴 불: [발 위치, 몸 반지름 × 크기 배율, 색, 위상].
func fires() -> Array:
	var out: Array = []
	var k := EnemyLook.clarity.fire_scale if EnemyLook.clarity else 1.0
	if not is_inside_tree() or k <= 0.0:
		return out
	for n in get_tree().get_nodes_in_group(Enemy.GROUP):
		var e := n as Enemy
		if e == null or not is_instance_valid(e) or e.data == null or e.data.ghost_color.a <= 0.0 				or _scale(e.data) <= 0.0:  # 0 = 불 없음 (몸 불투명 규칙 12-08: 3D 우두머리 옷자락 위 불꽃이 비침으로 읽힘)
			continue
		if e.health and e.health.is_dead():
			continue
		var r := e.body_radius * _scale(e.data)
		out.append([to_local(e.global_position) + Vector2(0, e.body_radius * 0.55), r, _color(e.data, k),
			float(e.get_instance_id() % 997) * 0.37])
	return out


## 불 크기: 전장 등급 사다리(TierLookData)가 있으면 그 등급 값, 아니면 적 자료 값.
static func _scale(d: EnemyData) -> float:
	if d.ghost_fire_scale <= 0.0:  # 불 없음으로 정한 적 (3D 우두머리 옷자락 위 불꽃이 비침으로 읽힘, 12-08)은 그대로
		return 0.0
	return EnemyLook.tier_look.fire(d) if EnemyLook.tier_look else d.ghost_fire_scale


## 불 색: 정예 진영 불꽃(fire_color)이 있으면 그것, 아니면 군대 색.
static func _color(d: EnemyData, k: float) -> Color:
	var c := d.fire_color if d.fire_color.a > 0.0 else d.ghost_color
	return Color(c, c.a * k)


func _draw() -> void:
	var mesh := build_mesh(fires(), _t)
	if not mesh[0].is_empty():  # 모든 불을 삼각형 하나의 목록으로 한 번에 (마리당 그리기 호출 약 11 → 판 전체 1)
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), mesh[2], mesh[0], mesh[1])


## 한 마리 불의 모양을 반지름 1로 미리 만들어 둔 칸들. 일렁임 한 바퀴(빠르기 1과 0.6이 같이 돌아오는 10π)를 FRAMES칸으로.
## 마리마다 점을 GDScript로 계산하던 것(S20 몰릴 때 마리당 혀 다섯 × 삼각형 둘)을 칸 하나를 옮겨 붙이는 것으로.
const FRAMES := 128
const CYCLE := 10.0 * PI
var _shape: Array[PackedVector2Array] = []
var _made: Array = []  # 칸을 만든 값 [tongues, height, width]
var _tints: Dictionary = {}  # 군대 색 → 한 마리 점 색
var _order := PackedInt32Array()  # 마리 차례대로 이어 붙인 삼각형 번호 (늘 앞에서부터 잘라 씀)


## 빛무리(타원 부채꼴) + 불꽃 혀(바깥·안쪽 삼각형)를 점·색·번호 배열로 [PackedVector2Array, PackedColorArray, PackedInt32Array].
## 예전 draw_circle·draw_colored_polygon과 같은 모양·색 (타원은 RING 조각). 순수 계산 (시험용).
func build_mesh(list: Array, t: float) -> Array:
	_prepare()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	for f in list:
		var foot: Vector2 = f[0]
		var r: float = f[1]
		pts.append_array(Transform2D(Vector2(r, 0), Vector2(0, r), foot) * _shape[frame_of(t * speed + float(f[3]))])
		cols.append_array(_tint(f[2]))
	var per := (RING + tongues * 2) * 3
	_grow_order(list.size())
	return [pts, cols, _order.slice(0, list.size() * per)]


static func frame_of(theta: float) -> int:
	return int(fposmod(theta, CYCLE) / CYCLE * FRAMES) % FRAMES


func _prepare() -> void:
	var key := [tongues, height, width]
	if key == _made:
		return
	_made = key
	_shape.clear()
	_tints.clear()
	_order.clear()
	for i in FRAMES:
		_shape.append(unit_shape(CYCLE * i / FRAMES))


## 반지름 1, 발 (0, 0)인 불 한 칸: 빛무리 가운데·둘레 RING점, 혀마다 바깥 셋·안쪽 셋.
func unit_shape(theta: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2.ZERO])
	for i in RING:
		pts.append(Vector2.from_angle(TAU * i / RING) * 1.35 * Vector2(1.0, 0.38))
	for k in tongues:
		var u := (float(k) / maxf(tongues - 1, 1)) * 2.0 - 1.0  # -1 ~ 1
		var flick := 0.65 + 0.35 * sin(theta + k * 1.7)
		var h := height * flick * (1.0 - absf(u) * 0.45)
		var w := width
		var base := Vector2(u * 0.85, 0)
		var sway := sin(theta * 0.6 + k) * w * 0.8
		var tip := base + Vector2(sway, -h)
		pts.append_array(PackedVector2Array([base - Vector2(w, 0), tip, base + Vector2(w, 0),
			base - Vector2(w * 0.45, 0), base.lerp(tip, 0.7), base + Vector2(w * 0.45, 0)]))
	return pts


func _tint(col: Color) -> PackedColorArray:
	if _tints.has(col):
		return _tints[col]
	var cols := PackedColorArray()
	for i in RING + 1:
		cols.append(Color(col, 0.28 * col.a))
	for k in tongues:
		for j in 3:
			cols.append(Color(col, 0.5 * col.a))
		for j in 3:
			cols.append(Color(col.lightened(0.4), 0.55 * col.a))
	_tints[col] = cols
	return cols


func _grow_order(n: int) -> void:
	var per_pts := 1 + RING + tongues * 6
	var per := (RING + tongues * 2) * 3
	for m in range(_order.size() / per, n):
		var c0 := m * per_pts
		for i in RING:
			_order.append_array(PackedInt32Array([c0, c0 + 1 + i, c0 + 1 + (i + 1) % RING]))
		for v in tongues * 6:
			_order.append(c0 + 1 + RING + v)
