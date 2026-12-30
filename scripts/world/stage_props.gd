class_name StageProps
extends Node2D
## 무대 바닥에 흩뿌리는 수묵 소품 (풀포기·바위). 이미지 없이 코드로 한 번만 그린다 (가볍다).
## 위치는 StageTheme.seed로 정해져 판마다 같다.

var theme: StageTheme
var rect: Rect2
## [위치, 종류(0 풀, 1 바위, 2 그림), 크기(그림이면 배율), 모양 씨앗(그림이면 그림 번호)]
var items: Array = []
## 큰 지도 (한 변이 CELL_FROM보다 긴 끝없는 싸움 벌판): 칸(CELL px)마다 자식 하나가 제 칸 소품만 그린다 — 화면 밖 칸은 엔진이
## 안 그린다 (12-23: 한 노드가 4800² 전체를 그려 기술 없이도 draw call 650~730, 한산의 3.5배). 작은 지도는 예전처럼 이 노드 하나.
const CELL := 800.0
const CELL_FROM := 4000.0  # 지금 전장 가운데 가장 긴 변 3946 (경복궁)
var cells: Array[Node2D] = []


func setup(p_theme: StageTheme, p_rect: Rect2) -> void:
	theme = p_theme
	rect = p_rect
	items = scatter(theme, rect)
	for c in cells:
		c.queue_free()
	cells.clear()
	if maxf(rect.size.x, rect.size.y) > CELL_FROM:
		var by := by_cell(items, rect, CELL)
		for key: Vector2i in by:
			var cell := Cell.new()
			cell.props = self
			cell.list = by[key]
			add_child(cell)
			cells.append(cell)
	queue_redraw()


## 풀과 바위를 걷고 그림 소품만 남긴다 (바닥이 갑판·돌길로 바뀔 때). 그림 소품의 자리는 그대로라 막는 것·가림도 안 바뀐다.
func only_pictures() -> void:
	var pics := func(it: Array) -> bool: return it[1] == 2
	items = items.filter(pics)
	for c: Cell in cells:
		c.list = c.list.filter(pics)
		c.queue_redraw()
	queue_redraw()


## 순수 (시험): 소품을 칸별로 (칸 안 차례는 그대로 = 위에서 아래로).
static func by_cell(list: Array, r: Rect2, cell: float) -> Dictionary:
	var out := {}
	for it in list:
		var key := Vector2i((((it[0] as Vector2) - r.position) / cell).floor())
		if not out.has(key):
			out[key] = []
		(out[key] as Array).append(it)
	return out


class Cell extends Node2D:
	var props: StageProps
	var list: Array = []

	func _draw() -> void:
		props.paint(self, list)


## 순수 계산 (테스트용): 밀도에 맞춰 위치를 고르고 시작 지점 주변은 비운다.
static func scatter(t: StageTheme, r: Rect2) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = t.seed
	var area_m := r.get_area() / 1_000_000.0
	var out: Array = []
	for kind in 2:
		var n := roundi(area_m * (t.grass_per_mpx if kind == 0 else t.rock_per_mpx))
		for i in n:
			var p := Vector2(rng.randf_range(r.position.x, r.end.x), rng.randf_range(r.position.y, r.end.y))
			if p.length() < t.clear_radius:
				continue
			var size := rng.randf_range(24.0, 42.0) if kind == 0 else rng.randf_range(22.0, 48.0)
			out.append([p, kind, size, rng.randf() * 100.0])
	if not t.prop_textures.is_empty():
		var n := roundi(area_m * t.picture_props_per_mpx)
		var placed: Array[Vector2] = []
		for i in n * 3:  # 서로 너무 붙지 않게 몇 번 다시 뽑는다
			if placed.size() >= n:
				break
			var idx := rng.randi() % t.prop_textures.size()
			var sc := rng.randf_range(t.prop_scale_min, t.prop_scale_max)
			var size := t.prop_textures[idx].get_size() * sc
			# 그림 전체가 경기장 안에 들어가게 (아래 가운데 기준), 시작 지점 빈 원과도 겹치지 않게 (Codex 25dc72d)
			var p := Vector2(rng.randf_range(r.position.x + size.x * 0.5, r.end.x - size.x * 0.5),
				rng.randf_range(r.position.y + size.y * 0.92, r.end.y - size.y * 0.08))
			var box := picture_rect(p, size)
			var crowded := placed.any(func(q: Vector2) -> bool: return q.distance_to(p) < 220.0)
			if not r.encloses(box) or _rect_distance_to_origin(box) < t.clear_radius or crowded:
				continue
			placed.append(p)
			out.append([p, 2, sc, idx])
	out.sort_custom(func(x: Array, y: Array) -> bool: return (x[0] as Vector2).y < (y[0] as Vector2).y)  # 위에서 아래로
	return out


func _draw() -> void:
	if theme == null or not cells.is_empty():
		return
	paint(self, items)


func paint(c: CanvasItem, list: Array) -> void:
	for it in list:
		var p: Vector2 = it[0]
		var s: float = it[2]
		var sd: float = it[3]
		match it[1]:
			0:
				_grass(c, p, s, sd)
			1:
				_rock(c, p, s, sd)
			_:
				_picture(c, p, s, int(sd))


## 그림 소품이 그려지는 영역 (아래 가운데 = p).
static func picture_rect(p: Vector2, size: Vector2) -> Rect2:
	return Rect2(p - Vector2(size.x * 0.5, size.y * 0.92), size)


static func _rect_distance_to_origin(box: Rect2) -> float:
	return Vector2.ZERO.clamp(box.position, box.end).length()


## 그림 소품: 아래 가운데를 바닥 위치에 맞추고 옅은 그림자를 깐다.
func _picture(c: CanvasItem, p: Vector2, scale: float, index: int) -> void:
	var tex := theme.prop_textures[index]
	picture(c, tex, picture_rect(p, tex.get_size() * scale), p, theme.prop_shadow)


## 그림 하나와 그 바닥 그림자 (밑동 = p).
static func picture(c: CanvasItem, tex: Texture2D, rect: Rect2, p: Vector2, shade: float, tint: Color = Color.WHITE) -> void:
	# 구워 둔 바닥 그림자 (12-24, 그리기 수는 예전 번짐 한 번과 같다). 그림자 그림이 없는 것 (누운 것 등)은 예전 먹 번짐
	if shade > 0.0 and not PropShadow.draw(c, tex, rect, shade):
		InkPaint.stain(c, p + Vector2(0, -4), rect.size.x * 0.42, Color(Ink.INK, 0.18 * shade), 0.4)  # 먹 번짐 그림자 (12-20)
	c.draw_texture_rect(tex, rect, false, tint)


func _grass(c: CanvasItem, p: Vector2, s: float, sd: float) -> void:
	for k in 5:  # 바람에 누운 풀잎 다섯 획
		var a := -PI * 0.5 + (k - 2) * 0.32 + sin(sd + k) * 0.12
		var tip := p + Vector2.from_angle(a) * s * (0.7 + 0.3 * absf(sin(sd * 1.7 + k)))
		Ink.stroke(c, p, tip, 3.2, theme.grass_color)


func _rock(c: CanvasItem, p: Vector2, s: float, sd: float) -> void:
	Ink.shadow(c, p + Vector2(0, s * 0.35), s * 0.9)
	# 몸통: 먹 방울 붓 그림을 납작하게 (단색 다각형 Ink.blob 대신 — 전투 화면 기본 도형 금지, 12-20), 씨앗만큼 조금 돌림
	InkPaint.stamp(c, InkPaint.DOT, p, sin(sd) * 0.25, Vector2(s * 1.2, s * 0.9), theme.rock_color)
	# 결: 붓 한 획 (Ink.stroke 대신)
	InkPaint.along(c, InkPaint.STROKE, p + Vector2(-s * 0.3, -s * 0.1), p + Vector2(s * 0.15, -s * 0.3), 4.0,
		Color(theme.rock_color, theme.rock_color.a * 0.6))
