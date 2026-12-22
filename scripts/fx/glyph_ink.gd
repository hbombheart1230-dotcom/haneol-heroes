class_name GlyphInk
extends Node2D
## 붓 글자 하나의 먹 방울 그림을 담아 두는 조각 (12-17 S20 재기: 글자 방울을 프레임마다 다시 찍으면
## 스물여덟 자 한 프레임에 1,600여 장 — GDScript 시간이 경복궁·대마도 끊김을 두 배로 만들었다).
## 그림은 써진 방울 수가 바뀔 때만 다시 그리고, 움직임은 position, 색·흐려짐은 self_modulate로만 바꾼다.

enum Kind { CORE, UNDER, GLOW, WASH }

var ch: String = ""
var px: float = 56.0
var data: GlyphWriteData
var kind: int = Kind.CORE
var _n := -1
var _total := -1  ## 글자 전체 방울 수 (한 번만 센다 — 매 프레임 문자열 키를 만들어 찾던 것, 12-22)
var _shown := 0.0


static func make(parent: Node, p_ch: String, p_px: float, d: GlyphWriteData, p_kind: int) -> GlyphInk:
	var g := GlyphInk.new()
	g.ch = p_ch
	g.px = p_px
	g.data = d
	g.kind = p_kind
	g.visible = false
	parent.add_child(g)
	return g


## 써진 몫 (0~1): 찍힐 방울 수가 바뀔 때만 다시 그린다. 반환: 다시 그렸는지 (시험).
func set_shown(v: float) -> bool:
	_shown = clampf(v, 0.0, 1.0)
	var n := 0
	if data and _shown > 0.0:
		if _total < 0:
			_total = JamoStrokes.dots(ch, data.spacing, data.press, data.taper).size()
		n = ceili(_total * _shown)
	if n == _n:
		return false
	_n = n
	queue_redraw()
	return true


## 한 프레임: 자리·써진 몫·색 (색 알파 0이면 숨김).
func show_at(at: Vector2, shown: float, col: Color) -> void:
	visible = col.a > 0.0 and shown > 0.0
	if not visible:
		return
	position = at
	self_modulate = col
	set_shown(shown)


func _draw() -> void:
	if data == null or data.dot_tex == null:
		return
	if kind == Kind.GLOW:
		GlyphDots.glow(self, ch, Vector2.ZERO, px, Color.WHITE, data)
	elif kind == Kind.WASH:
		GlyphDots.wash(self, ch, Vector2.ZERO, px, _shown, Color.WHITE, data)
	else:
		GlyphDots.letter(self, ch, Vector2.ZERO, px, _shown, Color.WHITE, data, kind == Kind.UNDER)
