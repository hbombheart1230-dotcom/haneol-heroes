class_name GhostFire
extends Node2D
## 망령 발밑 도깨비불: 군대 색(EnemyData.ghost_color) 불꽃 혀 몇 가닥이 일렁인다. 적은 사람 모습으로 굽고
## 망령 느낌은 여기와 셰이더(enemy_rim: 일렁이는 테두리·비침·발쪽 사라짐)로 준다.
## 적 스크립트를 건드리지 않고 한 노드에서 모두 그린다 (EnemyBars와 같은 방식).
## 12-22 (맨 도형 금지): 납작 삼각형 혀·타원 빛무리 → 원화 진영 발불처럼 먹 테 붓 불꽃 혀 + 붓 바닥 번짐.
## 그림 한 장(아틀라스: 위 = 붓 불 혀, 아래 왼쪽 = 붓 번짐)을 혀마다 휘는 띠로 붙이고, 셰이더(foot_fire)가 먹 → 진영색 → 빛으로 물들인다.
## 크기·자리·색·보이는 때는 예전 그대로, 그리기 호출도 판 전체 하나 그대로.

## 불꽃 혀 수, 기본 높이·폭(px, 몸 반지름 배율), 일렁임 빠르기.
@export var tongues: int = 5
@export var height: float = 1.3
@export var width: float = 0.32
@export var speed: float = 7.0
## 붓 그림 아틀라스와 물들이는 셰이더.
@export var atlas: Texture2D = preload("res://assets/vfx/enemy/foot_fire/foot_fire_atlas.png")
@export var shader: Shader = preload("res://shaders/foot_fire.gdshader")
## 혀 띠 반폭 (몸 반지름 배율; 그림 속 붓 획은 띠 폭의 절반쯤), 혀 불투명·번짐 불투명 (진영색 알파 배율).
@export var tongue_half: float = 0.3
@export var tongue_alpha: float = 0.9
@export var pool_alpha: float = 0.25
## 혀 뿌리 벌림 (불 너비 배율, 예전 0.85)·바깥 혀 밖으로 기울기: 몸 아래 층이라 발 폭 안쪽 혀는 다리에 가린다 → 발 양옆으로 (12-22).
@export var spread: float = 1.2
@export var lean: float = 0.3
## 가장자리 혀 높이 (예전 -0.45 = 가운데가 높다). 몸 아래 층에서는 가운데 혀가 몸에 가리므로 바깥 혀를 높게 (12-22 '라').
@export var edge_lift: float = 0.25
## 불 너비를 그려진 몸 폭에 맞춘다 (12-22 '라'): 너비 = 그림 반폭(몸 반지름 × 그림 배율) × body_wide, 기마는 × mount_wide (말 앞뒤·양옆).
## 높이는 등급 크기(반지름 × 불 배율) 그대로라 정예 < 중장. 너비는 등급 크기 × wide_cap까지만 (이웃 불과 이어져 띠가 되지 않게). 0 = 끔.
@export var body_wide: float = 1.0
@export var mount_wide: float = 1.6
@export var wide_cap: float = 1.6

var _t := 0.0
## 혀 하나의 마디 수 (휘는 띠), 바닥 번짐 반폭·반높이 (예전 타원 1.35 × 0.51과 같은 자리).
const SEG := 3
const POOL := Vector2(1.5, 0.55)
## 혀 높이 배율 (예전 삼각형 혀 끝 대비): 몸 뒤로 내려가 아랫부분이 몸에 가리므로 발 양옆·뒤로 올라오게 (12-22 메인 '1.3까지 괜찮음').
const TIP_K := 1.3
## 아틀라스 칸 (UV): 위 절반 = 혀 (왼쪽 = 뿌리), 아래 왼쪽 64px = 번짐.
const TONGUE_UV := Rect2(0.0, 0.0, 1.0, 0.5)
const POOL_UV := Rect2(0.0, 0.5, 0.25, 0.5)


func _ready() -> void:
	if shader:
		var m := ShaderMaterial.new()
		m.shader = shader
		material = m
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS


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
		out.append([to_local(e.global_position) + Vector2(0, foot_y(e)), r, _color(e.data, k),
			float(e.get_instance_id() % 997) * 0.37, wide_of(e, r)])
	return out


## 불 자리 (몸 가운데에서 아래로 px): 보병은 예전 그대로 몸 반지름 0.55. 기마는 말굽 바닥선 (말을 얹으며 발이 내려가 예전 자리면
## 말 배 높이에 뜬다, 12-22) — 스프라이트 자리 + 바닥선(칸 px) × 그림 배율. 바닥선: 실시간 3D 몸이면 모델 바닥(원점)이 3D 화면에
## 비치는 자리 (직교 카메라라 계산으로), 구운 그림이면 잰 값(StrideTable.foot_line).
static func foot_y(e: Enemy) -> float:
	if not MountStride.is_mount(e) or e.data.sprite_sheet == null:
		return e.body_radius * 0.55
	var l := EnemySprite3D.live_data(e.data) if EnemySprite3D.rig_of(e) else null
	if l:  # 3D 화면 칸 px (render_scale은 화면 크기·스프라이트 배율에서 서로 지워진다)
		return e.data.sprite_offset.y + ground_px(l) * e.data.sprite_scale * EnemySprite.look(e)
	var line := StrideTable.get_default().foot_of(e.data.sprite_sheet)
	if is_nan(line):
		return e.body_radius * 0.55
	return e.data.sprite_offset.y + line * EnemySprite.base_scale(e)


## 불 너비 반지름 (px): 등급 크기 r과 그려진 몸 반폭 중 큰 것, r × wide_cap까지.
func wide_of(e: Enemy, r: float) -> float:
	if body_wide <= 0.0:
		return r
	var hw := e.body_radius * EnemySprite.look(e) * body_wide * (mount_wide if MountStride.is_mount(e) else 1.0)
	return clampf(hw, r, r * wide_cap)


static var _ground: Dictionary = {}  # Live3DHeroData → 바닥 칸 px


## 3D 모델 바닥(원점)이 화면 칸 가운데에서 아래로 몇 칸 px (Live3DRig와 같은 직교 카메라: 크기 = 세로 m, 칸 = frame px).
static func ground_px(l: Live3DHeroData) -> float:
	if _ground.has(l):
		return _ground[l]
	var up := Basis.looking_at(l.cam_target - l.cam_pos, Vector3.UP).y
	var px := l.cam_target.dot(up) / maxf(l.ortho_size, 0.001) * float(l.frame)
	_ground[l] = px
	return px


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
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), mesh[2], mesh[0], mesh[1], mesh[3],
			PackedInt32Array(), PackedFloat32Array(), atlas.get_rid() if atlas else RID())


## 한 마리 불의 모양을 반지름 1로 미리 만들어 둔 칸들. 일렁임 한 바퀴(빠르기 1과 0.6이 같이 돌아오는 10π)를 FRAMES칸으로.
## 마리마다 점을 GDScript로 계산하던 것(S20 몰릴 때)을 칸 하나를 옮겨 붙이는 것으로.
const FRAMES := 128
const CYCLE := 10.0 * PI
var _shape: Array[PackedVector2Array] = []
var _made: Array = []  # 칸을 만든 값 [tongues, height, width, tongue_half]
var _tints: Dictionary = {}  # 진영 색 → 한 마리 점 색
var _uv := PackedVector2Array()  # 한 마리 UV (칸마다 같다)
var _order := PackedInt32Array()  # 마리 차례대로 이어 붙인 삼각형 번호 (늘 앞에서부터 잘라 씀)


## 한 마리 점 수·삼각형 수: 번짐 네모 하나 + 혀마다 (SEG+1)쌍 점 / SEG×2 삼각형.
func per_points() -> int:
	return 4 + tongues * (SEG + 1) * 2


func per_tris() -> int:
	return 2 + tongues * SEG * 2


## 번짐 + 붓 불 혀를 점·색·번호·UV 배열로 [PackedVector2Array, PackedColorArray, PackedInt32Array, PackedVector2Array].
## 순수 계산 (시험용).
func build_mesh(list: Array, t: float) -> Array:
	_prepare()
	var pts := PackedVector2Array()
	var cols := PackedColorArray()
	var uvs := PackedVector2Array()
	for f in list:
		var foot: Vector2 = f[0]
		var r: float = f[1]
		var rw: float = f[4] if f.size() > 4 else r  # 너비만 몸 폭에 (높이는 등급 크기)
		pts.append_array(Transform2D(Vector2(rw, 0), Vector2(0, r), foot) * _shape[frame_of(t * speed + float(f[3]))])
		cols.append_array(_tint(f[2]))
		uvs.append_array(_uv)
	_grow_order(list.size())
	return [pts, cols, _order.slice(0, list.size() * per_tris() * 3), uvs]


static func frame_of(theta: float) -> int:
	return int(fposmod(theta, CYCLE) / CYCLE * FRAMES) % FRAMES


func _prepare() -> void:
	var key := [tongues, height, width, tongue_half, spread, lean, edge_lift]
	if key == _made:
		return
	_made = key
	_shape.clear()
	_tints.clear()
	_order.clear()
	for i in FRAMES:
		_shape.append(unit_shape(CYCLE * i / FRAMES))
	_uv = _unit_uv()


## 혀 끝 자리 (반지름 1, 발 (0, 0)): 예전 삼각형 혀 끝과 같은 식 (높이·흔들림·가장자리 낮게).
func tip_of(k: int, theta: float) -> Vector2:
	var u := _u(k)
	var h := height * (0.65 + 0.35 * sin(theta + k * 1.7)) * (1.0 + absf(u) * edge_lift)
	return Vector2(u * spread + u * lean + sin(theta * 0.6 + k) * width * 0.8, -h)


func _u(k: int) -> float:
	return (float(k) / maxf(tongues - 1, 1)) * 2.0 - 1.0  # -1 ~ 1


## 반지름 1, 발 (0, 0)인 불 한 칸: 번짐 네 점, 혀마다 뿌리 → 끝 SEG+1쌍 (뿌리는 발보다 조금 아래 — 붓 뿌리 가장자리가 번짐 속에 묻혀 곧은 밑선이 없다).
func unit_shape(theta: float) -> PackedVector2Array:
	var pts := PackedVector2Array([Vector2(-POOL.x, -POOL.y), Vector2(POOL.x, -POOL.y), Vector2(POOL.x, POOL.y), Vector2(-POOL.x, POOL.y)])
	for k in tongues:
		var base := Vector2(_u(k) * spread, 0.15)
		var tip := tip_of(k, theta)
		var sway := tip.x - base.x
		for i in SEG + 1:
			var s := float(i) / SEG
			var c := Vector2(base.x + sway * s * s, lerpf(base.y, tip.y * TIP_K, s))  # 끝으로 갈수록 휘어 흔들림 (붓 끝)
			var hw := tongue_half * (1.0 - 0.25 * s)
			pts.append(c - Vector2(hw, 0))
			pts.append(c + Vector2(hw, 0))
	return pts


func _unit_uv() -> PackedVector2Array:
	var uv := PackedVector2Array([POOL_UV.position, POOL_UV.position + Vector2(POOL_UV.size.x, 0), POOL_UV.end,
		POOL_UV.position + Vector2(0, POOL_UV.size.y)])
	for k in tongues:
		var flip := k % 2 == 1  # 가닥마다 그림을 뒤집어 같은 획이 줄지어 보이지 않게
		for i in SEG + 1:
			var x := lerpf(0.02, 0.8, float(i) / SEG) * TONGUE_UV.size.x  # 붓 끝 옅은 꼬리는 빼고 살 있는 쪽만
			uv.append(Vector2(x, TONGUE_UV.end.y if flip else 0.0))
			uv.append(Vector2(x, 0.0 if flip else TONGUE_UV.end.y))
	return uv


func _tint(col: Color) -> PackedColorArray:
	if _tints.has(col):
		return _tints[col]
	var cols := PackedColorArray()
	for i in 4:
		cols.append(Color(col, pool_alpha * col.a))
	for v in tongues * (SEG + 1) * 2:
		cols.append(Color(col, tongue_alpha * col.a))
	_tints[col] = cols
	return cols


func _grow_order(n: int) -> void:
	var per := per_tris() * 3
	var pp := per_points()
	for m in range(_order.size() / per, n):
		var c0 := m * pp
		_order.append_array(PackedInt32Array([c0, c0 + 1, c0 + 2, c0, c0 + 2, c0 + 3]))
		for k in tongues:
			var b := c0 + 4 + k * (SEG + 1) * 2
			for i in SEG:
				var a := b + i * 2
				_order.append_array(PackedInt32Array([a, a + 1, a + 3, a, a + 3, a + 2]))
