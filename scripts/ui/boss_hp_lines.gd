class_name BossHpLines
extends RefCounted
## 우두머리 체력 줄 (사용자 12-08 레이드 '체력바를 여러 줄로'): 막대를 BossFeelData.hp_lines 칸으로 먹 획 눈금을 긋고,
## 남은 줄 수 '×N'을 막대 아래 오른쪽(단계 점 왼쪽)에 쓴다. 단계 문턱 눈금(금빛)이 그 줄에 있어 '몇 줄 뒤 단계'가 읽힌다.
## 막대 채우기·자국·광폭 그림은 그대로 (온 막대 기준).

const TICK_COL := Color(0.05, 0.04, 0.05, 0.55)
const TICK_W := 5

## 눈금 띠 한 장 (줄 수·막대 크기가 같으면 다시 쓰기): 붓 획 그림(InkPaint.EDGE)을 세워 n-1개를 한 그림에 찍어 두고
## 한 번에 그린다 (그리기 호출 규칙 12-02: 눈금 11획 → 1장, 메인 12-08).
static var _strip: Texture2D
static var _strip_key := ""
const LABEL_COL := Color(0.98, 0.9, 0.7)


## 남은 줄 수 (체력 비율 pct, 줄 n). 0이면 0.
static func left(pct: float, n: int) -> int:
	if n <= 0 or pct <= 0.0:
		return 0
	return mini(ceili(pct * n - 0.0001), n)


static func draw(c: CanvasItem, r: Rect2, b: Enemy, pips_w: float) -> void:
	var n := b.data.boss_feel.hp_lines if b.data and b.data.boss_feel else 0
	if n <= 1:
		return
	var t_rect := Rect2(r.position + Vector2(0, 4), Vector2(r.size.x, maxf(r.size.y - 8.0, 2.0)))
	var tex := strip(n, Vector2i(t_rect.size))
	if tex:
		c.draw_texture_rect(tex, t_rect, false, TICK_COL)
	var k := left(b.health.percent(), n)
	var t := "×%d" % k
	UiStyle.text(c, UiStyle.TITLE_FONT, Vector2(r.end.x - pips_w - 70.0, r.end.y + 4.0), t, 30, LABEL_COL, 64.0, Color(0, 0, 0, 0.95), 8)


## n줄 눈금 띠 그림 (크기 size). 붓 획을 세워 i/n 자리마다 찍는다. 그림을 못 만들면 null (눈금 없이).
static func strip(n: int, size: Vector2i) -> Texture2D:
	var key := "%d_%d_%d" % [n, size.x, size.y]
	if key == _strip_key and _strip:
		return _strip
	if InkPaint.EDGE == null or size.x <= 0 or size.y <= 0:
		return null
	var src := InkPaint.EDGE.get_image()
	if src == null:
		return null
	if src.is_compressed():
		src.decompress()
	src.convert(Image.FORMAT_RGBA8)
	src.rotate_90(CLOCKWISE)
	src.resize(TICK_W, size.y, Image.INTERPOLATE_BILINEAR)
	var img := Image.create(size.x, size.y, false, Image.FORMAT_RGBA8)
	for i in range(1, n):
		var x := int(round(size.x * float(i) / n)) - TICK_W / 2
		img.blend_rect(src, Rect2i(Vector2i.ZERO, src.get_size()), Vector2i(x, 0))
	_strip = ImageTexture.create_from_image(img)
	_strip_key = key
	return _strip
