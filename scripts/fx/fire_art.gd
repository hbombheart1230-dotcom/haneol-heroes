class_name FireArt
extends RefCounted
## 바닥에 번지는 불의 그물 (30: 들불·불붙은 갑판 GrassFire, 화약통 둘레 PilsalFireRing): 탄 땅·재·붓 불길·연기 가닥을 한 묶음에 모아
## 그리기 한 번 (꼭짓점 색에 종류를 싣는다: 위 노드에 색을 입히면 안 된다). 땅은 칸 상태 표 한 장을 셰이더가 이어 읽어 한 덩어리로 (FireView). 그림만 — 판정은 FireGrid. 움직임은 셰이더의 t로 (그물은 상태가 바뀔 때만 다시).

const SHADER := preload("res://shaders/ground_fire.gdshader")
const PALETTE := preload("res://data/vfx/flow/grass_fire_palette.tres")

enum Kind { GROUND, FLAME, WISP, POOL }
const CODE := [0.0, 0.75, 1.0, 0.5]  ## 셰이더가 읽는 종류
## 불길 표시: 오므라드는 옆.
const LEFT := 1
const RIGHT := 2
const FULL := 4  ## 자리와 상관없이 늘 잘 탄다 (불씨처럼 하나뿐인 불)
const SMALL := 8  ## 작은 불: 혀가 가늘다

const TALL := 84.0  ## 불길 그림의 키 (px, 보이는 불은 이 절반~7할: 영웅의 무릎~허리)
const WISP := Vector2(46.0, 112.0)

var points := PackedVector2Array()
var uvs := PackedVector2Array()
var colors := PackedColorArray()
var indices := PackedInt32Array()
var shown := 0  ## 지난 그리기에 낸 조각 수 (시험)


static func material(cell: float) -> ShaderMaterial:
	var m := PALETTE.material(SHADER)
	m.set_shader_parameter("cell", cell)
	return m


func clear() -> void:
	points.clear()
	uvs.clear()
	colors.clear()
	indices.clear()


## 땅 한 칸 (가운데 at, 한 변 cell): 겹치지 않게 칸 넓이 그대로. 모양은 셰이더가 표에서 읽는다.
func ground(at: Vector2, cell: float) -> void:
	_quad(Rect2(at - Vector2(cell, cell) * 0.5, Vector2(cell, cell)), Rect2(0, 0, 1, 1), Kind.GROUND, 1.0, 0, 0.0)


## 둥근 불난 자리 하나 (FirePool, 35): 가운데가 원점, 재질의 cell = 반지름, pool = 번진 정도·꺼진 정도.
func pool(radius: float, seed: float) -> void:
	var r := Rect2(-Vector2.ONE * (radius + 14.0), Vector2.ONE * (radius + 14.0) * 2.0)
	_quad(r, r, Kind.POOL, 1.0, 0, seed)


## 불길 한 줄: 밑동 가운데 base, 너비 wide, 키 tall.
func flame(base: Vector2, wide: float, tall: float, amount: float, open: int, seed: float) -> void:
	_quad(Rect2(base.x - wide * 0.5, base.y - tall, wide, tall * 1.08), Rect2(0, 0, 1, 1), Kind.FLAME, amount, open, seed)


func wisp(base: Vector2, amount: float, seed: float) -> void:
	_quad(Rect2(base.x - WISP.x * 0.5, base.y - WISP.y, WISP.x, WISP.y), Rect2(0, 0, 1, 1), Kind.WISP, amount, 0, seed)


func _quad(r: Rect2, uv: Rect2, kind: Kind, amount: float, open: int, seed: float) -> void:
	var i := points.size()
	points.append_array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	uvs.append_array([uv.position, Vector2(uv.end.x, uv.position.y), uv.end, Vector2(uv.position.x, uv.end.y)])
	var c := Color(CODE[kind], clampf(amount, 0.0, 1.0), open / 15.0, fposmod(seed, 1.0))
	colors.append_array([c, c, c, c])
	indices.append_array([i, i + 1, i + 2, i, i + 2, i + 3])


func flush(canvas: CanvasItem) -> void:
	shown = points.size() / 4
	if not indices.is_empty():
		RenderingServer.canvas_item_add_triangle_array(canvas.get_canvas_item(), indices, points, colors, uvs)
	clear()
