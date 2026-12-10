class_name HitCue
extends Control
## 맞은 까닭 표시 (18.1, 시험판만, 설정 '맞은 까닭' — 기본 꺼짐): 맞은 순간 LIFE초 동안 영웅에서 친 적 쪽으로
## 붓 화살표 하나와 짧은 우리말 꼬리표('몸통'·'화살'·'반격'·'장판'·'근접', 화면 밖이면 '· 화면 밖').
## 빨강은 적 예고 몫이라 쓰지 않는다: 먹 획 + 흰 테. 기본 도형 없이 붓 그림(InkPaint)만. 게임 동작은 바꾸지 않는다.
## 꺼져 있으면 아무것도 그리지 않고 다시 그리기도 부르지 않는다 (그리기 횟수 그대로).

const LIFE := 1.0
const FADE := 0.3
## 한꺼번에 보이는 표시 수 (오래된 것부터 뺀다).
const MAX_SHOWN := 3
## 화면 px: 화살표가 영웅에서 떨어져 시작·끝나는 거리, 꼬리표 거리.
const ARROW_FROM := 60.0
const ARROW_TO := 170.0
## 꼬리표는 화살촉 너머 (글 반폭만큼 더 밀어 화살과 안 겹치게).
const TAG_GAP := 22.0
const TAG_AT := 150.0
## 화살 밑동: 발밑(원점)이 아니라 몸 가운데.
const BODY_UP := 44.0
const FONT_PX := 34
const INK := Color(0.07, 0.06, 0.08)
const RIM := Color(1, 1, 1)

var shown: Array = []  # [{dir, tag, left}]
var _player: Node2D


## 맞은 기록(HitRecordLog)에 붙는다. hud 위에 그린다.
static func attach(log: HitRecordLog, hud: Control, player: Node2D) -> HitCue:
	var c := HitCue.new()
	c.name = "HitCue"
	c._player = player
	hud.add_child(c)
	log.recorded.connect(c.on_hit)
	return c


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_preset(Control.PRESET_FULL_RECT)
	set_process(false)


func on_hit(h: Dictionary) -> void:
	if not GameSettings.hit_cue:
		return
	shown.append({"dir": h.get("dir", Vector2.ZERO), "tag": String(h.get("tag", "")), "left": LIFE})
	while shown.size() > MAX_SHOWN:
		shown.pop_front()
	set_process(true)
	queue_redraw()


func _process(delta: float) -> void:
	for s in shown:
		s["left"] = float(s["left"]) - delta
	shown = shown.filter(func(s: Dictionary) -> bool: return float(s["left"]) > 0.0)
	if shown.is_empty():
		set_process(false)
	queue_redraw()


func _draw() -> void:
	if shown.is_empty() or not is_instance_valid(_player):
		return
	var at := _player.get_global_transform_with_canvas().origin - Vector2(0, BODY_UP)
	var vp := size if size.x > 0.0 else get_viewport_rect().size
	for i in shown.size():
		var s: Dictionary = shown[i]
		var a := clampf(float(s["left"]) / FADE, 0.0, 1.0)
		var d: Vector2 = s["dir"]
		var tag_pos := at + Vector2(0, -TAG_AT - 34.0 * i)  # 친 적을 모르면 (장판·불길) 머리 위
		if d.length() > 0.5:
			_arrow(at + d * ARROW_FROM, at + d * ARROW_TO, a)
			var half := UiStyle.BODY_FONT.get_string_size(Loc.t(String(s["tag"])), HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_PX).x * 0.5
			tag_pos = at + d * (ARROW_TO + TAG_GAP + half * absf(d.x) + FONT_PX * 0.6 * absf(d.y)) \
				+ Vector2(0, FONT_PX * 0.35 - 40.0 * i)
		tag_pos = tag_pos.clamp(Vector2(90, 60), vp - Vector2(90, 30))
		UiStyle.text(self, UiStyle.BODY_FONT, Vector2(tag_pos.x - 160.0, tag_pos.y), String(s["tag"]), FONT_PX,
			Color(INK, a), 320.0, Color(RIM, 0.95 * a), 6)


## 흰 테 위 먹 획 + 붓 화살촉 (끝이 b).
func _arrow(a: Vector2, b: Vector2, alpha: float) -> void:
	var ang := (b - a).angle()
	InkPaint.along(self, InkPaint.STROKE, a, b, 34.0, Color(RIM, 0.95 * alpha))
	InkPaint.stamp(self, InkPaint.ARROW_HEAD, b, ang, Vector2(72, 66), Color(RIM, 0.95 * alpha))
	InkPaint.along(self, InkPaint.STROKE, a, b, 20.0, Color(INK, alpha))
	InkPaint.stamp(self, InkPaint.ARROW_HEAD, b, ang, Vector2(56, 50), Color(INK, alpha))
