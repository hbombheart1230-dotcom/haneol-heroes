class_name UpgradeCardFrame
extends RefCounted
## 강화 패 한 장의 틀 (옻칠 바탕 + 붓 획 테두리)과 종류 띠 색. 쨍한 단색 사각·굵은 같은 색 테두리 대신,
## 채도를 낮춘 종류 색을 먹 번짐 띠(InkPaint.wash_rect)와 붓 획 테두리(InkBatch.stroke)로 쓴다.
## 변형·짝패는 바탕째 등급 색 (붓결을 얹은 구리 · 노란 금, 12-27), 평소 패는 검은 옻칠.
## 틀은 InkBatch 한 묶음으로 모아 그리기 호출 한 번 (패 셋의 바탕·테두리가 전에는 패마다 15번).

## 종류 색의 채도·밝기 배율 (순적색은 적 위험 전용이라 처음부터 쓰지 않는다).
const SAT := 0.5
const VAL := 0.8
## 테두리 획 굵기와 안쪽 가는 선, 띠 번짐이 판 밖으로 번지는 만큼.
const EDGE_W := 4.0
const INNER_W := 1.5
const BAND_BLEED := 6.0


## 종류 색을 먹빛으로 낮춘 것 (색 차이는 남기고 쨍함만 뺀다).
static func muted(c: Color) -> Color:
	return Color.from_hsv(c.h, c.s * SAT, c.v * VAL)


## 패 한 장의 틀 (바깥 빛은 바로 c에, 나머지는 batch에). complete = 다 모으는 여섯째 장: 검은 바탕에 밝은 상아 겹테 (금색은 변형·짝패만).
static func card(c: CanvasItem, batch: InkBatch, r: Rect2, t: CardTier.Tier, complete: bool, k: float) -> void:
	var d := CardTierData.get_default()
	var full := d.filled(t)
	var lac := Color(UiStyle.LACQUER, 0.97 * k)
	if not full and not complete:
		add(batch, r, lac, Color(UiStyle.PAPER.darkened(0.35), k))
		return
	var edge := Color(d.color_of(t) if full else d.complete_edge, k)
	CardTier.draw_glow(c, r, t, k, edge)
	add(batch, r.grow(5.0), lac, edge)
	if not full:
		add(batch, r, lac, edge)
		return
	grain(batch, r, Color(d.fill_of(t), k))
	add(batch, r, Color.TRANSPARENT, edge, Color(d.inner_edge(t), 0.8 * k))


## 칠한 바탕: 위가 밝고 아래가 짙은 등급 색 + 세로로 쓸어 내린 붓결 + 눌러 어두워진 가장자리 (그림 없이 세모만, 틀과 한 묶음).
static func grain(batch: InkBatch, r: Rect2, col: Color) -> void:
	var d := CardTierData.get_default()
	batch.quad(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), col)
	var n := batch.colors.size()
	for i in 2:
		batch.colors[n - 4 + i] = col.lightened(0.08)
		batch.colors[n - 2 + i] = col.darkened(0.14)
	for i in d.grain_strokes:
		var x := r.position.x + r.size.x * (i + 0.5) / d.grain_strokes
		var from := r.position.y + r.size.y * 0.35 * _rand(i, 1.0)
		var to := r.end.y - r.size.y * 0.35 * _rand(i, 2.0)
		var tone := col.darkened(0.55) if i % 2 == 0 else col.lightened(0.45)
		if _rand(i, 5.0) > 0.5:  # 절반은 아래에서 위로 쓸어 올린 획
			x += d.grain_px * 0.3
			var up := from
			from = to
			to = up
		batch.stroke(Vector2(x, from), Vector2(x, to), d.grain_px * (0.5 + _rand(i, 3.0)), Color(tone, d.grain_alpha * col.a * (0.6 + 0.8 * _rand(i, 4.0))))
	var dark := Color(col.darkened(0.7), d.grain_edge * col.a)
	for j in 2:  # 두 겹으로 가장자리가 눌린 듯
		var p := r.grow(-5.0 - j * 4.0)
		var w := 18.0 - j * 8.0
		batch.stroke(p.position, Vector2(p.end.x, p.position.y), w, dark)
		batch.stroke(p.end, Vector2(p.position.x, p.end.y), w, dark)
		batch.stroke(Vector2(p.end.x, p.position.y), p.end, w, dark)
		batch.stroke(Vector2(p.position.x, p.end.y), p.position, w, dark)


## 획마다 늘 같은 0~1 (틀마다 떨리지 않게).
static func _rand(i: int, salt: float) -> float:
	return fposmod(sin(i * 12.9898 + salt * 78.233) * 43758.5453, 1.0)


## 틀을 batch에 모은다 (flush는 부르는 쪽): 옻칠 바탕, 네 변 붓 획, 안쪽 가는 선.
static func add(batch: InkBatch, r: Rect2, fill: Color, edge: Color, inner_edge: Color = Color.TRANSPARENT) -> void:
	batch.quad(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), fill)
	var tl := r.position
	var tr := Vector2(r.end.x, r.position.y)
	var br := r.end
	var bl := Vector2(r.position.x, r.end.y)
	var ext := EDGE_W  # 획이 모서리 밖으로 조금 나가야 네 변이 이어져 보인다
	batch.stroke(tl + Vector2(-ext, 0), tr + Vector2(ext, 0), EDGE_W, edge)
	batch.stroke(tr + Vector2(0, -ext), br + Vector2(0, ext), EDGE_W, edge)
	batch.stroke(br + Vector2(ext, 0), bl + Vector2(-ext, 0), EDGE_W, edge)
	batch.stroke(bl + Vector2(0, ext), tl + Vector2(0, -ext), EDGE_W, edge)
	var inner := r.grow(-7.0)
	var ic := inner_edge if inner_edge.a > 0.0 else Color(edge, edge.a * 0.45)
	batch.line(inner.position, Vector2(inner.end.x, inner.position.y), INNER_W, ic)
	batch.line(Vector2(inner.end.x, inner.position.y), inner.end, INNER_W, ic)
	batch.line(inner.end, Vector2(inner.position.x, inner.end.y), INNER_W, ic)
	batch.line(Vector2(inner.position.x, inner.end.y), inner.position, INNER_W, ic)


## 종류 띠: 낮춘 종류 색의 먹 번짐 (판 폭보다 살짝 넓게 번진다).
static func draw_band(c: CanvasItem, br: Rect2, col: Color, a: float) -> void:
	InkPaint.wash_rect(c, br.grow_individual(BAND_BLEED, BAND_BLEED * 0.5, BAND_BLEED, BAND_BLEED * 0.5), Color(col, a))
