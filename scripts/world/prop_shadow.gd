class_name PropShadow
extends RefCounted
## 소품 바닥 그림자 (사용자 12-24 "평면이라 떠 보인다" → 물건에 그림자가 없어서였다): 소품 그림마다 구워 둔 그림자 한 장을
## 소품 바로 밑에 깐다 — 닿는 밑변을 따라 짙고 좁은 것 + 옅고 넓은 것 (tools/art/prop_shadows.py가 만든다, 색 = 전장 바닥을 어둡게).
## 소품 그림은 그대로라 자리·판정이 안 바뀐다. 그림자 그림은 assets/props_shadow/<같은 길>, 소품 영역을 양옆 SIDE·아래 BELOW만큼 넓힌 캔버스.
## 그림자 그림이 없는 소품 (누운 것·매달린 것·물 위의 것)은 null — 부르는 쪽이 예전 번짐을 쓰거나 안 그린다.

const SIDE := 0.25
const BELOW := 0.3
const FROM := "res://assets/props/"
const TO := "res://assets/props_shadow/"

static var _cache := {}


## 소품 그림 tex의 그림자 그림 (없으면 null). 길로 찾고 한 번만 읽는다.
static func of(tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	var path := tex.resource_path
	if _cache.has(path):
		return _cache[path]
	var out: Texture2D = null
	if path.begins_with(FROM):
		var sp := TO + path.trim_prefix(FROM)
		if ResourceLoader.exists(sp):
			out = load(sp) as Texture2D
	_cache[path] = out
	return out


## 순수: 소품이 그려지는 영역 rect → 그림자 그림이 그려지는 영역.
static func rect_of(rect: Rect2) -> Rect2:
	return rect.grow_individual(rect.size.x * SIDE, 0.0, rect.size.x * SIDE, rect.size.y * BELOW)


## 소품 영역 rect 밑에 그림자를 깐다. 그렸으면 true.
static func draw(c: CanvasItem, tex: Texture2D, rect: Rect2, alpha: float = 1.0) -> bool:
	var s := of(tex)
	if s == null or alpha <= 0.0:
		return false
	c.draw_texture_rect(s, rect_of(rect), false, Color(1, 1, 1, minf(alpha, 1.0)))
	return true


## Sprite2D로 선 소품 (구역 문: 아래 가운데가 발, centered = false)에 그림자를 자식으로 붙이거나 그림에 맞춰 바꾼다. 그림자가 없으면 감춘다.
static func fit_sprite(host: Sprite2D) -> void:
	var sh := host.get_node_or_null(^"PropShadow") as Sprite2D
	var tex := of(host.texture)
	if tex == null:
		if sh:
			sh.visible = false
		return
	if sh == null:
		sh = Sprite2D.new()
		sh.name = "PropShadow"
		sh.centered = false
		sh.show_behind_parent = true
		host.add_child(sh)
	var r := rect_of(Rect2(host.offset, host.texture.get_size()))
	sh.texture = tex
	sh.visible = true
	sh.position = r.position
	sh.scale = r.size / Vector2(tex.get_size())


## 구워 둔 그림자가 없는 싸움 물건 (대숲·통·덫·도장 등)의 발밑 그림자: 납작한 먹 번짐 하나 (그리기 1회).
## foot = 바닥에 닿는 가운데, half = 밑변 반 너비. 색은 전장 그늘 색 (StageLook.object_shade), 빛 반대쪽 (오른쪽 아래)으로 조금 밀린다.
const BLOT_ALPHA := 0.58
static func blot(c: CanvasItem, foot: Vector2, half: float, alpha: float = 1.0) -> void:
	InkPaint.stain(c, foot + Vector2(half * 0.16, half * 0.06), half * 1.12, Color(StageLook.shade_now(), BLOT_ALPHA * alpha), 0.4)
